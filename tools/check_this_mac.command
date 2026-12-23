#!/bin/sh
# Check this Mac: times Dusk's busiest places and writes a short report to the
# Desktop to send back. Ships in Extras, beside Dusk.app, as "Check this
# Mac.command". Double-click it. macOS blocks it the first time, like the app:
# allow it in System Settings, Privacy & Security.
# Everything it makes, apart from the report, is deleted when it ends.
#
# Developers:
#   tools/check_this_mac.command [--app=path] [--only=a,b] [--out=dir] [--no-reveal]
#   --only  limits the views (as tools/bench.sh --only), for a quick try
#   --out   where the report goes (default the Desktop)
set -u

here="$(cd "$(dirname "$0")" && pwd)"
app=""
only=""
out="$HOME/Desktop"
reveal=1
for arg in "$@"; do
	case "$arg" in
		--app=*) app="${arg#--app=}" ;;
		--only=*) only="${arg#--only=}" ;;
		--out=*) out="${arg#--out=}" ;;
		--no-reveal) reveal="" ;;
		*) echo "Unknown option: $arg" >&2; exit 2 ;;
	esac
done

if [ -z "$app" ]; then
	for c in "$here/Dusk.app" "$here/../Dusk.app" "$here/../build/Dusk/Dusk.app" "/Applications/Dusk.app" \
		"$HOME/Applications/Dusk.app" "$HOME/Desktop/Dusk.app" "$HOME/Downloads/Dusk/Dusk.app"; do
		if [ -x "$c/Contents/MacOS/Dusk" ]; then app="$c"; break; fi
	done
fi
bin="$app/Contents/MacOS/Dusk"
if [ -z "$app" ] || [ ! -x "$bin" ]; then
	echo "Couldn't find Dusk.app. Keep this file in the Extras folder, beside Dusk.app, and try again."
	exit 1
fi
[ -d "$out" ] || mkdir -p "$out" || { echo "Can't write to $out"; exit 1; }

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-check.XXXXXX")"
pid=""
cleanup() {
	[ -z "$pid" ] || kill -9 "$pid" 2>/dev/null || true
	rm -rf "$tmp"
}
trap cleanup EXIT
trap 'echo; echo "Stopped. No report was written."; exit 130' INT
trap 'exit 143' TERM

# One pass of the game's own benchmark at 1080p on every view. Each pass gets
# a throwaway home folder, so nothing touches saves, options or caches.
run_pass() {
	driver="$1"
	home="$tmp/$driver"
	mkdir -p "$home/Library/Application Support/Godot/app_userdata/Dusk" "$home/Library/Caches"
	set -- --always-on-top --audio-driver Dummy --resolution 960x540 --disable-vsync \
		--rendering-driver "$driver" -- --bench=quick --bench-suite=all --bench-graphics=high
	[ -z "$only" ] || set -- "$@" "--bench-only=$only"
	(cd "$tmp" && HOME="$home" exec "$bin" "$@") >"$tmp/$driver.log" 2>&1 &
	pid=$!
	waited=0
	while kill -0 "$pid" 2>/dev/null; do
		if [ "$waited" -ge 900 ]; then
			kill -9 "$pid" 2>/dev/null || true
			echo "BENCH result: INVALID: stopped after 15 minutes" >>"$tmp/$driver.log"
			break
		fi
		sleep 1
		waited=$((waited + 1))
	done
	wait "$pid" 2>/dev/null || true
	pid=""
	echo "$waited" >"$tmp/$driver.seconds"
}

# A pass's report, or why there isn't one.
report_of() {
	found="$(find "$tmp/$1" -name 'bench-*.txt' 2>/dev/null | head -1)"
	if [ -n "$found" ]; then
		cat "$found"
	else
		echo "This pass didn't finish. The last lines it printed:"
		grep -v '^$' "$tmp/$1.log" | tail -20
	fi
}

summary_of() {
	report_of "$1" | grep -E 'slowest view|BENCH result|BENCH note' | grep -v 'no GPU timers' | sed 's/^BENCH /    /'
}

hw() {
	system_profiler SPHardwareDataType 2>/dev/null | sed -n "s/^ *$1: //p" | head -1
}

clear 2>/dev/null || true
cat <<'MSG'
Dusk: check this Mac

Dusk will open a small window and visit each of its places twice, once for
each graphics system the Mac has. It takes five to ten minutes.

For a fair result: plug the Mac in, close other apps, and leave it alone
until this window says Done. Press Control-C to stop early.

MSG

echo "Pass 1 of 2 (Vulkan)..."
run_pass vulkan
echo "Pass 2 of 2 (Metal)..."
run_pass metal

stamp="$(date '+%Y-%m-%d %H.%M')"
report="$out/Dusk check $stamp.txt"
{
	echo "DUSK MAC CHECK"
	date '+%d %B %Y, %H:%M'
	echo
	echo "Mac: $(hw 'Model Name') ($(hw 'Model Identifier'))"
	echo "Chip: $(hw 'Chip'), $(hw 'Total Number of Cores') cores, $(hw 'Memory')"
	echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
	echo "Power: $(pmset -g batt 2>/dev/null | sed -n "s/^Now drawing from '\(.*\)'/\1/p")"
	if pmset -g 2>/dev/null | grep -q 'lowpowermode *1'; then echo "Low Power Mode: on"; fi
	echo "Dusk: $(defaults read "$app/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo unknown)"
	echo
	echo "SUMMARY (the 60 fps budget is 16.7 ms a frame)"
	echo "  Vulkan, timed on the GPU ($(cat "$tmp/vulkan.seconds") s):"
	summary_of vulkan
	echo "  Metal, what the game uses ($(cat "$tmp/metal.seconds") s):"
	summary_of metal
	echo
	echo "=== Vulkan ==="
	report_of vulkan
	echo
	echo "=== Metal ==="
	report_of metal
} >"$report"

echo
echo "Done. The report is in $out:"
echo "    $(basename "$report")"
echo "Please send that file back. You can close this window now."
[ -z "$reveal" ] || open -R "$report"
