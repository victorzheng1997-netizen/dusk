#!/bin/sh
# GPU/CPU frame-cost benchmark on real hardware (not headless). Under a minute
# in quick mode.
#   tools/bench.sh                          quick: 1920x1080, ten viewpoints
#   tools/bench.sh pair                     1080p and 4K, including 1% lows in JSON
#   tools/bench.sh full                     720p, 1080p, 1440p, 4K and native size
#   tools/bench.sh --suite=quick|world|stress|all
#                                           quick (10 views), world (all maps),
#                                           stress (rain, walk, Beta 2 sets, 2v2 battle, title), all
#   tools/bench.sh --only=a,b               filter viewpoints by substring
#   tools/bench.sh --app                    exported build/Dusk/Dusk.app, not project
#   tools/bench.sh --app=<path>             another copy of the app
#   tools/bench.sh --graphics=low|balanced|high|max
#   tools/bench.sh --compare-presets        run all four presets side by side
#   tools/bench.sh --json=<path>            write structured JSON report
#   tools/bench.sh [mode] --save            make this run the baseline for this Mac
# Runs with a throwaway home folder, so it never reads or writes the player's
# saves, options or reports. Compares with tools/bench_baseline.json.
# Exit codes: 0 pass, 1 over the 60 fps budget or a view got more than 10%
# (and 0.2 ms) slower, 2 the run failed or its numbers can't be used.
# Vulkan because Godot's Metal driver has no GPU timers, and macOS paces a
# background window to the display, so wall-clock timing alone wobbles.
# A stuck run is stopped after BENCH_MAX_SECONDS (300 quick, 900 full).
set -eu

repo="$(cd "$(dirname "$0")/.." && pwd)"
orig_pwd="$(pwd)"
base="$repo/tools/bench_baseline.json"
mode=quick
suite=quick
only=""
app=""
save=""
graphics=high
json_out=""
compare_presets=""

resolve_path() {
	case "$1" in
		/*) printf '%s\n' "$1" ;;
		*) printf '%s/%s\n' "$orig_pwd" "$1" ;;
	esac
}

for arg in "$@"; do
	case "$arg" in
		quick|pair|full) mode="$arg" ;;
		--suite=quick|--suite=world|--suite=stress|--suite=all) suite="${arg#--suite=}" ;;
		--only=*) only="${arg#--only=}" ;;
		--save) save=1 ;;
		--app) app="$repo/build/Dusk/Dusk.app" ;;
		--app=*) app="$(resolve_path "${arg#--app=}")" ;;
		--graphics=max|--graphics=high|--graphics=balanced|--graphics=low) graphics="${arg#--graphics=}" ;;
		--compare-presets) compare_presets=1 ;;
		--json=*) json_out="$(resolve_path "${arg#--json=}")" ;;
		-h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "bench.sh: unknown option: $arg" >&2; exit 2 ;;
	esac
done

if [ -n "$compare_presets" ]; then
	if [ -n "$save" ]; then
		echo "bench.sh: --compare-presets cannot be combined with --save" >&2
		exit 2
	fi
	cmp_tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-bench-cmp.XXXXXX")"
	trap 'rm -rf "$cmp_tmp"' EXIT INT TERM
	worst_rc=0
	for preset in max high balanced low; do
		echo "=== Preset: $preset ==="
		set -- "$mode" "--suite=$suite" "--graphics=$preset" "--json=$cmp_tmp/$preset.json"
		[ -z "$only" ] || set -- "$@" "--only=$only"
		[ -z "$app" ] || set -- "$@" "--app=$app"
		rc=0
		"$0" "$@" || rc=$?
		if [ "$rc" -eq 2 ]; then
			exit 2
		fi
		if [ "$rc" -gt "$worst_rc" ]; then
			worst_rc="$rc"
		fi
	done
	python3 - "$cmp_tmp" "$json_out" <<'PY'
import json, os, sys

tmp_dir, out_path = sys.argv[1], sys.argv[2]
data = {}
for p in ("max", "high", "balanced", "low"):
    with open(os.path.join(tmp_dir, f"{p}.json")) as f:
        data[p] = json.load(f)

rows_by_preset = {
    p: {(r["res"], r["station"]): r for r in data[p]["rows"]}
    for p in ("max", "high", "balanced", "low")
}
keys = [(r["res"], r["station"]) for r in data["high"]["rows"]]

print()
print("PRESET COMPARISON (GPU p95 ms under load, draws on high -> low)")
print(f"{'render':<10} {'view':<12} | {'max':>7} {'high':>7} {'bal':>7} {'low':>7} | {'bal vs hi':>9} {'low vs hi':>9} | {'draws hi->lo':>12}")
for k in keys:
    peak = rows_by_preset["max"][k]["gpu"]["p95"]
    hi = rows_by_preset["high"][k]
    ba = rows_by_preset["balanced"][k]
    lo = rows_by_preset["low"][k]
    gh, gb, gl = hi["gpu"]["p95"], ba["gpu"]["p95"], lo["gpu"]["p95"]
    db = f"{(gb - gh) / gh * 100:+.0f}%" if gh > 0 else "-"
    dl = f"{(gl - gh) / gh * 100:+.0f}%" if gh > 0 else "-"
    print(f"{k[0]:<10} {k[1]:<12} | {peak:7.2f} {gh:7.2f} {gb:7.2f} {gl:7.2f} | {db:>9} {dl:>9} | {hi['draws']:>5}->{lo['draws']:<6}")

if out_path:
    with open(out_path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    print(f"Comparison JSON saved: {out_path}")
PY
	exit "$worst_rc"
fi

if [ -n "$app" ]; then
	bin="$app/Contents/MacOS/Dusk"
	[ -x "$bin" ] || { echo "bench.sh: no app at $app (run tools/export_mac.sh)" >&2; exit 2; }
	bin="$(cd "$(dirname "$bin")" && pwd)/Dusk"
else
	bin="$(command -v godot)" || { echo "bench.sh: godot not found" >&2; exit 2; }
fi

pid=""
tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-bench.XXXXXX")"
tmp="$(cd "$tmp" && pwd -P)"
cleanup() {
	[ -z "$pid" ] || kill -9 "$pid" 2>/dev/null || true
	rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
mkdir -p "$tmp/home/Library/Application Support/Godot/app_userdata/Dusk/shader_cache" "$tmp/home/Library/Caches"
log="$tmp/run.log"

set -- --always-on-top --audio-driver Dummy --resolution 960x540 --disable-vsync --rendering-driver vulkan -- \
	"--bench=$mode" "--bench-suite=$suite" "--bench-graphics=$graphics" "--bench-baseline=$base"
[ -z "$only" ] || set -- "$@" "--bench-only=$only"
[ -z "$save" ] || set -- "$@" "--bench-save=$base"
[ -z "$json_out" ] || set -- "$@" "--bench-json=$json_out"
[ -n "$app" ] || set -- --path "$repo/game" "$@"
cd "$tmp"
HOME="$tmp/home" "$bin" "$@" >"$log" 2>&1 &
pid=$!

if [ "$mode" = full ] || [ "$suite" = all ]; then max=900; else max=300; fi
max="${BENCH_MAX_SECONDS:-$max}"
waited=0
stuck=""
while kill -0 "$pid" 2>/dev/null; do
	if [ "$waited" -ge "$max" ]; then
		stuck=1
		kill -9 "$pid" 2>/dev/null || true
		break
	fi
	sleep 1
	waited=$((waited + 1))
done
rc=0
wait "$pid" 2>/dev/null || rc=$?
pid=""

grep '^BENCH ' "$log" | grep -v '^BENCH report:' || true

invalid() {
	echo "bench.sh: $1" >&2
	grep -A 2 'ERROR' "$log" | head -20 >&2 || true
	echo "--- last lines of the log:" >&2
	tail -15 "$log" >&2
	exit 2
}
[ -z "$stuck" ] || invalid "stopped after ${max}s without finishing"
result="$(grep '^BENCH result: ' "$log" | tail -1 || true)"
[ -n "$result" ] || invalid "ended with no result (exit $rc)"
if grep -q 'SCRIPT ERROR\|Parse Error' "$log"; then
	invalid "script errors during the run"
fi
case "$rc:$result" in
	"0:BENCH result: PASS"|"1:BENCH result: SLOW"*) ;;
	"2:BENCH result: INVALID"*) exit 2 ;;
	*) invalid "exit $rc does not match the result (crash on quit?)" ;;
esac
[ -n "$(find "$tmp/home" -name 'bench-*.txt')" ] || invalid "the report landed outside the throwaway home"
errors="$(grep -c 'ERROR:' "$log" || true)"
if [ "$errors" -gt 0 ]; then
	echo "bench.sh: $errors engine error(s) logged:" >&2
	grep 'ERROR:' "$log" | sort | uniq -c | head -10 >&2
fi
exit "$rc"
