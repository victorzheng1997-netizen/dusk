#!/bin/sh
# Does this version look the same? Photographs the benchmark's 43 views at
# 1080p in an older version and in your files, and compares every pixel.
#   tools/compare_shots.sh                 all views, against the last commit (about a minute)
#   tools/compare_shots.sh --only=tavern   views whose names contain this
#   tools/compare_shots.sh --against=main  any branch or commit
#   tools/compare_shots.sh --graphics=max  low, balanced, high or max
# A few pixels out by 2 levels in 255 or less are ignored: the game differs
# from itself by that much. Views that changed go in build/compare_shots.
# It sees still pictures only. Particles are hidden, and it can't judge
# movement, cutscenes, fights in progress or menus: use tools/shoot.sh.
# Opens four small windows. Leave them uncovered.
# Exit codes: 0 the same, 1 something looks different, 2 it couldn't run.
repo="$(cd "$(dirname "$0")/.." && pwd)"
case "${1:-}" in -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
. "$repo/tools/_env.sh"
exec "$(dusk_find_python "$repo")" -B "$repo/tools/lib/compare_shots.py" "$@"
