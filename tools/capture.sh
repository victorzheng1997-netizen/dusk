#!/bin/sh
# Capture frames of the running game for review.
#   tools/capture.sh <name> <frames> <outdir> [dev flags...]
# e.g. tools/capture.sh harbour 60 out/ --dev-cell=10,7 --dev-label=wick_idle
# Frames land in <outdir>/<name>NNNNNNNN.png at 60 fps, 1920x1080.
set -e
name="$1"; frames="$2"; out="$3"; shift 3
mkdir -p "$out"
cd "$(dirname "$0")/.."
godot --headless --path game --import >/dev/null 2>&1 || true
godot --path game --resolution 1920x1080 --write-movie "$out/$name.png" --fixed-fps 60 --quit-after "$frames" -- "$@" >/dev/null 2>&1
ls "$out" | grep -c "^$name" | xargs echo "frames:"
