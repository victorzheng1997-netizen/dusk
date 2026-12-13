#!/bin/sh
# THROWAWAY. Plays the rough version of the longer prologue. It has its own
# save, so it never touches the real one. Keys 1 to 7 jump between parts.
# Use --continue to restart the saved part or resume Chapter 1.
# Once the prologue is finished, X in the first scene skips to the funeral.
#   tools/play_prologue_draft.sh [--part=4] [--continue] [--replay] [--auto] [--stills=dir]
set -eu
cd "$(dirname "$0")/.."
for room in laundry city flat; do
	if [ ! -f "game/tools/draft/$room.tscn" ] || [ "game/tools/draft/build_$room.gd" -nt "game/tools/draft/$room.tscn" ]; then
		godot --headless --path game --script res://tools/draft/build_maps.gd -- "$room" >/dev/null
	fi
done
exec godot --path game ${GODOT_ARGS:-} res://tools/draft/start.tscn -- "$@"
