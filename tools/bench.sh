#!/bin/sh
# GPU/CPU frame-cost benchmark on real hardware (not headless). Takes seconds.
#   tools/bench.sh            quick: 1920x1080, six viewpoints
#   tools/bench.sh full       1280x720, 1920x1080 and native fullscreen
#   tools/bench.sh [mode] --save   make this run the baseline for this Mac
# Compares against tools/bench_baseline.json and exits 1 if any view got
# more than 10% (and 0.2 ms) slower. The same benchmark runs in an exported
# build: Dusk.app/Contents/MacOS/Dusk --disable-vsync --rendering-driver vulkan -- --bench
# Vulkan because Godot's Metal driver has no GPU timers, and macOS paces a
# background window to the display, so wall-clock timing alone wobbles.
set -e
cd "$(dirname "$0")/.."
mode="${1:-quick}"
base="$PWD/tools/bench_baseline.json"
extra=""
[ "$2" = "--save" ] && extra="--bench-save=$base"
godot --path game --resolution 960x540 --disable-vsync --rendering-driver vulkan -- --bench="$mode" --bench-baseline="$base" $extra 2>&1 | grep BENCH
