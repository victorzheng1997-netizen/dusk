#!/bin/sh
# Exercise all seven parts at reading speed and with rapid Confirm.
# A frame cap also catches blocked prompts, even when Godot exits with code 0.
set -eu
cd "$(dirname "$0")/.."
log=$(mktemp "${TMPDIR:-/tmp}/dusk-rehearsal.XXXXXX")
trap 'rm -f "$log"' EXIT
export GODOT_ARGS="--headless --fixed-fps 60 --quit-after 45000"
# The unmodified churchyard also emits one dummy renderer RID on headless
# shutdown. Keep that diagnostic visible and fail on any additional errors.
dummy="^ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit[.]$"
for mode in reading rapid; do
	set --
	if [ "$mode" = rapid ]; then set -- --fast; fi
	for choice in 0 1 2; do
		case "$choice" in
			0) route='CITY cafe=true leave=true low=false' ;;
			1) route='CITY cafe=false leave=false low=false' ;;
			2) route='CITY cafe=false leave=false low=true' ;;
		esac
		echo "$mode, choice $choice"
		if ! tools/play_prologue_draft.sh --auto --pick="$choice" --goodbye="$choice" "$@" >"$log" 2>&1 ||
			! grep -Fxq "$route" "$log" ||
			! grep -q '^PASS funeral save ' "$log" ||
			[ "$(grep -c '^PART ' "$log")" -ne 7 ] ||
			grep -Ev "$dummy" "$log" | grep -Eq 'SCRIPT ERROR|^ERROR:|^WARNING:'; then
			cat "$log" >&2
			exit 1
		fi
		grep -E "^All:|^CITY |^PASS |$dummy" "$log"
	done
done
