#!/bin/sh
# Runs the headless test suite fast: --fixed-fps 60 plus an uncapped frame
# rate (set in run_tests.gd) runs physics ticks as fast as the CPU allows
# instead of in real time. Pass --only=substring to filter.
# Usage: tools/test.sh [--only=substring]
cd "$(dirname "$0")/.." || exit 1
godot --headless --path game --import >/dev/null 2>&1
exec godot --headless --fixed-fps 60 --path game --script res://tests/run_tests.gd -- "$@"
