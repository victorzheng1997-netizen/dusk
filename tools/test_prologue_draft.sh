#!/bin/sh
# Exercise all seven parts at reading speed and with rapid Confirm.
# A frame cap also catches blocked prompts, even when Godot exits with code 0.
set -eu
cd "$(dirname "$0")/.."
log=$(mktemp "${TMPDIR:-/tmp}/dusk-rehearsal.XXXXXX")
trap 'rm -f "$log"' EXIT
export GODOT_ARGS="--headless --fixed-fps 60 --quit-after 96000"
# Godot 4.7.2 headless shutdown baseline, measured on b589f6b. The replay
# skips the city. Keep both diagnostics visible and reject other errors.
dummy="^ERROR: 3 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit[.]$"
for mode in reading rapid; do
	set --
	if [ "$mode" = rapid ]; then set -- --fast; fi
	for choice in 0 1 2; do
		case "$choice" in
			0) tickets=before_we_left; laundry=window; route='CITY cafe=true leave=true low=false' ;;
			1) tickets=morning_bus; laundry=shelf; route='CITY cafe=false leave=false low=false' ;;
			2) tickets=morning_ada_cups; laundry=start; route='CITY cafe=false leave=false low=true' ;;
		esac
		echo "$mode, choice $choice"
		if ! tools/play_prologue_draft.sh --auto --pick="$choice" --goodbye="$choice" "$@" >"$log" 2>&1 ||
			! grep -Fxq "TICKETS after=$tickets" "$log" ||
			! grep -Fxq "LAUNDRY after=d4_$laundry" "$log" ||
			! grep -Fxq "$route" "$log" ||
			! grep -q '^PASS funeral save ' "$log" ||
			! grep -Fxq "PASS chapel approach" "$log" ||
			[ "$(grep -c '^PART ' "$log")" -ne 7 ] ||
			grep -Ev "$dummy" "$log" | grep -Eq 'SCRIPT ERROR|^ERROR:|^WARNING:'; then
			cat "$log" >&2
			exit 1
		fi
		grep -E "^All:|^TICKETS |^LAUNDRY |^CITY |^PASS |$dummy" "$log"
	done
done

# The replay menu must hand off the chosen memory, even on rapid Confirm.
dummy="^ERROR: 2 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit[.]$"
for choice in 0 1 2; do
	case "$choice" in
		0) memory=miss_kettle ;;
		1) memory=miss_pups ;;
		2) memory=miss_ada ;;
	esac
	echo "skip, choice $choice"
	if ! tools/play_prologue_draft.sh --auto --fast --replay --goodbye="$choice" >"$log" 2>&1 ||
		! grep -Fxq "PASS funeral save $memory" "$log" ||
		! grep -Fxq "PASS chapel approach" "$log" ||
		grep -q '^PART ' "$log" ||
		grep -Ev "$dummy" "$log" | grep -Eq 'SCRIPT ERROR|^ERROR:|^WARNING:'; then
		cat "$log" >&2
		exit 1
	fi
	grep -E "^PASS |$dummy" "$log"
done
