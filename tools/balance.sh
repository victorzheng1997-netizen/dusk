#!/bin/sh
# Plays a chapter's fights thousands of times with the game's real battle
# rules and reports how hard each one is. Changes nothing in the game.
#   tools/balance.sh                        every fight in Chapter 1 (about a minute)
#   tools/balance.sh --only=pike,ring       report just these fights
#   tools/balance.sh --path="the crew"      only paths with this in their name
#   tools/balance.sh --set=battles.pike.enemies.0.level=12
#                                           try a change and compare with the
#                                           game as it is. Repeat or separate
#                                           with commas. Tables: battles,
#                                           species, moves.
#   tools/balance.sh --try=battles.pike.enemies.0.level=12 --try=battles.pike.enemies.0.level=13
#                                           several changes at once, each with
#                                           its own report. Takes what --set
#                                           takes. Use this, not a loop.
#   tools/balance.sh --moves=wick:lunge+ember_flick+kindle+black_flame
#                                           bring these once they're learned,
#                                           and compare with the usual four.
#                                           Commas between friends.
#   tools/balance.sh --traits=gull:sea_legs,wick:none
#                                           give friends this trait, or none,
#                                           and compare with their first.
#   tools/balance.sh --why=pike             what each move does, both ways
#   tools/balance.sh --quick                leave out the player who plans ahead
#   tools/balance.sh --runs=300             playthroughs per row (default 1000)
#   tools/balance.sh --seed=5               different luck (default 2026)
#   tools/balance.sh --route=chapter2       read tools/balance/chapter2.json
#   tools/balance.sh --route=campaign       one party from the first fight to
#                                           both rescues
# A route file lists the fights, companions and rests on each path through a
# chapter. "rest" is optional, so the report shows players who use it and
# players who rush. "heal" always happens. See tools/balance/README.md.
# Exit codes: 0 report printed, 2 bad arguments or data.
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
godot --headless --path "$repo/game" --import >/dev/null 2>&1 || true
for arg in "$@"; do
	case "$arg" in --try=*) exec python3 "$repo/tools/lib/balance_tries.py" "$@" ;; esac
done
exec godot --headless --no-header --path "$repo/game" --script res://tools/balance_sim.gd -- "--routes=$repo/tools/balance" "$@"
