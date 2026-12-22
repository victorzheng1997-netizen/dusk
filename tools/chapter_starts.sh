#!/bin/sh
# Remakes the ready-made chapter starts (game/data/chapters), which chapter
# select uses when the player has no copy of their own. The thorough bot plays
# the whole story and its game is copied as each chapter begins. Run it after
# a story change that alters what a save holds. Takes about a minute.
# Usage: tools/chapter_starts.sh
set -e
cd "$(dirname "$0")/.."
tmp="$(mktemp -d "${TMPDIR:-/tmp}/dusk-chapters.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT INT TERM
DUSK_CHAPTER_STARTS="$tmp" tools/playthrough.sh --only=thorough
mkdir -p game/data/chapters
python3 - "$tmp" <<'PY'
import json, sys
from pathlib import Path
made = sorted(Path(sys.argv[1]).glob("*.json"))
if len(made) != 9:
    sys.exit(f"chapter_starts: expected 9 starts, got {len(made)}")
for path in made:
    save = json.loads(path.read_text())
    # The bot's conversations and what it had read aren't the player's.
    save.update(log=[], looked={}, notes_read=[], map_pin="")
    Path("game/data/chapters", path.name).write_text(json.dumps(save, ensure_ascii=False, separators=(",", ":")) + "\n")
print("chapter_starts: wrote 9 starts")
PY
