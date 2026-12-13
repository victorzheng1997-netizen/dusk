#!/bin/sh
# THROWAWAY. Plays the rough version of the longer prologue. It has its own
# save, so it never touches the real one. Keys 1 to 7 jump between parts.
#   tools/play_prologue_draft.sh [--part=4] [--auto] [--stills=dir]
set -eu
cd "$(dirname "$0")/.."
for room in laundry city flat; do
	if [ ! -f "game/tools/draft/$room.tscn" ] || [ "game/tools/draft/build_$room.gd" -nt "game/tools/draft/$room.tscn" ]; then
		godot --headless --path game --script res://tools/draft/build_maps.gd >/dev/null 2>&1
		break
	fi
done
exec godot --path game ${GODOT_ARGS:-} res://tools/draft/start.tscn -- "$@"
