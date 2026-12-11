# Credits

Dusk is made by one person working with AI models. Everyone who shaped it is
listed here, people and models alike.

## People

- **Vic (Victor Zheng):** creator and director. The game's idea, story,
  characters and world; every key design decision and art sign-off.

## AI models

- **Claude Opus 5.5** (Anthropic, `claude-opus-5-5`), via Claude Code in
  T3 Code: lead developer. Design docs and plans, all game code and tests
  (Godot/GDScript), the art tools and checkers, cleanup of art to the pixel
  grid and palette, lighting and look passes, and editing of dialogue.
  Credited as co-author on its commits.
- **GPT-6.2 Sol** (OpenAI, `gpt-6.2-sol`), via Codex in T3 Code: artist and
  first-draft writer. Character, creature and portrait art, overworld and
  battle sprites, the harbour texture and prop kit, UI frames, battle
  backdrop and title art, and the first draft of the harbour story script.
  Sol painted image-generation references first, then reduced and
  hand-cleaned them to the grid. Credited as co-author on the commits that
  contain its work.
- **Gemini 4 Neon** (Google, via Antigravity): dev tools. The event-driven
  shot director, `tools/shoot.sh` (clips, stills and contact sheets from shot
  lists), `tools/setup.sh` and `tools/dev.sh`. Credited as co-author on its
  commits.
- **Codex built-in image generation** (OpenAI; the exact model was not
  reported): the high-resolution reference paintings Sol worked from. They
  are kept under `art/reference/` and the `work/` folders.

## Fonts

- **Jersey 10**, copyright 2023 The Soft Type Project Authors
  (github.com/scfried/soft-type-jersey), SIL Open Font License 1.1
  (`game/ui/fonts/OFL-Jersey10.txt`).
- **Pixelify Sans**, copyright 2021 The Pixelify Sans Project Authors
  (github.com/eifetx/Pixelify-Sans), SIL Open Font License 1.1
  (`game/ui/fonts/OFL-PixelifySans.txt`).

## Tools

- **Godot Engine 4.7.2** (MIT License), the game engine.
- **Pillow** and **imageio-ffmpeg** (Python) for the art tools and clip capture.
- **T3 Code**, where the project was built and the models were run.
- The throwaway demo in `spike/godot-demo/` uses town tiles by Luis Zuno
  (@ansimuz, ansimuz.com), CC0; see `spike/godot-demo/assets/TOWN_TILES_LICENSE.txt`.

## How credit is recorded

Every commit names the models that did its work with `Co-Authored-By` lines.
Commits made before the GitHub repository was set up on 2026-12-11 were updated so Sol is
credited on all commits that contain its art or writing.
