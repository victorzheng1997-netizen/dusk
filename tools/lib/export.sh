# Shared by tools/export_mac.sh and tools/export_windows.sh, which set $me,
# $repo, $py, $build and $stage, and define die().

# Stops if a map is older than the script that makes it, then imports.
ready_to_export() {
	# The map is generated, so don't ship one older than its layout.
	for map in harbour cottage bedroom churchyard chapel inn inn_room marsh cannery office records kennels marsh_road marsh_pen feed_room kit_home; do
		[ -s "game/maps/$map.tscn" ] || die "Missing $map map (run tools/dev.sh first)"
	done
	tools/prologue_maps.sh --check || die "Run tools/dev.sh to refresh prologue maps"
	stamp="game/.godot/harbour_build.sha256"
	if [ -f "$stamp" ] && [ "$(cat "$stamp")" != "$(shasum -a 256 game/world/harbour_layout.gd game/tools/build_harbour.gd game/world/world_scale.gd game/tools/harbour_architecture.gd game/tools/build_cottage.gd game/tools/build_chapel.gd game/tools/build_interior.gd game/tools/build_inn.gd game/tools/build_marsh.gd game/world/marsh_layout.gd game/tools/build_cannery.gd game/tools/build_paper.gd)" ]; then
		die "harbour.tscn is out of date (run tools/dev.sh first)"
	fi

	echo "$me: importing"
	if ! godot --headless --path game --import >"$stage/import.log" 2>&1; then
		tail -30 "$stage/import.log" >&2
		die "import failed"
	fi
}

# export_preset <preset> <file to make>
export_preset() {
	echo "$me: exporting"
	rc=0
	godot --headless --path game --export-release "$1" "$2" >"$stage/export.log" 2>&1 || rc=$?
	# Godot can exit 0 after a script failed to compile, so read the log too.
	if [ "$rc" -ne 0 ] || grep -q 'SCRIPT ERROR\|Parse Error\|Failed to load script\|Failed to export\|Project export for preset .* failed' "$stage/export.log"; then
		grep -A 2 'ERROR\|Parse Error' "$stage/export.log" | head -40 >&2 || true
		tail -20 "$stage/export.log" >&2
		die "export failed (godot exit $rc)"
	fi
	if grep -q 'ERROR:' "$stage/export.log"; then
		echo "$me: Godot logged errors but finished:" >&2
		grep 'ERROR:' "$stage/export.log" | sort | uniq -c >&2
	fi
}

# check_game <Dusk.pck, or a program with its pack inside>
# Is everything in it, and does it play? Each part runs in a new Godot. The
# editor can run an outside test script. An exported game can't.
check_game() {
	"$py" -I "$repo/tools/lib/check_pack.py" "$repo/game" "$1" || die "the pack is incomplete"
	pck="$1"
	home="$stage/check-home"
	mkdir -p "$home/Library/Application Support"
	for item in "New Game" Continue Bedroom Inn Marsh Cannery Office Opening City Resume Replay Home Legacy; do
		set -- "$item"
		frames=4200
		case "$item" in
			"New Game") frames=24000 ;;
			Office) frames=16000 ;;
			Legacy) home="$stage/legacy-home"; mkdir -p "$home/Library/Application Support" ;;
			Opening|City|Resume|Replay) set -- "$item" --long-opening; frames=24000 ;;
		esac
		log="$stage/smoke.log"
		if ! (cd "$stage" && HOME="$home" DUSK_CHECK_HOME="$home" godot --headless \
				--fixed-fps 60 --quit-after "$frames" --main-pack "$pck" \
				--script "$repo/tools/lib/check_export.gd" -- "$@") >"$log" 2>&1 \
				|| ! grep -q "^Pack check passed: $item" "$log" || grep -q "SCRIPT ERROR:" "$log"; then
			tail -30 "$log" >&2
			die "pack failed at $item"
		fi
		grep "^Pack check passed:" "$log"
	done
}

# Everything beside the game: START HERE, and the Extras folder.
# add_notes <folder> <mac|windows>
add_notes() {
	words="$repo/tools/friend"
	mkdir -p "$1/Extras"
	cat "$words/start_$2.txt" "$words/playing.txt" >"$1/START HERE.txt"
	[ ! -f "$words/check_$2.txt" ] || cat "$words/check_$2.txt" >>"$1/START HERE.txt"
	cp "$words/hints.txt" "$1/Extras/Hints (small spoilers).txt"
	cp "$repo/music/recordings.txt" "$1/Extras/Music Credits.txt"
}
