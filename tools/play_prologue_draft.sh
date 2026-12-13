#!/bin/sh
# THROWAWAY. Plays the rough version of the longer prologue. It has its own
# save, so it never touches the real one. Keys 1 to 7 jump between parts.
# Use --continue to restart the saved part or resume Chapter 1.
# Once the prologue is finished, K in the first scene skips to the funeral.
#   tools/play_prologue_draft.sh [--part=4] [--continue] [--replay] [--auto] [--stills=dir]
set -eu
cd "$(dirname "$0")/.."
tools/prologue_maps.sh
exec godot --path game ${GODOT_ARGS:-} res://tools/draft/start.tscn -- "$@"
