# Prefer project Python. For ffmpeg try FFMPEG, PATH, then the project link.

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
}
