#!/bin/sh
# Builds the Windows friend zip on this Mac: exports Dusk.exe with the whole
# game inside it, checks its contents, and zips it with START HERE.txt and an
# Extras folder.
#   tools/export_windows.sh  ->  build/Dusk-Windows.zip
# Needs windows_release_x86_64.exe from Godot's export templates.
# This can't run the program itself. The "Windows check" workflow on GitHub
# does that, on a real copy of Windows. A failed run leaves the last zip alone.
set -eu

me=export_windows.sh
repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"
. "$repo/tools/lib/export.sh"
cd "$repo"
build="$repo/build"

die() { echo "$me: $*" >&2; exit 1; }

py="$(dusk_find_python "$repo")"
[ -n "$py" ] || die "no python (run tools/setup.sh)"
command -v godot >/dev/null 2>&1 || die "godot not found"

mkdir -p "$build"
stage="$(mktemp -d "$build/.dusk-windows.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
pkg="$stage/Dusk"
exe="$pkg/Dusk.exe"
mkdir -p "$pkg"

ready_to_export
export_preset Windows "$exe"
[ -s "$exe" ] || die "no Dusk.exe"
[ ! -e "$pkg/Dusk.pck" ] || die "the game should be inside Dusk.exe"
file "$exe" | grep -q 'PE32+.*GUI.*x86-64' || die "Dusk.exe isn't a 64-bit Windows program"
check_game "$exe"

add_notes "$pkg" windows
# Windows line endings, and a zip without Mac extras. Read it back to be sure.
"$py" -I - "$stage" <<'PY' || die "zip failed"
import pathlib, sys, zipfile

stage = pathlib.Path(sys.argv[1])
for text in stage.glob("Dusk/**/*.txt"):
    text.write_bytes(text.read_bytes().replace(b"\r\n", b"\n").replace(b"\n", b"\r\n"))
files = sorted(p for p in stage.glob("Dusk/**/*") if p.is_file())
out = stage / "Dusk-Windows.zip"
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for p in files:
        z.write(p, p.relative_to(stage).as_posix())
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
    names = z.namelist()
assert {"Dusk/Dusk.exe", "Dusk/START HERE.txt"} <= set(names), names
print("export_windows.sh: zipped", *names, sep="\n  ")
PY
mv "$stage/Dusk-Windows.zip" "$build/Dusk-Windows.zip"

echo "$me: done"
du -sh "$build/Dusk-Windows.zip"
shasum -a 256 "$build/Dusk-Windows.zip"
