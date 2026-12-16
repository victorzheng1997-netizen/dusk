#!/bin/sh
# Standalone design study. Use a throwaway Godot profile even for preferences.
set -eu
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
profile=$(mktemp -d "/tmp/dusk-party.XXXXXX")
trap 'rm -rf "$profile"' EXIT
mkdir -p "$profile/Library/Application Support/Godot/app_userdata/Dusk"
HOME="$profile" godot --path game --script "$PWD/tools/lib/party_concepts.gd" -- "$@"
