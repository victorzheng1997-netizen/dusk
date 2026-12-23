#!/bin/sh
# Builds the Mac friend zip: exports Dusk.app, checks its contents, ad-hoc
# signs it, and zips it with START HERE.txt and an Extras folder.
#   tools/export_mac.sh  ->  build/Dusk/Dusk.app and build/Dusk-Mac.zip
# Everything is built and checked in a staging folder first. Only those two,
# build/Dusk/START HERE.txt and build/Dusk/Extras are replaced, at the very
# end. A failed run leaves the last good build alone. Nothing else in build/
# is touched. tools/export_windows.sh makes the Windows zip.
set -eu

me=export_mac.sh
repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"
. "$repo/tools/lib/export.sh"
cd "$repo"
build="$repo/build"

die() { echo "export_mac.sh: $*" >&2; exit 1; }

py="$(dusk_find_python "$repo")"
[ -n "$py" ] || die "no python (run tools/setup.sh)"
for tool in godot codesign ditto lipo; do
	command -v "$tool" >/dev/null 2>&1 || die "$tool not found"
done

mkdir -p "$build"
stage="$(mktemp -d "$build/.dusk-export.XXXXXX")"
pkg="$stage/pkg/Dusk"
app="$pkg/Dusk.app"
check="Check this Mac.command"
mkdir -p "$pkg" "$stage/old" "$stage/unzipped"

# put swaps a finished file in and keeps the old one; undo reverses it
# wherever it stopped.
put() {
	[ ! -e "$2" ] || mv "$2" "$stage/old/$3"
	mv "$1" "$2"
}
undo() {
	if [ ! -e "$1" ] && [ -e "$2" ]; then mv "$2" "$1" || return 1; fi
	if [ -e "$stage/old/$3" ]; then mv "$stage/old/$3" "$2" || return 1; fi
}
swapping=""
cleanup() {
	rc=$?
	trap '' INT TERM
	set +e
	if [ -n "$swapping" ]; then
		echo "export_mac.sh: putting the previous build back" >&2
		ok=1
		undo "$stage/Dusk-Mac.zip" "$build/Dusk-Mac.zip" zip || ok=""
		undo "$pkg/START HERE.txt" "$build/Dusk/START HERE.txt" txt || ok=""
		undo "$pkg/Extras" "$build/Dusk/Extras" extras || ok=""
		undo "$app" "$build/Dusk/Dusk.app" app || ok=""
		if [ -z "$ok" ]; then
			echo "export_mac.sh: could not; the previous build is in $stage/old" >&2
			exit 1
		fi
	fi
	rm -rf "$stage"
	exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

ready_to_export
export_preset macOS "$app"

bin="$app/Contents/MacOS/Dusk"
pck="$app/Contents/Resources/Dusk.pck"
[ -x "$bin" ] || die "no executable in the exported app"
[ -s "$pck" ] || die "no Dusk.pck in the exported app"
lipo "$bin" -verify_arch arm64 x86_64 || die "the app is not universal"
check_game "$pck"

cp "$repo/music/recordings.txt" "$app/Contents/Resources/Music Credits.txt"
xattr -cr "$app"
codesign --force --deep --sign - "$app" || die "signing failed"
codesign --verify --deep --strict "$app" || die "the signature does not verify"

add_notes "$pkg" mac
cp "$repo/tools/check_this_mac.command" "$pkg/Extras/$check"
chmod 755 "$pkg/Extras/$check"

# No extended attributes in the zip: they unpack as stray ._ files that can
# break the signature. Then check the app a friend would actually unzip.
(cd "$stage/pkg" && ditto -c -k --norsrc --keepParent Dusk "$stage/Dusk-Mac.zip") || die "zip failed"
ditto -x -k "$stage/Dusk-Mac.zip" "$stage/unzipped" || die "the zip does not unpack"
codesign --verify --deep --strict "$stage/unzipped/Dusk/Dusk.app" || die "the zipped app's signature does not verify"
[ -s "$stage/unzipped/Dusk/START HERE.txt" ] || die "START HERE.txt is not in the zip"
[ -x "$stage/unzipped/Dusk/Extras/$check" ] || die "$check is not in the zip, or can't run"

mkdir -p "$build/Dusk"
swapping=1
put "$app" "$build/Dusk/Dusk.app" app
put "$pkg/START HERE.txt" "$build/Dusk/START HERE.txt" txt
put "$pkg/Extras" "$build/Dusk/Extras" extras
put "$stage/Dusk-Mac.zip" "$build/Dusk-Mac.zip" zip
swapping=""

echo "export_mac.sh: done"
du -sh "$build/Dusk/Dusk.app" "$build/Dusk-Mac.zip"
shasum -a 256 "$build/Dusk-Mac.zip"
