#!/bin/sh
# Records the running game to an mp4 (and optional stills), then deletes the
# raw frames, so captures never pile up on disk (Vic, 2026-12-11).
#   tools/capture.sh <out.mp4> <frames> [--stills=120,300] [dev flags...]
# e.g. tools/capture.sh build/m2c1/talk.mp4 600 --stills=200 --dev-pos=6,1 --dev-keys=60:confirm
# Stills land next to the mp4 as <name>_<frame>.png. 1920x1080, 60 fps.
# Needs ffmpeg: on PATH, or FFMPEG=/path/to/ffmpeg.
set -e
out="$1"; frames="$2"; shift 2
stills=""
case "$1" in --stills=*) stills="${1#--stills=}"; shift ;; esac
ff="${FFMPEG:-$(command -v ffmpeg || true)}"
[ -n "$ff" ] || { echo "capture.sh: no ffmpeg (set FFMPEG=...)" >&2; exit 1; }
mkdir -p "$(dirname "$out")"
out_abs="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-capture.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM
cd "$(dirname "$0")/.."
godot --path game --resolution 1920x1080 --write-movie "$tmp/f.png" --fixed-fps 60 \
	--quit-after "$frames" -- "$@" >"$tmp/godot.log" 2>&1 || true
n=$(ls "$tmp" | grep -c '^f.*\.png$' || true)
[ "$n" -gt 0 ] || { echo "capture.sh: no frames written" >&2; tail -5 "$tmp/godot.log" >&2; exit 1; }
"$ff" -y -loglevel error -framerate 60 -i "$tmp/f%08d.png" -c:v libx264 -pix_fmt yuv420p -crf 20 "$out_abs"
base="${out_abs%.mp4}"
for s in $(echo "$stills" | tr ',' ' '); do
	cp "$tmp/$(printf 'f%08d.png' "$s")" "${base}_$s.png"
done
echo "capture.sh: $n frames -> $out_abs (raw frames deleted)"
