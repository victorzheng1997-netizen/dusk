#!/bin/sh
# Frame-time benchmark on real hardware (not headless).
#   tools/bench.sh [native|WxH] [--vsync]   default native (fullscreen), vsync off
set -e
cd "$(dirname "$0")/.."
mode="${1:-native}"
extra="${2:-}"
godot --headless --path game --import >/dev/null 2>&1 || true
if [ "$mode" = native ]; then
  args="--fullscreen"
else
  args="--resolution $mode"
fi
godot --path game $args --script res://tools/bench.gd -- $extra 2>&1 | grep BENCH
