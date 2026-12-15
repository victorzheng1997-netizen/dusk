# Chapter 1 Playthrough Bot Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two bot players (hasty and thorough) play from New Game to `chapter1_complete`, run by `tools/playthrough.sh`.

**Architecture:** The slice bot's helpers move into `game/tests/play_bot.gd`, and the slice test uses them. A new test folder, `game/tests/playthrough/`, only runs when the runner gets `--playthrough`. Sections after the harbour slice replay the tails of the existing shot lists through ShotDirector. Steps that skip play (`teleport`, `set_flags`, `clear_flags`, `add_clues`, `dialogue`) are refused.

**Tech Stack:** Godot 4.7.2 GDScript tests, `tools/lib/run_tests.py`, sh.

**Spec:** `docs/superpowers/specs/2026-12-14-dusk-chapter-one-playthrough-design.md`

## Global Constraints

- The bot never teleports, sets flags or adds clues by hand.
- `tools/dev.sh` and `tools/test.sh` don't run the playthrough.
- No em or en dashes in docs or output.

## Review Focus

- A step that times out or gets stuck must fail the player and name the section.
- Continue after every autosave must restore the map, position, flags, clues and party (thorough player only).
- A section's route can depend on facing or reach. If a walk_to stops short, the talk must fail, not silently skip.
- Running the two players in parallel copies must not share a save file.
- The script's exit code must be non-zero when either player fails.

---

### Task 1: Shared bot

**Files:** Create `game/tests/play_bot.gd`. Modify `game/tests/integration/test_slice_playthrough.gd` to use it.

**Interfaces:**
- Produces `class PlayBot` (RefCounted) with:
  - `h: Harbour` and `asked: Array[String]`
  - `launch(item)` and `relaunch()`
  - `cross(facing, destination)`, `walk(path)`, `visit(target, label)`
  - `steps(list)`, `fight(then)`, `connect_clues(a, b)`
  - `start(quiet)` and `finish()`
  - `section(name, file, from_step, quiet) -> void` plays a shot list's steps from the first step matching `from_step`, refusing skip steps.
  - `report: Array` of `[name, ms]`
- [ ] Move the helpers. The slice tests should still pass: `tools/test.sh --only=slice_playthrough`.

### Task 2: Runner switch and script

**Files:** Modify `game/tests/run_tests.gd` and `tools/lib/run_tests.py`. Create `tools/playthrough.sh`.
- [ ] `--playthrough` adds `res://tests/playthrough` to the folders searched.
- [ ] `tools/playthrough.sh` runs both players at once (`--jobs=2`, each with its own save), prints `SECTION` lines as a table, and exits 1 on any failure.

### Task 3: Hasty player

**Files:** Create `game/tests/playthrough/test_playthrough.gd`, `test_hasty_player_finishes_chapter_one`.
- [ ] Route:
  1. The prologue and funeral (`start(true)`).
  2. The lad, Gull and the quay steps.
  3. The pier end, then connect the clues.
  4. Kit's key, then Ada's door.
  5. The homecoming search and the desk note.
  6. The marsh, then Ferris (a fight).
  7. The tide gauge, then the cannery: Pike, then Drownbell (a fight).
  8. The ledger, then the reveal.
- [ ] The test asserts `chapter1_complete`, the deductions `d_sabotage` and `d_payoff`, and that Rook is free to walk.

### Task 4: Thorough player

- [ ] Route:
  1. Everything the slice thorough player does, including losing the lad fight once.
  2. Trying Ada's door before getting the key.
  3. The bedroom photo, then the keeper and the note pairing.
  4. Kit's reply, then the inn (Bryony, Lettie, the alibi and a rest).
  5. Befriending Tinclaw and Brim.
  6. Ferris by deduction where the game allows it.
  7. Pike, then the teapot.
  8. Drownbell calmed without a fight where the game allows it.
  9. The ledger, then the reveal.
- [ ] It relaunches at every map arrival.
- [ ] The test asserts a party of 4, both deductions, and the inn and peace flags.

### Task 5: Film and docs

- [ ] `--film` runs the hasty player in a window with Godot's movie writer and turns the frames into a 720p clip in `build/playthrough/`, using the shoot tool's encoder.
- [ ] Add a line to HANDOFF and a line to `tools/shots/README` if one is needed.
