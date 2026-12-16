# Save hardening Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** An earlier save copy with recovery, plain save failure notices, and tidied parties on load.

**Architecture:** All in `SaveSystem` (write, read, tidy) plus `Game` (failure and recovery notices) and the map's toast.

**Tech Stack:** Godot 4.7.2 GDScript, `tools/test.sh`.

**Spec:** `docs/superpowers/specs/2026-12-15-dusk-save-hardening-design.md`

## Global Constraints

- Messages exactly: "Your last save was damaged, so this is the one before it." and "Couldn't save. Your disk may be full."
- No em or en dashes. Tests use their own `user://test_*` paths and delete `.prev` files too.

## Review Focus

- A test that removes a save but leaves its `.prev` would make "missing save" tests load the earlier copy. Every test cleanup must remove both.
- New Game into a slot holding another game: the first save moves the old game to `.prev`. Acceptable: it is the previous save in that slot.
- A broken current file is never moved over a good `.prev` (test in Task 1).

---

### Task 1: Earlier copy and recovery (`game/core/save_system.gd`, `game/core/save_slots.gd`, `game/autoload/game.gd`; test `game/tests/unit/test_save_system.gd`)

- [ ] Tests: `test_saving_keeps_the_previous_good_save`, `test_a_damaged_save_falls_back_to_the_one_before`, `test_a_damaged_save_never_replaces_the_earlier_copy`, `test_continue_from_the_earlier_copy_says_so_once` (Game.recovered_notice set after continue_game, cleared by `Game.take_notice()`).
- [ ] Run, watch fail. Implement `SaveSystem.PREV := ".prev"`, `static func recovered(path) -> bool`, fallback in `load_state`, rotation in `save`. Run, pass.

### Task 2: Save failure notice (`game/autoload/game.gd`, `game/ui/pause_menu.gd`, `game/world/harbour.gd`; test `test_save_system.gd`)

- [ ] Tests: `test_a_failed_autosave_says_so_once` (unwritable path: `Game.notice` set once across two failures, cleared after a success), `test_pause_save_failure_reads_plainly`.
- [ ] Implement `Game.notice: String`, `Game.take_notice() -> String`, harbour shows it as a toast when the map opens and when `Game.notice_posted` fires.

### Task 3: Tidy on load (`game/core/save_system.gd`; test `game/tests/unit/test_save_v2.gd`)

- [ ] Tests: `test_wick_always_travels`, `test_a_friend_appears_once`, `test_the_party_never_exceeds_four`.
- [ ] Implement `static func _tidy(s: GameStateData) -> void`.

### Task 4: Wrap up

- [ ] `tools/dev.sh`, `tools/playthrough.sh`, handoff note, report to Vic. Commit only when asked.
