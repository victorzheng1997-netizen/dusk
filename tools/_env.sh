# Shared helper sourced by tools/*.sh to locate the project-local Python
# and ffmpeg (tools/.venv) before falling back to PATH.

dusk_find_python() {
	_repo="$1"
	if [ -x "$_repo/tools/.venv/bin/python" ]; then
		echo "$_repo/tools/.venv/bin/python"
	elif command -v python3 >/dev/null 2>&1; then
		command -v python3
	fi
}

dusk_find_ffmpeg() {
	_repo="$1"
	if [ -n "${FFMPEG:-}" ] && [ -x "$FFMPEG" ]; then
		echo "$FFMPEG"
		return 0
	fi
	if command -v ffmpeg >/dev/null 2>&1; then
		command -v ffmpeg
		return 0
	fi
	if [ -x "$_repo/tools/.venv/bin/ffmpeg" ]; then
		echo "$_repo/tools/.venv/bin/ffmpeg"
		return 0
	fi
	_py="$(dusk_find_python "$_repo")"
	if [ -n "$_py" ]; then
		"$_py" -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())" 2>/dev/null || true
	fi
}
