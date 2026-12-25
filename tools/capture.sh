#!/bin/sh
# Records the running game to an mp4 (and optional stills), then deletes the
# raw frames, so captures never pile up on disk (Vic, 2026-12-11).
#   tools/capture.sh <out.mp4> <frames> [--stills=120,300] [dev flags...]
#   tools/capture.sh <out.wav> --part=4 [--fast] [--goodbye=0..2]
# WAV records the master bus before its volume control, without speakers.
# e.g. tools/capture.sh build/m2c1/talk.mp4 600 --stills=200 --dev-pos=6,1 --dev-keys=60:confirm
# Stills land next to the mp4 as <name>_<frame>.png. 1920x1080, 60 fps.
# MP4 needs ffmpeg: on PATH, in tools/.venv (run tools/setup.sh), or FFMPEG=/path/to/ffmpeg.
set -e
repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/tools/_env.sh"
out="$1"; frames="$2"; shift 2
stills=""
case "$1" in --stills=*) stills="${1#--stills=}"; shift ;; esac
mkdir -p "$(dirname "$out")"
out_abs="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-capture.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM
cd "$repo"
case "$out" in
	*.wav)
		case "$frames" in
			--part=[1-7]) part="${frames#--part=}" ;;
			*) echo "capture.sh: expected a prologue part from --part=1 to --part=7" >&2; exit 2 ;;
		esac
		for arg in "$@"; do
			case "$arg" in
				--fast|--goodbye=[0-2]|--pick=[0-2]) ;;
				*) echo "capture.sh: unsupported WAV option: $arg" >&2; exit 2 ;;
			esac
		done
		tools/prologue_maps.sh --check
		mkdir -p "$tmp/home/Library/Application Support"
		# Run in real time. The rehearsal bounds the capture with a wall-clock timer.
		HOME="$tmp/home" DUSK_MIX_PATH="$tmp/mix.wav" godot --headless --audio-driver Dummy \
			--path game --max-fps 60 res://tools/draft/start.tscn \
			-- "$@" --auto --part="$part" --through="$part" >"$tmp/godot.log" 2>&1 \
			|| { tail -25 "$tmp/godot.log" >&2; exit 1; }
		# Same known headless shutdown message as test_prologue_draft.sh.
		dummy="^ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit[.]$"
		if [ ! -s "$tmp/mix.wav" ] || ! grep -q "^PART $part:" "$tmp/godot.log" ||
			grep -Ev "$dummy" "$tmp/godot.log" | grep -Eq 'SCRIPT ERROR:|^ERROR:'; then
			tail -25 "$tmp/godot.log" >&2
			exit 1
		fi
		mv "$tmp/mix.wav" "$out_abs"
		grep '^PART ' "$tmp/godot.log"
		exit 0 ;;
esac
ff="$(dusk_find_ffmpeg "$repo")"
[ -n "$ff" ] || { echo "capture.sh: no ffmpeg (run tools/setup.sh or set FFMPEG=...)" >&2; exit 1; }
# Flush the mixer after the requested duration. Trim those frames from both tracks.
duration="$(awk -v frames="$frames" 'BEGIN {printf "%.9f", frames / 60}')"
DUSK_TITLE_DIR="$tmp" DUSK_CAPTURE_FRAMES="$frames" godot --path game --resolution 1920x1080 --disable-vsync --write-movie "$tmp/movie.avi" --fixed-fps 60 \
	--quit-after "$((frames + 6))" -- "$@" >"$tmp/godot.log" 2>&1 || { tail -25 "$tmp/godot.log" >&2; exit 1; }
if grep -q 'SCRIPT ERROR:\|^ERROR:' "$tmp/godot.log"; then
	grep -A 3 'ERROR:' "$tmp/godot.log" >&2
	exit 1
fi
[ -s "$tmp/movie.avi" ] || { echo "capture.sh: no movie written" >&2; tail -5 "$tmp/godot.log" >&2; exit 1; }
"$ff" -y -loglevel error -i "$tmp/movie.avi" -t "$duration" -c:a aac -b:a 192k -vf scale=in_range=full:out_range=limited -color_range tv -c:v libx264 -pix_fmt yuv420p -crf 20 -preset fast -movflags +faststart "$out_abs"
base="${out_abs%.mp4}"
for s in $(echo "$stills" | tr ',' ' '); do
	"$ff" -y -loglevel error -i "$tmp/movie.avi" -vf "select=eq(n\\,$s)" -frames:v 1 "${base}_$s.png"
done
echo "capture.sh: $frames frames -> $out_abs (raw movie deleted)"
