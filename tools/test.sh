#!/bin/sh
# Runs the headless test suite, several copies of Godot at once, each with its
# own share of the tests and a throwaway home folder (tools/lib/run_tests.py).
# Usage: tools/test.sh [--only=substring] [--jobs=N] [--times]
#   --times also lists the 25 slowest tests.
cd "$(dirname "$0")/.." || exit 1
godot --headless --path game --import >/dev/null 2>&1
exec python3 tools/lib/run_tests.py "$@"
