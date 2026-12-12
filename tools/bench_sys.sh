#!/bin/sh
# Headless CPU, loading, memory and gameplay systems benchmark.
# Runs in a few seconds with no window or display required.
#   tools/bench_sys.sh                             all five suites
#   tools/bench_sys.sh --only=maps,physics,battle  subset of suites
#   tools/bench_sys.sh --scale=0.5                 scale iteration counts
#   tools/bench_sys.sh --json=<path>               write structured JSON report
#   tools/bench_sys.sh --baseline=<path>           compare against a baseline file
#   tools/bench_sys.sh --save                      save/update tools/sys_bench_baseline.json
#   tools/bench_sys.sh --save=<path>               save/update a custom baseline file
# Suites: maps, physics, battle, story, save_case
# Exit codes: 0 pass, 1 slower than baseline, 2 invalid run or error.
set -eu

repo="$(cd "$(dirname "$0")/.." && pwd)"
orig_pwd="$(pwd)"
default_base="$repo/tools/sys_bench_baseline.json"
only=""
scale=""
json_out=""
baseline=""
save_path=""

resolve_path() {
	case "$1" in
		/*) printf '%s\n' "$1" ;;
		*) printf '%s/%s\n' "$orig_pwd" "$1" ;;
	esac
}

for arg in "$@"; do
	case "$arg" in
		--only=*) only="${arg#--only=}" ;;
		--scale=*) scale="${arg#--scale=}" ;;
		--json=*) json_out="$(resolve_path "${arg#--json=}")" ;;
		--baseline=*) baseline="$(resolve_path "${arg#--baseline=}")" ;;
		--save) save_path="$default_base" ;;
		--save=*) save_path="$(resolve_path "${arg#--save=}")" ;;
		-h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "bench_sys.sh: unknown option: $arg" >&2; exit 2 ;;
	esac
done

bin="$(command -v godot)" || { echo "bench_sys.sh: godot not found" >&2; exit 2; }

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-sysbench.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM
mkdir -p "$tmp/home/Library/Application Support/Godot/app_userdata/Dusk" "$tmp/home/Library/Caches"
log="$tmp/run.log"

# Refresh Godot's global script class cache before running.
HOME="$tmp/home" "$bin" --headless --path "$repo/game" --import >/dev/null 2>&1 || true

set -- --headless --fixed-fps 60 --path "$repo/game" --script res://bench/run_sys_bench.gd --
[ -z "$only" ] || set -- "$@" "--only=$only"
[ -z "$scale" ] || set -- "$@" "--scale=$scale"
[ -z "$json_out" ] || set -- "$@" "--json=$json_out"
if [ -n "$baseline" ]; then
	set -- "$@" "--baseline=$baseline"
elif [ -f "$default_base" ]; then
	set -- "$@" "--baseline=$default_base"
fi
[ -z "$save_path" ] || set -- "$@" "--save=$save_path"

pid=""
cleanup() {
	[ -z "$pid" ] || kill -9 "$pid" 2>/dev/null || true
	rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

rc=0
HOME="$tmp/home" "$bin" "$@" >"$log" 2>&1 &
pid=$!
max="${SYSBENCH_MAX_SECONDS:-120}"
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
wait "$pid" 2>/dev/null || rc=$?
pid=""

grep '^SYSBENCH ' "$log" || true

if [ -n "$stuck" ]; then
	echo "bench_sys.sh: stopped after ${max}s without finishing" >&2
	tail -20 "$log" >&2
	exit 2
fi

if grep -q 'SCRIPT ERROR\|Parse Error' "$log"; then
	echo "bench_sys.sh: script errors during the run:" >&2
	grep -A 2 'SCRIPT ERROR\|Parse Error' "$log" | head -20 >&2
	exit 2
fi
result="$(grep '^SYSBENCH result: ' "$log" | tail -1 || true)"
if [ -z "$result" ]; then
	echo "bench_sys.sh: ended with no result (exit $rc)" >&2
	tail -20 "$log" >&2
	exit 2
fi
exit "$rc"
