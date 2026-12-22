#!/bin/sh
# Is this version faster? Times an older version and your files in short turns,
# so the Mac speeding up or slowing down affects both. tools/bench.sh compares
# with saved times instead, which can be up to 20% out for that reason.
#   tools/bench_ab.sh                      ten views, against the last commit (under two minutes)
#   tools/bench_ab.sh --only=tavern,office views whose names contain these
#   tools/bench_ab.sh --suite=all          quick, world, stress or all, as in bench.sh
#   tools/bench_ab.sh --against=main~3     any branch or commit
#   tools/bench_ab.sh --graphics=low       low, balanced, high or max
#   tools/bench_ab.sh --rounds=4           more turns, for a small gain
# A view counts as faster or slower only when every round says so by over 5%.
# Run it with nothing else going on. It opens windows, in throwaway home
# folders, and deletes the old copy.
# Exit codes: 0 nothing slower, 1 a view is slower, 2 it couldn't be timed.
case "${1:-}" in -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
exec python3 -B "$(dirname "$0")/lib/bench_ab.py" "$@"
