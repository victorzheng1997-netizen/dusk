#!/bin/sh
# Checks that a cleanup changed nothing. Plays recorded routes on an older
# version of the game and on the files as they are now, then compares every
# frame: where everyone stands, poses, camera, scenery, lights, dialogue,
# story flags, the case file and the party.
#   tools/compare.sh                     all routes, against the last commit
#   tools/compare.sh cannery marsh       just these lists from tools/shots
#   tools/compare.sh --against=main      against any branch or commit
# It can't hear sounds or see shaders, particles and menus. For those, use
# tools/shoot.sh. Changing dialogue or staging on purpose shows up here too.
# Runs without a window, in throwaway home folders, and deletes the old copy.
# Exit codes: 0 identical, 1 something changed, 2 a route couldn't be played.
set -u

repo="$(cd "$(dirname "$0")/.." && pwd)"
ref=HEAD
routes=""
for arg in "$@"; do
	case "$arg" in
		--against=*) ref="${arg#--against=}" ;;
		-h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		-*) echo "compare.sh: unknown option $arg" >&2; exit 2 ;;
		*) routes="$routes $arg" ;;
	esac
done
[ -n "$routes" ] || routes="prologue funeral homecoming adas_note kit_and_pip inn gull_retry harbour_ending marsh cannery lad_win lad_loss two_taps"
for route in $routes; do
	[ -f "$repo/tools/shots/$route.json" ] || { echo "compare.sh: no tools/shots/$route.json" >&2; exit 2; }
done
commit="$(git -C "$repo" rev-parse --verify --quiet "$ref^{commit}")" || { echo "compare.sh: no commit called $ref" >&2; exit 2; }

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-compare.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
trap 'exit 2' INT TERM
mkdir -p "$tmp/old"
git -C "$repo" archive "$commit" game | tar -x -C "$tmp/old" || exit 2
godot --headless --path "$repo/game" --import >/dev/null 2>&1
# Start from the current import cache, so only changed art imports again.
cp -Rc "$repo/game/.godot" "$tmp/old/game/.godot" 2>/dev/null || cp -R "$repo/game/.godot" "$tmp/old/game/.godot"
godot --headless --path "$tmp/old/game" --import >/dev/null 2>&1

# play <game folder> <route> <name>: writes $tmp/<name>.txt. A route that
# hangs is stopped after two minutes.
play() {
	start=""
	case "$2" in prologue) start=--dev-prologue ;; funeral) start=--dev-funeral ;; esac
	mkdir -p "$tmp/home_$3"
	HOME="$tmp/home_$3" godot --headless --fixed-fps 60 --path "$1" --script "$repo/tools/lib/replay.gd" -- \
		$start "--dev-shot=$repo/tools/shots/$2.json" "--dev-shot-report=$tmp/$3.json" "--replay-log=$tmp/$3.txt" >"$tmp/$3.log" 2>&1 &
	pid=$!
	waited=0
	while kill -0 "$pid" 2>/dev/null; do
		sleep 0.2
		waited=$((waited + 1))
		[ "$waited" -lt 600 ] || kill "$pid" 2>/dev/null
	done
	wait "$pid" 2>/dev/null
	[ -s "$tmp/$3.json" ] && [ -s "$tmp/$3.txt" ] && ! grep -q 'SCRIPT ERROR' "$tmp/$3.log"
}

echo "Comparing with $(git -C "$repo" log -1 --format='%h %s' "$commit")"
status=0
for route in $routes; do
	rm -f "$tmp"/old.* "$tmp"/new.* "$tmp"/again.*
	play "$tmp/old/game" "$route" old & old_job=$!
	play "$repo/game" "$route" new; new_ok=$?
	wait "$old_job"; old_ok=$?
	if [ "$old_ok" -ne 0 ] || [ "$new_ok" -ne 0 ]; then
		which="the old version"; name=old
		[ "$new_ok" -eq 0 ] || { which="this version"; name=new; }
		echo "FAILED     $route didn't finish on $which"
		grep -m 3 -A 1 'SCRIPT ERROR' "$tmp/$name.log" | sed 's/^/             /'
		status=2
	elif cmp -s "$tmp/old.txt" "$tmp/new.txt"; then
		frames="$(tail -1 "$tmp/new.txt" | cut -f 1)"
		echo "same       $route ($frames frames)"
	elif play "$repo/game" "$route" again && ! cmp -s "$tmp/new.txt" "$tmp/again.txt"; then
		echo "UNSTEADY   $route plays differently every time, so it can't be compared"
		[ "$status" -eq 2 ] || status=1
	else
		[ "$status" -eq 2 ] || status=1
		echo "DIFFERENT  $route"
		# The first frame that differs, side by side.
		awk -F '\t' '
			NR == FNR { old[FNR] = $0; count = FNR; next }
			!at && $0 != old[FNR] { split(old[FNR], o, "\t"); at = (o[1] == "" || $1 + 0 < o[1] + 0) ? $1 + 0 : o[1] + 0 }
			$1 { new[FNR] = $0; last = FNR }
			END {
				if (!at) { split(old[last + 1], o, "\t"); at = o[1] + 0 }
				printf "             first at frame %d (%.1f s)\n", at, at / 60
				for (i = 1; i <= count; i++) { split(old[i], o, "\t"); if (o[1] + 0 == at) was[o[2]] = o[3] }
				for (i = 1; i <= last; i++) { split(new[i], n, "\t"); if (n[1] + 0 == at) { is[n[2]] = n[3]; all[n[2]] = 1 } }
				for (k in was) all[k] = 1
				for (k in all) if (was[k] != is[k] && shown++ < 6)
					printf "             %s\n               was: %s\n               now: %s\n", k, (k in was ? was[k] : "no change"), (k in is ? is[k] : "no change")
			}' "$tmp/old.txt" "$tmp/new.txt"
	fi
done
case "$status" in
	0) echo "Nothing changed." ;;
	1) echo "Something changed. Check whether it was meant to." ;;
	2) echo "At least one route couldn't be played." ;;
esac
exit "$status"
