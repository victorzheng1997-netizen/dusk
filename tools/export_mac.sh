#!/bin/sh
# Builds the Mac friend zip: exports Dusk.app, checks its contents, ad-hoc
# signs it, and zips it with START HERE.txt and Check this Mac.command.
#   tools/export_mac.sh  ->  build/Dusk/Dusk.app and build/Dusk-slice.zip
# Everything is built and checked in a staging folder first. Only those two,
# build/Dusk/START HERE.txt and build/Dusk/Check this Mac.command are replaced, at the very end; a failed run
# leaves the last good build alone. Nothing else in build/ is touched.
set -eu

repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"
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
		undo "$stage/Dusk-slice.zip" "$build/Dusk-slice.zip" zip || ok=""
		undo "$pkg/START HERE.txt" "$build/Dusk/START HERE.txt" txt || ok=""
		undo "$pkg/$check" "$build/Dusk/$check" check || ok=""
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

# The map is generated, so don't ship one older than its layout.
for map in harbour cottage bedroom churchyard chapel inn inn_room marsh cannery office records kennels marsh_road marsh_pen feed_room kit_home; do
	[ -s "game/maps/$map.tscn" ] || die "Missing $map map (run tools/dev.sh first)"
done
tools/prologue_maps.sh --check || die "Run tools/dev.sh to refresh prologue maps"
stamp="game/.godot/harbour_build.sha256"
if [ -f "$stamp" ] && [ "$(cat "$stamp")" != "$(shasum -a 256 game/world/harbour_layout.gd game/tools/build_harbour.gd game/world/world_scale.gd game/tools/harbour_architecture.gd game/tools/build_cottage.gd game/tools/build_chapel.gd game/tools/build_interior.gd game/tools/build_inn.gd game/tools/build_marsh.gd game/world/marsh_layout.gd game/tools/build_cannery.gd game/tools/build_paper.gd)" ]; then
	die "harbour.tscn is out of date (run tools/dev.sh first)"
fi

echo "export_mac.sh: importing"
if ! godot --headless --path game --import >"$stage/import.log" 2>&1; then
	tail -30 "$stage/import.log" >&2
	die "import failed"
fi

echo "export_mac.sh: exporting"
rc=0
godot --headless --path game --export-release "macOS" "$app" >"$stage/export.log" 2>&1 || rc=$?
# Godot can exit 0 after a script failed to compile, so read the log too.
if [ "$rc" -ne 0 ] || grep -q 'SCRIPT ERROR\|Parse Error\|Failed to load script\|Failed to export\|Project export for preset .* failed' "$stage/export.log"; then
	grep -A 2 'ERROR\|Parse Error' "$stage/export.log" | head -40 >&2 || true
	tail -20 "$stage/export.log" >&2
	die "export failed (godot exit $rc)"
fi
if grep -q 'ERROR:' "$stage/export.log"; then
	echo "export_mac.sh: Godot logged errors but finished:" >&2
	grep 'ERROR:' "$stage/export.log" | sort | uniq -c >&2
fi

bin="$app/Contents/MacOS/Dusk"
pck="$app/Contents/Resources/Dusk.pck"
[ -x "$bin" ] || die "no executable in the exported app"
[ -s "$pck" ] || die "no Dusk.pck in the exported app"
lipo "$bin" -verify_arch arm64 x86_64 || die "the app is not universal"

# Every source file outside tests/ and tools/ must be in the pack: story,
# JSON and text byte for byte, imported art and audio with its imported data.
"$py" -I - "$repo/game" "$pck" <<'PY' || die "the pack is incomplete"
import os, re, struct, sys

root, pck = sys.argv[1:]
data = open(pck, "rb").read()
magic, version, _, _, _, flags = struct.unpack_from("<4s5I", data, 0)
if magic != b"GDPC" or version not in (3, 4) or flags & 1:
    sys.exit(f"unexpected pack format (version {version}, flags {flags})")
base, pos = struct.unpack_from("<QQ", data, 24)
(count,) = struct.unpack_from("<I", data, pos)
pos += 4
pack = {}
for _ in range(count):
    (n,) = struct.unpack_from("<I", data, pos)
    name = data[pos + 4 : pos + 4 + n].rstrip(b"\0").decode()
    pos += 4 + n
    offset, size = struct.unpack_from("<QQ", data, pos)
    pos += 36  # offset, size, md5, flags
    pack[name.removeprefix("res://")] = data[base + offset : base + offset + size]

bad, counts = [], {}
def need(src, name):
    if not pack.get(name):
        bad.append(f"{src}: {name} is missing or empty")

for folder, dirs, files in os.walk(root):
    top = os.path.relpath(folder, root)
    dirs[:] = [d for d in dirs if not d.startswith(".") and not (top == "." and d in ("tests", "tools"))]
    for f in files:
        path = os.path.normpath(os.path.join(top, f))
        ext = os.path.splitext(f)[1]
        if f.startswith(".") or ext in (".uid", ".import") or path in ("project.godot", "export_presets.cfg"):
            continue
        counts[ext] = counts.get(ext, 0) + 1
        full = os.path.join(root, path)
        if os.path.exists(full + ".import"):
            need(path, path + ".import")
            dests = re.search(r"^dest_files=\[(.*)\]", open(full + ".import", encoding="utf-8").read(), re.M)
            names = re.findall(r'"res://([^"]+)"', dests.group(1)) if dests else []
            if not names:
                bad.append(f"{path}: never imported")
            for name in names:
                need(path, name)
        elif ext == ".gd":
            need(path, path + "c")
            need(path, path + ".remap")
        elif ext in (".tscn", ".tres"):
            remap = re.search(rb'path="res://([^"]+)"', pack.get(path + ".remap", b""))
            need(path, remap.group(1).decode() if remap else path)
        elif path not in pack:
            bad.append(f"{path}: not exported (add it to include_filter in game/export_presets.cfg)")
        elif pack[path] != open(full, "rb").read():
            bad.append(f"{path}: differs from the source")

for ext in (".dlg", ".json", ".ogg", ".wav", ".png", ".ttf", ".tscn", ".gd"):
    if not counts.get(ext):
        bad.append(f"no {ext} files found in the project")
need("project.godot", "project.binary")
bad += [f"{p}: dev file was packed" for p in pack if p.startswith(("tests/", "tools/"))]
if bad:
    print(*bad[:40], sep="\n", file=sys.stderr)
    sys.exit(f"{len(bad)} problem(s)")
print("export_mac.sh: pack ok:", ", ".join(f"{n} {e[1:]}" for e, n in sorted(counts.items())))
PY

# Use the exported game data in separate Godot processes. The editor
# executable can run an external test script. The release template cannot.
home="$stage/check-home"
mkdir -p "$home/Library/Application Support"
for item in "New Game" Continue Bedroom Inn Marsh Cannery Office Opening City Resume Replay Home Legacy; do
	set -- "$item"
	frames=4200
	case "$item" in
		"New Game") frames=24000 ;;
		Office) frames=16000 ;;
		Legacy) home="$stage/legacy-home"; mkdir -p "$home/Library/Application Support" ;;
		Opening|City|Resume|Replay) set -- "$item" --long-opening; frames=24000 ;;
	esac
	log="$stage/smoke.log"
	if ! (cd "$stage" && HOME="$home" DUSK_CHECK_HOME="$home" godot --headless \
			--fixed-fps 60 --quit-after "$frames" --main-pack "$pck" \
			--script "$repo/tools/lib/check_export.gd" -- "$@") >"$log" 2>&1 \
			|| ! grep -q "^Pack check passed: $item" "$log" || grep -q "SCRIPT ERROR:" "$log"; then
		tail -30 "$log" >&2
		die "pack failed at $item"
	fi
	grep "^Pack check passed:" "$log"
done

cp "$repo/music/recordings.txt" "$app/Contents/Resources/Music Credits.txt"
xattr -cr "$app"
codesign --force --deep --sign - "$app" || die "signing failed"
codesign --verify --deep --strict "$app" || die "the signature does not verify"

cat > "$pkg/START HERE.txt" <<'TXT'
DUSK  (Prologue, Chapters 1 to 8 and Home)

1. Drag Dusk.app somewhere, for example your Desktop.
2. The first time, right-click Dusk.app and choose Open, then Open again.
   (It's a friend build, not from the App Store, so macOS asks once.)
   If macOS still refuses: System Settings, Privacy & Security, Open Anyway.

Controls
  Arrows or WASD   move        Shift  run
  J / Space / Enter  talk, confirm
  K / Backspace    back        I      case file
  Esc              menu (save, sound, display, graphics)
  L                read back what people said

A controller works too. On a PlayStation one:
  Left stick       move        R2     run
  Cross            talk, confirm
  Circle           back        Triangle  case file
  L1               read back what people said
  Options          menu

In Options, select Resolution with the arrows and use left or right to
change it. Native fills the available 16:9 area. Render scale changes
the 3D world only. The panel shows both render and output sizes.

Choose New Game to start the prologue. Walk to the star by Ada and
press J. After the five o'clock feed, find the bus ticket in Ada's
kitchen. Face the front door by the boots and press J to leave.

There are three save slots. Continue opens the game you played last and
Load lets you choose. New Game asks which slot to use. After finishing
the prologue once, press K during the opening on a new run to skip to the
funeral.

On your return, walk right, then up the path to the chapel. Press J
at the doors. Leave by the centre aisle and find Ada's grave to the
right of the chapel. The path between the two lamps leads to the quay.

Talk to Kit by the cottage. Face the front mat or stairs and press J
to change rooms. Progress saves on arrival and after conversations.

The Drowned Lantern is west of the pier. Ask Bryony about a room.
Press I for the notebook and use left or right to change tabs. On
Evidence, use J to mark two clues, then J again to connect them.

Find Ada's note in the downstairs desk and follow Gull to the boards.
Take the path east to the salt marsh.
In a fight, A and D change character, W and S pick a move, J chooses
and K goes back. The line over an enemy is what it's about to do.
Study shows what it's weak to. Hit that to break its guard and stop it.
Try Befriend at half health, or once its guard is broken. You get some
health back after a win. Rest at the inn to heal fully.

Beyond the marsh gate, follow the east path to the cannery.
Connect the two pieces of evidence about the pier before you
challenge Pike. The tea under the awning restores your party.

After the latch, examine the office ledger again and select Chapter 2.
Walk home and follow the case file. County Records is west of the inn.
The kennel gate is beside the cottage. Take the north boardwalk in
the marsh to get to Marsh Road. Continue brings you back to your map.

After Chapter 7, talk to Wick to start The Last Light. Join Kit at
the pier, then head east to the ferry landing. The epilogue begins
at the kennel desk. Talk to Wick again after Home to replay the walk.

Is Dusk smooth on your Mac? Double-click "Check this Mac.command" (the
first time, right-click it and choose Open). It takes five to ten minutes
and leaves a report on your Desktop to send back.

TXT
cat "$repo/music/recordings.txt" >> "$pkg/START HERE.txt"
cp "$repo/tools/check_this_mac.command" "$pkg/$check"
chmod 755 "$pkg/$check"

# No extended attributes in the zip: they unpack as stray ._ files that can
# break the signature. Then check the app a friend would actually unzip.
(cd "$stage/pkg" && ditto -c -k --norsrc --keepParent Dusk "$stage/Dusk-slice.zip") || die "zip failed"
ditto -x -k "$stage/Dusk-slice.zip" "$stage/unzipped" || die "the zip does not unpack"
codesign --verify --deep --strict "$stage/unzipped/Dusk/Dusk.app" || die "the zipped app's signature does not verify"
[ -s "$stage/unzipped/Dusk/START HERE.txt" ] || die "START HERE.txt is not in the zip"
[ -x "$stage/unzipped/Dusk/$check" ] || die "$check is not in the zip, or can't run"

mkdir -p "$build/Dusk"
swapping=1
put "$app" "$build/Dusk/Dusk.app" app
put "$pkg/START HERE.txt" "$build/Dusk/START HERE.txt" txt
put "$pkg/$check" "$build/Dusk/$check" check
put "$stage/Dusk-slice.zip" "$build/Dusk-slice.zip" zip
swapping=""

echo "export_mac.sh: done"
du -sh "$build/Dusk/Dusk.app" "$build/Dusk-slice.zip"
shasum -a 256 "$build/Dusk-slice.zip"
