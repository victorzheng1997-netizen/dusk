#!/bin/sh
# Creates a project-local Python venv at tools/.venv with pillow, numpy and
# imageio-ffmpeg, plus a tools/.venv/bin/ffmpeg symlink. No system installs.
# Usage: tools/setup.sh [--reinstall]
set -e
repo="$(cd "$(dirname "$0")/.." && pwd)"
venv="$repo/tools/.venv"
py="$venv/bin/python"
ff="$venv/bin/ffmpeg"

if [ "${1:-}" = "--reinstall" ]; then
	rm -rf "$venv"
fi

if [ -x "$py" ] && [ -x "$ff" ] && "$py" -c "import PIL, imageio_ffmpeg, numpy" >/dev/null 2>&1; then
	echo "setup.sh: tools/.venv already ready ($ff)"
	exit 0
fi

if command -v uv >/dev/null 2>&1; then
	[ -x "$py" ] || uv venv "$venv" >/dev/null
	uv pip install --python "$py" pillow imageio-ffmpeg numpy >/dev/null
else
	python3 -m venv "$venv"
	"$py" -m pip install --quiet --upgrade pip
	"$py" -m pip install --quiet pillow imageio-ffmpeg numpy
fi

ff_src="$("$py" -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")"
ln -sf "$ff_src" "$ff"
echo "setup.sh: ready at tools/.venv (ffmpeg -> $ff)"
