#!/bin/sh
# Pre-flight + test runner: refreshes Godot's import/class cache, rebuilds
# the maps when a layout, builder or world scale changes, then runs
# the headless test suite.
# Prints one short summary line (plus failure lines if tests fail).
#
# Usage: tools/dev.sh [--only=substring] [--no-test] [--force-harbour] [--force-prologue]
set -e

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"
. tools/lib/maps.sh

only=""
run_tests=1
force_harbour=0
force_prologue=0
for arg in "$@"; do
	case "$arg" in
		--only=*) only="$arg" ;;
		--no-test) run_tests=0 ;;
		--force-harbour) force_harbour=1 ;;
		--force-prologue) force_prologue=1 ;;
		-h|--help)
			sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "dev.sh: unknown option: $arg" >&2
			exit 2
			;;
	esac
done

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-dev.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM

t0="$(python3 -c 'import time; print(time.time())')"

# 1. Re-import assets and refresh Godot's global script class cache.
if ! godot --headless --path game --import >"$tmp/import.log" 2>&1; then
	echo "dev.sh: godot --import failed:" >&2
	tail -20 "$tmp/import.log" >&2
	exit 1
fi

# 2. Rebuild harbour.tscn only when layout or builder changed.
layout="game/world/harbour_layout.gd"
builder="game/tools/build_harbour.gd"
scene="game/maps/harbour.tscn"
stamp="game/.godot/harbour_build.sha256"

cur_hash="$(shasum -a 256 "$layout" "$builder" game/world/world_scale.gd game/tools/harbour_architecture.gd game/tools/build_cottage.gd game/tools/build_chapel.gd game/tools/build_interior.gd game/tools/build_inn.gd game/tools/build_marsh.gd game/world/marsh_layout.gd game/tools/build_cannery.gd game/tools/build_paper.gd)"
need_build=0
if [ "$force_harbour" -eq 1 ] || [ ! -f game/maps/cannery.tscn ] || [ ! -f game/maps/office.tscn ] || [ ! -f game/maps/marsh.tscn ] || [ ! -f "$scene" ] || [ ! -f game/maps/cottage.tscn ] || [ ! -f game/maps/bedroom.tscn ] || [ ! -f game/maps/churchyard.tscn ] || [ ! -f game/maps/chapel.tscn ] || [ ! -f game/maps/inn.tscn ] || [ ! -f game/maps/inn_room.tscn ] \
	|| [ ! -f game/maps/records.tscn ] || [ ! -f game/maps/kennels.tscn ] || [ ! -f game/maps/marsh_road.tscn ] \
	|| [ ! -f game/maps/marsh_pen.tscn ] || [ ! -f game/maps/feed_room.tscn ] || [ ! -f game/maps/kit_home.tscn ] || [ ! -f game/maps/practice.tscn ] || [ ! -f game/maps/west_road.tscn ] || [ ! -f game/maps/barney_home.tscn ] \
	|| [ ! -f game/maps/grace_home.tscn ] || [ ! -f game/maps/fire_room.tscn ] || [ ! -f game/maps/fire_city.tscn ] || [ ! -f game/maps/fire_flat.tscn ]; then
	need_build=1
elif [ -f "$stamp" ]; then
	prev_hash="$(cat "$stamp")"
	if [ "$cur_hash" != "$prev_hash" ] || [ "$layout" -nt "$scene" ] || [ "$builder" -nt "$scene" ]; then
		need_build=1
	fi
else
	need_build=1
fi

harbour_status="skipped"
if [ "$need_build" -eq 1 ]; then
	# A rebuild that only reshuffles Godot's random node IDs keeps the old files.
	dusk_maps_snapshot "$tmp/maps" game/maps/*.tscn
	# Godot exits 0 when a --script fails to parse, so check the log too.
	if ! godot --headless --path game --script res://tools/build_harbour.gd >"$tmp/harbour.log" 2>&1 \
		|| grep -q "SCRIPT ERROR\|Parse Error\|Failed to load script" "$tmp/harbour.log"; then
		echo "dev.sh: build_harbour.gd failed:" >&2
		tail -20 "$tmp/harbour.log" >&2
		exit 1
	fi
	changed="$(dusk_maps_restore_same "$tmp/maps" game/maps/*.tscn)"
	harbour_status="rebuilt ($changed changed)"
fi
mkdir -p "$(dirname "$stamp")"
printf '%s\n' "$cur_hash" >"$stamp"

# 2b. Rebuild prologue maps when any room or shared builder changed.
if [ "$force_harbour" -eq 1 ] || [ "$force_prologue" -eq 1 ]; then
	prologue_status="$(tools/prologue_maps.sh --force --status)"
else
	prologue_status="$(tools/prologue_maps.sh --status)"
fi

# 3. Run the headless test suite (unless --no-test).
test_status="tests skipped"
rc=0
if [ "$run_tests" -eq 1 ]; then
	python3 tools/lib/run_tests.py ${only:+"$only"} >"$tmp/test.log" 2>&1 || rc=$?
	summary="$(grep -E '^PASS [0-9]+ / FAIL [0-9]+' "$tmp/test.log" | tail -1 || true)"
	if [ "$rc" -ne 0 ]; then
		grep -v '^PASS ' "$tmp/test.log" >&2 || true
	fi
	if [ -n "$summary" ]; then
		if [ -n "$only" ]; then
			test_status="$summary ($only)"
		else
			test_status="$summary"
		fi
	else
		test_status="tests failed (rc=$rc)"
	fi
fi

elapsed="$(python3 -c 'import sys, time; print(f"{time.time() - float(sys.argv[1]):.1f}s")' "$t0")"
echo "dev.sh: import ok | harbour $harbour_status | prologue $prologue_status | $test_status ($elapsed)"
exit "$rc"
