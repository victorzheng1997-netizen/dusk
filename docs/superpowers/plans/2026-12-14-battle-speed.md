# Battle Speed Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fights play 1.5 times as fast on the Fast setting and 3 times as fast while Run is held. Choosing stays at normal speed.

**Architecture:** `BattleScene` sets `Engine.time_scale` each frame from two new options and the HUD state. Two new rows go in the Gameplay group of Options.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tools/test.sh`).

**Spec:** `docs/superpowers/specs/2026-12-14-dusk-battle-speed-design.md`

## Global Constraints

- No em or en dashes in player text, docs or commits.
- Speeds: Normal 1.0, Fast 1.5, hold Run 3.0.
- The new options are saved under `[battle]` in `user://options.cfg`.

## Review Focus

- A fight that ends while Run is held must leave `Engine.time_scale` at 1.0 in the world.
- A battle scene freed mid-fight (quitting to the title) must reset the scale.
- With Hold to speed up turned off, holding Run must change nothing.
- An old options file without the new keys loads with the defaults ("normal", true).
- Adding Gameplay rows must not push the Audio and Display groups out of place (`STARTS`).

---

### Task 1: Options

**Files:**
- Modify: `game/core/options.gd`, `game/ui/pause_menu.gd`
- Test: `game/tests/unit/test_graphics_options.gd`, `game/tests/unit/test_save_slots.gd` (STARTS is now `[0, 8, 12]`)

**Interfaces:**
- Produces: `Options.battle_speed: String` ("normal" | "fast"), `Options.hold_speed: bool`, `Options.BATTLE_SPEEDS := {"normal": 1.0, "fast": 1.5}`, `Options.HOLD_SPEED := 3.0`, `func battle_scale(holding: bool) -> float`

- [ ] Test: `battle_scale(false)` is 1.0 on normal and 1.5 on fast. `battle_scale(true)` is 3.0 when `hold_speed` is on and the chosen speed when it's off. Both values survive save and load, and a bad value loads as the default.
- [ ] Add both to `IN_BATTLE` saving and loading, to `choices()`, and to the Gameplay rows "Battle speed" and "Hold to speed up". Help text: "How quickly fights play out. Choosing is never rushed." and "Hold Run during a fight to play it three times as fast."
- [ ] Run `tools/test.sh --only=options` and `--only=save_slots`. All should pass.

### Task 2: Scene speed

**Files:**
- Modify: `game/battle/battle_scene.gd`
- Test: `game/tests/unit/test_battle_speed.gd` (new)

**Interfaces:**
- Consumes: `Options.battle_scale(holding)`
- Produces: `BattleScene.pace() -> float`, the scale that should hold right now. `_process` applies it.

- [ ] Test: `pace()` is 1.0 while the HUD is choosing or replacing, or while a lesson is up. It's 1.5 on Fast while a round plays. The scale goes back to 1.0 once the fight is over and when the scene is freed.
- [ ] Add `_reading` around `_hint` and `_teach`, plus `_process`, a reset in `start()` after the loop, and a reset in `_exit_tree()`.
- [ ] Run the full suite with `tools/dev.sh`, then shoot a sparring clip on Fast with Run held, to check feel.
