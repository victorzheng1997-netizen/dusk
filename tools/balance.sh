#!/bin/sh
# Plays a chapter's fights thousands of times with the game's real battle
# rules and reports how hard each one is. Changes nothing in the game.
#   tools/balance.sh                        every fight in Chapter 1 (about 25 s)
#   tools/balance.sh --only=pike,ring       report just these fights
#   tools/balance.sh --set=battles.pike.enemy.level=12
#                                           try a change and compare with the
#                                           game as it is. Repeat or separate
#                                           with commas. Tables: battles,
#                                           species, moves.
#   tools/balance.sh --why=pike             who is faster and what each move does
#   tools/balance.sh --expert               add a near-perfect player (minutes)
#   tools/balance.sh --runs=300             playthroughs per row (default 1000)
#   tools/balance.sh --seed=5               different luck (default 2026)
#   tools/balance.sh --route=chapter2       read tools/balance/chapter2.json
# A route file lists the fights, companions and rests on each path through a
# chapter. "rest" is optional, so the report shows players who use it and
# players who rush. "heal" always happens. See tools/balance/README.md.
# Exit codes: 0 report printed, 2 bad arguments or data.
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
godot --headless --path "$repo/game" --import >/dev/null 2>&1 || true
exec godot --headless --no-header --path "$repo/game" --script res://tools/balance_sim.gd -- "--routes=$repo/tools/balance" "$@"
