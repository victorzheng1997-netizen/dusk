#!/bin/sh
# Builds or checks the generated prologue scenes (game/prologue/{laundry,city,flat}.tscn).
# Tracks both per-room builders and shared builder dependencies via mtime and SHA-256 stamps.
# The scene is hashed without Godot's random node IDs (tools/lib/maps.sh), and a
# rebuild that only reshuffles those IDs keeps the committed file.
#
# Usage:
#   tools/prologue_maps.sh [--force] [--status] [laundry|city|flat ...]
#   tools/prologue_maps.sh --check [laundry|city|flat ...]
#
# --check is strictly non-writing (suitable for tools/export_mac.sh): exits 0 if all
# requested rooms exist, are non-empty, and are up to date; exits 1 with a diagnostic
# on stderr otherwise.
set -eu

repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo"
. tools/lib/maps.sh

mode="build"
force=0
print_status=0
rooms=""

for arg in "$@"; do
	case "$arg" in
		--check) mode="check" ;;
		--force) force=1 ;;
		--status) print_status=1 ;;
		laundry|city|flat)
			rooms="${rooms:+$rooms }$arg"
			;;
		-h|--help)
			sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "prologue_maps.sh: unknown option or room: $arg" >&2
			exit 2
			;;
	esac
done

if [ -z "$rooms" ]; then
	rooms="laundry city flat"
fi

if [ "$mode" = "check" ] && [ "$force" -eq 1 ]; then
	echo "prologue_maps.sh: --check cannot be combined with --force" >&2
	exit 2
fi

# Print dependency paths (one per line) for a given room.
# Keep shared builder scripts in sync with game/tools/build_prologue_maps.gd.
room_deps() {
	printf '%s\n' game/tools/build_prologue_maps.gd game/tools/build_harbour.gd game/world/harbour_layout.gd game/world/world_scale.gd
	case "$1" in
		laundry|flat) printf '%s\n' game/tools/build_interior.gd ;;
	esac
	printf '%s\n' "game/tools/build_$1.gd"
}

room_hash() {
	# shellcheck disable=SC2046
	shasum -a 256 $(room_deps "$1")
	dusk_map_normal "game/prologue/$1.tscn" | shasum -a 256
}

room_stale_reason() {
	room="$1"
	scene="game/prologue/$room.tscn"
	stamp="game/.godot/prologue_${room}_build.sha256"

	if [ ! -s "$scene" ]; then
		printf 'missing or empty'
		return 0
	fi
	for dep in $(room_deps "$room"); do
		if [ ! -f "$dep" ]; then
			printf 'missing dependency %s' "$dep"
			return 0
		fi
		if [ "$dep" -nt "$scene" ]; then
			printf 'older than %s' "$dep"
			return 0
		fi
	done
	cur_hash="$(room_hash "$room")"
	if [ -f "$stamp" ]; then
		prev_hash="$(cat "$stamp")"
		if [ "$cur_hash" != "$prev_hash" ]; then
			printf 'builder inputs or generated scene changed'
			return 0
		fi
	else
		printf 'no build stamp'
		return 0
	fi
	return 1
}

if [ "$mode" = "check" ]; then
	bad=0
	for room in $rooms; do
		if reason="$(room_stale_reason "$room")"; then
			echo "prologue_maps.sh: game/prologue/$room.tscn is out of date ($reason; run tools/dev.sh)" >&2
			bad=1
		fi
	done
	exit "$bad"
fi

stale=""
for room in $rooms; do
	if [ "$force" -eq 1 ] || room_stale_reason "$room" >/dev/null; then
		stale="${stale:+$stale }$room"
	fi
done

if [ -z "$stale" ]; then
	if [ "$print_status" -eq 1 ]; then
		echo "skipped"
	fi
	exit 0
fi

log="$(mktemp "${TMPDIR:-/tmp}/dusk-prologue-maps.XXXXXX")"
keep="$(mktemp -d "${TMPDIR:-/tmp}/dusk-prologue-keep.XXXXXX")"
trap 'rm -rf "$log" "$keep"' EXIT INT TERM
scenes=""
for room in $stale; do
	scenes="${scenes:+$scenes }game/prologue/$room.tscn"
done
# shellcheck disable=SC2086
dusk_maps_snapshot "$keep" $scenes

# Godot can exit 0 when a --script fails to parse, so check the log too.
# shellcheck disable=SC2086
if ! godot --headless --path game --script res://tools/build_prologue_maps.gd -- $stale >"$log" 2>&1 \
	|| grep -q "SCRIPT ERROR\|Parse Error\|Failed to load script" "$log"; then
	echo "prologue_maps.sh: build_prologue_maps.gd failed for ($stale):" >&2
	tail -20 "$log" >&2
	exit 1
fi

# shellcheck disable=SC2086
changed="$(dusk_maps_restore_same "$keep" $scenes)"
mkdir -p game/.godot
for room in $stale; do
	scene="game/prologue/$room.tscn"
	if [ ! -s "$scene" ]; then
		echo "prologue_maps.sh: $scene was not written" >&2
		tail -20 "$log" >&2
		exit 1
	fi
	room_hash "$room" >"game/.godot/prologue_${room}_build.sha256"
done

if [ "$print_status" -eq 1 ]; then
	echo "rebuilt ($stale, $changed changed)"
fi
