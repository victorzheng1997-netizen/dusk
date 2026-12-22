# Character pages implementation plan

**Goal:** Full, growing pages for Ada, Bryony, Pike, Kit and Wick in the notebook.

**Spec:** `docs/superpowers/specs/2026-12-21-dusk-character-pages-design.md`

**Constraints:** no em or en dashes in text, prompts through `Controls.prompt`, 640 x 360 canvas, no new art, old saves must load.

**Review focus:** a save with no `notes_read`; a save naming notes that no longer exist; every flag set at once (longest pages); two clues marked while a page is open; a note's flag misspelled in the data.

- [x] **1. Notes.** `game/data/profiles.json`, `game/case/profiles.gd` (`has`, `known(rules, s)`, `page(id, s)`, `unread(id, s)`, `mark_read(notes, s)`), `GameStateData.notes_read`. Tests in `game/tests/unit/test_profiles.gd`: notes appear with their flag, a struck note stays and its correction follows, read marks survive a save, an old save loads, every flag named in the data is set somewhere in the game.
- [x] **2. The page.** `game/case/profile_view.gd` (`open(id)`, `turn(step)`, `spread`, `spreads()`): flows sections through the columns, never leaves a heading alone at the foot. Test: with everything known, every note is on a spread and inside its column.
- [x] **3. The notebook.** `case_file_ui.gd` opens it from People, NEW tags, tab dot, prompts. `case_pages.gd` gets Ada. Tests: keyboard path in and out, marked clues survive, Ada appears only after the arrival.
- [x] **4. Look and land.** `tools/shots/people_pages.json`, stills at three points in the story, full tests, playthrough, history and handoff.
