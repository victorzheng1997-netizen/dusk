# Shared by dev, prologue and export scripts. Run from the repository root.
# Game.MAPS and Game.VISITS together name every generated town scene.
dusk_check_maps() {
	maps="$(sed -nE '/^const (MAPS|VISITS) := \{/,/^}/s@.*"res://(maps/[^"]+\.tscn)".*@game/\1@p' game/autoload/game.gd)" || return 1
	[ -n "$maps" ] || return 1
	for map in $maps; do
		[ -s "$map" ] || { echo "Missing $map" >&2; return 1; }
	done
}

dusk_map_inputs() {
	shasum -a 256 game/world/harbour_layout.gd game/tools/build_harbour.gd \
		game/world/world_scale.gd game/tools/harbour_architecture.gd \
		game/tools/build_cottage.gd game/tools/build_chapel.gd game/tools/build_interior.gd \
		game/tools/build_inn.gd game/tools/build_marsh.gd game/world/marsh_layout.gd \
		game/tools/build_cannery.gd game/tools/build_paper.gd
}

# Godot gives every node a new random unique_id each time a scene is saved,
# and writes "shader_parameter/x = null" for uniforms left at their default
# depending on how the material was built. Neither changes the map. These
# helpers compare scenes without them, so a rebuild that changes nothing
# else leaves the committed file alone instead of churning hundreds of lines.

# The scene with the random IDs and default-valued uniforms taken out.
dusk_map_normal() {
	sed -E -e 's/ unique_id=[0-9]+//' -e '/^shader_parameter\/[A-Za-z0-9_]+ = null$/d' "$1"
}

# Copies each existing scene into the folder $1 before a rebuild.
dusk_maps_snapshot() {
	keep="$1"
	shift
	mkdir -p "$keep"
	for scene in "$@"; do
		if [ -f "$scene" ]; then
			cp "$scene" "$keep/$(echo "$scene" | tr '/' '_')"
		fi
	done
}

# After a rebuild: puts the old file back wherever only the IDs changed.
# The restored file gets a fresh modification time, so it still counts as
# newer than its builders. Prints how many scenes really changed.
dusk_maps_restore_same() {
	keep="$1"
	shift
	changed=0
	for scene in "$@"; do
		old="$keep/$(echo "$scene" | tr '/' '_')"
		if [ -f "$old" ] && [ -f "$scene" ] \
				&& [ "$(dusk_map_normal "$old" | shasum -a 256)" = "$(dusk_map_normal "$scene" | shasum -a 256)" ]; then
			cat "$old" >"$scene"
		else
			changed=$((changed + 1))
		fi
	done
	echo "$changed"
}
