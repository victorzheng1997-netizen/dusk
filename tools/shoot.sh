#!/bin/sh
# Records one or more event-driven shot JSON files to mp4, lossless still PNGs,
# a labeled contact sheet PNG, and report.json. Deletes every raw movie and
# temporary file on exit, even on failure.
#
# Usage:
#   tools/shoot.sh [--together] [--resolution=WxH] [--funeral|--prologue] <shot.json> [shot2.json ...] <out_dir>
#   --together films the shot lists side by side, each into <out_dir>/<its name>.
#   At most three recordings run at once on this Mac, whoever started them.
#   Any more wait their turn.
#
# Examples:
#   tools/shoot.sh tools/shots/example_tobias.json build/tobias
#   tools/shoot.sh shot_a.json shot_b.json build/batch
#   tools/shoot.sh --together shot_a.json shot_b.json build/both
set -e

repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"

start=""
res="1920x1080"
together=""
while [ "$#" -gt 0 ]; do
	case "$1" in
		--together) together=1; shift ;;
		--prologue) start=--dev-prologue; shift ;;
		--funeral) start=--dev-funeral; shift ;;
		--resolution=*) res="${1#--resolution=}"; shift ;;
		-h|--help)
			sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*) break ;;
	esac
done

if [ "$#" -lt 2 ]; then
	echo "usage: tools/shoot.sh [--together] [--resolution=WxH] <shot.json> [shot2.json ...] <out_dir>" >&2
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

start_flag=""
[ -z "$start" ] || start_flag="--${start#--dev-}"

# Side by side: one ordinary run of this script for each shot list.
if [ -n "$together" ]; then
	logs="$(mktemp -d "${TMPDIR:-/tmp}/dusk-together.XXXXXX")"
	pids=""
	trap 'rm -rf "$logs"' EXIT
	trap 'kill $pids 2>/dev/null || true; exit 130' INT TERM
	names=""
	for shot in "$@"; do
		[ "$shot" != "$out_dir" ] || continue
		name="$(basename "$shot" .json)"
		case " $names " in
			*" $name "*) echo "shoot.sh: two shot lists are called $name. Film them in one run without --together" >&2; exit 2 ;;
		esac
		[ -f "$shot" ] || { echo "shoot.sh: shot file not found: $shot" >&2; exit 1; }
		names="$names $name"
	done
	for shot in "$@"; do
		[ "$shot" != "$out_dir" ] || continue
		name="$(basename "$shot" .json)"
		"$repo/tools/shoot.sh" "--resolution=$res" $start_flag "$shot" "$out_dir/$name" >"$logs/$name" 2>&1 &
		pids="$pids $!"
	done
	rc=0
	for pid in $pids; do
		wait "$pid" || rc=1
	done
	for name in $names; do
		cat "$logs/$name"
	done
	exit "$rc"
fi

# Wait for one of this Mac's three turns to film.
if [ -z "${DUSK_FILM_SLOT:-}" ]; then
	exec "$py" "$repo/tools/lib/film_slot.py" "$repo/tools/shoot.sh" "--resolution=$res" $start_flag "$@"
fi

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
gpid=""
trap '[ -z "$gpid" ] || kill "$gpid" 2>/dev/null || true; rm -rf "$tmp"' EXIT
trap 'exit 130' INT TERM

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
gpid=""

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
