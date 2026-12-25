#!/bin/sh
# Bot players play from New Game through Home, the way a player
# would, walking every door: hasty (the shortest path) and thorough (every
# detour, lost fights, and Continue after every autosave). A third mashes
# Confirm through the prologue, and two hold Run to skip every line. The last
# starts from chapter select and lets the lines move on by themselves. Prints
# how long each section took and exits 1 if any player gets stuck or the
# story ends up wrong.
# Usage: tools/playthrough.sh [--only=hasty|thorough|skipping|chapter_select] [--film]
#   --film plays one player in a window and saves the run as a 720p clip at
#   4x speed in build/playthrough (hasty unless --only says otherwise). It
#   takes about 20 minutes and needs about 10 GB of temporary space, which
#   is deleted afterwards.
cd "$(dirname "$0")/.." || exit 1
only=""
film=""
for arg in "$@"; do
	case "$arg" in
		--only=*) only="${arg#--only=}" ;;
		--film) film=1 ;;
		*) echo "playthrough: unknown option $arg" >&2; exit 2 ;;
	esac
done
godot --headless --path game --import >/dev/null 2>&1

if [ -n "$film" ]; then
	. tools/_env.sh
	ff="$(dusk_find_ffmpeg "$PWD")"
	[ -n "$ff" ] || { echo "playthrough: no ffmpeg (run tools/setup.sh)" >&2; exit 1; }
	who="${only:-hasty}"
	tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-playthrough.XXXXXX")"
	trap 'rm -rf "$tmp"' EXIT INT TERM
	# A throwaway home, so the run never touches the real save or options.
	HOME="$tmp/home" godot --path game --resolution 1280x720 --disable-vsync \
		--write-movie "$tmp/movie.avi" --fixed-fps 60 \
		--script res://tests/run_tests.gd -- --playthrough "--only=$who" >"$tmp/log" 2>&1
	code=$?
	grep -E "^(FAIL|STUCK|PASS)" "$tmp/log" | head -8
	mkdir -p build/playthrough
	"$ff" -loglevel error -y -i "$tmp/movie.avi" -vf "setpts=PTS/4,scale=1280:720:in_range=full:out_range=limited" -color_range tv -r 30 -an -c:v libx264 -crf 24 \
		-pix_fmt yuv420p -movflags +faststart "build/playthrough/$who.mp4" || exit 1
	echo "playthrough: build/playthrough/$who.mp4"
	exit $code
fi
out=$(python3 tools/lib/run_tests.py --playthrough --jobs=5 --only="$only")
code=$?
echo "$out" | python3 -c '
import sys
rows, other = {}, []
for line in sys.stdin.read().splitlines():
    if line.startswith("STUCK "):
        _, test, rest = line.split(" ", 2)
        rows.setdefault(test.split(".")[-1], []).append(("STUCK in " + rest, 0))
    elif line.startswith("SECTION "):
        _, test, ms, name = line.split(" ", 3)
        rows.setdefault(test.split(".")[-1], []).append((name, int(ms)))
    else:
        other.append(line)
for test, sections in rows.items():
    print(test.replace("test_", "").replace("_", " "))
    for name, ms in sections:
        print(f"  {name}" if name.startswith("STUCK") else f"  {name:<22}{ms / 1000:6.1f} s")
    total = sum(ms for _, ms in sections) / 1000
    if any(n.startswith("STUCK") for n, _ in sections):
        continue
    print("  " + "total".ljust(22) + f"{total:6.1f} s")
print("\n".join(other))
'
exit $code
