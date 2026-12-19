#!/bin/sh
# Records one or more event-driven shot JSON files to mp4, lossless still PNGs,
# a labeled contact sheet PNG, and report.json. Deletes every raw movie and
# temporary file on exit, even on failure.
#
# Usage:
#   tools/shoot.sh [--resolution=WxH] [--funeral|--prologue] <shot.json> [shot2.json ...] <out_dir>
#
# Examples:
#   tools/shoot.sh tools/shots/example_tobias.json build/tobias
#   tools/shoot.sh shot_a.json shot_b.json build/batch
set -e

repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"

start=""
res="1920x1080"
while [ "$#" -gt 0 ]; do
	case "$1" in
		--prologue) start=--dev-prologue; shift ;;
		--funeral) start=--dev-funeral; shift ;;
		--resolution=*) res="${1#--resolution=}"; shift ;;
		-h|--help)
			sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*) break ;;
	esac
done

if [ "$#" -lt 2 ]; then
	echo "usage: tools/shoot.sh [--resolution=WxH] <shot.json> [shot2.json ...] <out_dir>" >&2
	exit 2
fi

# SHOOT_ARGS adds launch flags, e.g. SHOOT_ARGS="--dev-flags=knew_letter,ada_key"
# to start the shot further into the story.

# Collect shot JSONs (all args except the last) and out_dir (the last arg).
out_dir=""
for arg in "$@"; do
	out_dir="$arg"
done
shot_count=$(($# - 1))

py="$(dusk_find_python "$repo")"
ff="$(dusk_find_ffmpeg "$repo")"
[ -n "$py" ] || { echo "shoot.sh: no python (run tools/setup.sh)" >&2; exit 1; }
[ -n "$ff" ] || { echo "shoot.sh: no ffmpeg (run tools/setup.sh or set FFMPEG=...)" >&2; exit 1; }

# A stalled shot records forever (~1 GB a minute of raw movie). Stop it
# after 240 seconds a shot (a shot list's "max_seconds" for a long one), or
# SHOOT_MAX_SECONDS if set, or 6 GB, whichever comes first.
max_s="${SHOOT_MAX_SECONDS:-$("$py" -c '
import json, sys
total = 0
for path in sys.argv[1:-1]:
    total += int(json.load(open(path)).get("max_seconds", 240))
print(total)
' "$@")}"

mkdir -p "$out_dir"
out_abs="$(cd "$out_dir" && pwd)"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-shoot.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM

# Resolve shot file(s) to absolute paths; merge into a single batch if >1.
if [ "$shot_count" -eq 1 ]; then
	shot_in="$1"
	case "$shot_in" in
		/*) shot_abs="$shot_in" ;;
		*) shot_abs="$(cd "$(dirname "$shot_in")" && pwd)/$(basename "$shot_in")" ;;
	esac
	[ -f "$shot_abs" ] || { echo "shoot.sh: shot file not found: $shot_in" >&2; exit 1; }
else
	# Build temporary batch JSON so Godot launches once for all shots.
	merged="$tmp/batch.json"
	DUSK_MERGE_OUT="$merged" "$py" -c '
import os, subprocess, sys
out = os.environ["DUSK_MERGE_OUT"]
helper = sys.argv[1]
inputs = [os.path.abspath(p) for p in sys.argv[2:-1]]
for p in inputs:
    if not os.path.isfile(p):
        sys.stderr.write(f"shoot.sh: shot file not found: {p}\n")
        sys.exit(1)
sys.exit(subprocess.call([sys.executable, helper, "merge", out, *inputs]))
' "$repo/tools/lib/shoot_helper.py" "$@"
	shot_abs="$merged"
fi

movie="$tmp/movie.avi"
report="$tmp/report.json"
stills="$tmp/stills"

cd "$repo"
godot --path game --resolution "$res" --disable-vsync \
	--write-movie "$movie" --fixed-fps 60 -- \
	$start ${SHOOT_ARGS:-} "--dev-shot=$shot_abs" \
	"--dev-shot-report=$report" \
	"--dev-shot-stills=$stills" \
	>"$tmp/godot.log" 2>&1 &
gpid=$!

waited=0
while kill -0 "$gpid" 2>/dev/null; do
	sleep 1
	waited=$((waited + 1))
	size=$(stat -f %z "$movie" 2>/dev/null || echo 0)
	if [ "$waited" -ge "$max_s" ] || [ "$size" -gt 6000000000 ]; then
		kill "$gpid" 2>/dev/null
		echo "shoot.sh: stopped Godot after ${waited}s (a step probably stalled; see the report)" >&2
		break
	fi
done
wait "$gpid" 2>/dev/null || true

if [ ! -f "$report" ]; then
	echo "shoot.sh: Godot did not write a shot report" >&2
	tail -20 "$tmp/godot.log" >&2
	exit 1
fi
if [ ! -s "$movie" ]; then
	echo "shoot.sh: Godot did not write a movie" >&2
	tail -20 "$tmp/godot.log" >&2
	exit 1
fi

"$py" "$repo/tools/lib/shoot_helper.py" finish \
	--movie "$movie" \
	--report "$report" \
	--stills-dir "$stills" \
	--out-dir "$out_abs" \
	--ffmpeg "$ff"
