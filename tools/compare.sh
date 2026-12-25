#!/bin/sh
# Checks that a cleanup changed nothing. Plays recorded routes on an older
# version of the game and on the files as they are now, then compares every
# frame: where everyone stands, poses, camera, scenery, lights, dialogue,
# story flags, the case file and the party.
#   tools/compare.sh                     all routes, against the last commit
#   tools/compare.sh cannery marsh       just these lists from tools/shots
#   tools/compare.sh --against=main      against any branch or commit
# It can't hear sounds or see shaders, particles and menus. For those, use
# tools/shoot.sh. Changing dialogue or staging on purpose shows up here too.
# Runs without a window, in throwaway home folders, and deletes the old copy.
# Exit codes: 0 identical, 1 something changed, 2 a route couldn't be played.
repo="$(cd "$(dirname "$0")/.." && pwd)"
case "${1:-}" in -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
exec python3 -B "$repo/tools/lib/compare.py" "$@"
