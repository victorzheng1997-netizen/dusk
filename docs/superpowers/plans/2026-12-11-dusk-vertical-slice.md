# Dusk Vertical Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A playable, shareable Godot slice of Dusk on the Greyhallow harbour. It covers exploring, dialogue with painted portraits, the case file with one deduction, the tutorial fight against Coyle's lad, and befriending Gull, all built to the agreed art bar.

**Architecture:**
- **Game logic** (dialogue, case file, battle maths, saving, grid movement) lives in plain `RefCounted` classes with `class_name`. They're tested headless by a small custom test runner, with no plugins.
- A **`Game` autoload** owns the session state.
- **Scenes** (overworld, dialogue box, case file, battle, menus) are thin views over that logic.
- **Content** is data: JSON for species, moves, clues and battles, and a plain-text `.dlg` script format for story.
- **Art** runs as a parallel track: Sol drafts, Claude cleans up, and Vic signs off key designs. Code tasks use placeholders until the art lands.

**Tech Stack:** Godot 4.7.x (GDScript), Python 3 (Pillow, NumPy; scratch venv) for the art tools, Sol (Codex) image generation for art drafts.

**Spec:** `docs/superpowers/specs/2026-12-10-dusk-chapter-1-design.md`. Approved by Vic on 2026-12-11. The slice scope is §9a.

## Global Constraints

- The engine is Godot 4.7.x and the code is GDScript. Fully custom: no Pokémon or Emerald code or assets.
- **Original content only.** The CC0 tiles in `spike/godot-demo` must not ship. Placeholders are fine in early builds, but every one is replaced before anything is shared.
- **No em or en dashes** (U+2014 and U+2013) in any game text, drafts or briefs.
- Dialogue: Sol drafts, Claude edits. It needs warmth and personality, with distinct voices. Rook is gender-neutral in all text.
- **Pixel sizes:**
  - Game resolution 320×180, whole-number scaling (×4 = 1280×720, ×6 = 1920×1080), nearest-neighbour filtering.
  - 16×16 tiles. Characters about 16×24. Overworld creatures within 24×24. Battle sprites 96×96.
- **Painted portraits** are about 160×160 source, shown smoothly scaled. This is the only place filtered scaling is allowed.
- **Master palette** of about 48 colours for all world pixel art.
- **Battles:**
  - Party of up to 4.
  - Six types: Tide, Ember, Stone, Gale, Wild, Gloom.
  - Statuses: Soaked, Burned, Shaken, Asleep.
  - Stats: HP, Attack, Defence, Focus, Resolve, Speed.
  - Up to 4 moves per creature.
- **No Pokémon look or terms:** no capture devices, no "trainer" or "gym", no Pokémon battle-UI layout.
- **Saving:** one save slot, plus an autosave on every map change.
- **Platform:** macOS Apple Silicon first, with free ad-hoc signing for the friend zip.
- **Vic signs off key designs only:** each named cast member, each creature design, one tileset per area, and the master palette.

## Review Focus

1. **Losing the tutorial fight.** It must never game-over or softlock. The party is healed and Rook is back on the quay facing the lad, ready to retry. Pinned in Task 11.
2. **Input during busy states.** Mashing confirm, or pressing C, Esc or the arrow keys during dialogue, battle or menus, must not start a second dialogue, move Rook, or open stacked menus. Pinned in Task 3 (runner) and Task 8 (overworld).
3. **Bad save files.** A missing, corrupt or wrong-version save must not crash. "Continue" is greyed out, and New Game still works. Pinned in Task 7.
4. **Deduction input order.** Picking clues in either order works. The same clue twice, or a deduction already made, is rejected quietly with no penalty. Pinned in Task 4.
5. **Window sizes.** Resizing or fullscreen keeps whole-number scaling (crisp pixels, letterboxing) and legible text. Pinned in Task 1.

---

## File structure

```
game/                         Godot project (res://)
  project.godot
  core/      game_data.gd  game_state_data.gd  save_system.gd
  autoload/  game.gd                         (autoload "Game")
  dialogue/  dlg_parser.gd  dlg_runner.gd  dialogue_box.tscn/.gd
  case/      case_file.gd  case_file_ui.tscn/.gd
  battle/    type_chart.gd  creature.gd  battle_engine.gd  battle_ai.gd  battle_scene.tscn/.gd
  world/     map_grid.gd  follower_trail.gd  actor.gd  npc.gd  trigger.gd
             overworld.gd  atmosphere.tscn/.gd  shaders/fog.gdshader  shaders/water.gdshader
  ui/        title_screen.tscn/.gd  pause_menu.tscn/.gd  theme.tres  fonts/
  data/      species.json  moves.json  clues.json  deductions.json  battles.json  speakers.json
  story/     harbour.dlg
  maps/      harbour.tscn
  art/       palette/  tiles/  sprites/  portraits/  backdrops/  ui/   (game-ready files only)
  tests/     run_tests.gd  t.gd  unit/test_*.gd  integration/test_*.gd
tools/sprites/  ref_to_sprite.py  snap_grid.py  palette_check.py (new)
tools/capture.sh (new)
```

**Test command** (used by every task):
`godot --headless --path game --import && godot --headless --path game --script res://tests/run_tests.gd`
It prints `PASS n / FAIL m` and exits 0 only when m = 0.

---

## Code track

### Task 1: Project skeleton, settings and test runner

**Files:**
- Create: `game/project.godot`, `game/icon.svg` (copy of `assets/icon.svg`)
- Create: `game/tests/run_tests.gd`, `game/tests/t.gd`
- Create: `game/tests/unit/test_project_settings.gd`

**Interfaces:**
- Produces:
  - `T.eq(a, b, msg := "")` and `T.ok(cond: bool, msg := "")`. Both are static and record failures with the test name.
  - The runner loads every `res://tests/unit/test_*.gd` and `res://tests/integration/test_*.gd`, creates an instance of each, and calls every method whose name starts with `test_`.
  - Input actions: `move_up` `move_down` `move_left` `move_right` (arrow keys and WASD), `confirm` (Z, Space, Enter), `cancel` (X, Backspace), `pause` (Esc), `case_file` (C), `run` (Shift).

- [ ] **Step 1: Write the failing test** `test_project_settings.gd`:
  ```gdscript
  func test_display():
      T.eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 320)
      T.eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 180)
      T.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
      T.eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")
      T.eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0)
  func test_input_actions():
      for a in ["move_up","move_down","move_left","move_right","confirm","cancel","pause","case_file","run"]:
          T.ok(InputMap.has_action(a), a)
  ```
- [ ] **Step 2:** Run the test command. Expected: it fails, because the project doesn't exist yet.
- [ ] **Step 3:** Write `project.godot`:
  - window override 1280×720
  - `stretch/aspect = "keep"`
  - 2D snap to pixel on
  - the input actions above
  - main scene `res://ui/title_screen.tscn` (a stub scene for now)

  Then write `t.gd` and `run_tests.gd`. The runner extends `SceneTree`, uses `_init`, and calls `quit(1)` when anything fails.
- [ ] **Step 4:** Run the test command. Expected: `FAIL 0`. Then add a deliberately failing `T.eq(1, 2)`, confirm the exit code is 1, and remove it.
- [ ] **Step 5: Commit** `game/` with "Add Godot project skeleton and test runner".

### Task 2: Dialogue script parser (`.dlg`)

**Files:**
- Create: `game/dialogue/dlg_parser.gd`
- Test: `game/tests/unit/test_dlg_parser.gd`

**The format** (Claude's call under spec §7.2; plain text, one command per line):

```
# comment                         ignored, as are blank lines
=== keeper_first                  starts a node named keeper_first
keeper(neutral): Some text.       spoken line. Speaker id [a-z_]+, mood optional (default "neutral")
> The fog thickens.               narration, no portrait
* Ask about the lamp -> k_lamp    choice option. Consecutive * lines form one menu
@set flag_name    @clear flag_name    @clue clue_id    @goto label
@if flag_name -> label            jump when the flag is set
@ifnot flag_name -> label         jump when it isn't
@battle battle_id    @befriend species_id level    @pose actor pose    @icon actor icon    @end
```

Running off the end of a node ends the dialogue.

**Interfaces:**
- Produces: `DlgParser.parse(text: String) -> Dictionary`, returning `{"nodes": {label: Array[Dictionary]}, "errors": Array[String]}`.
- Each command is a dictionary with `"op"` set to one of: `line`, `narr`, `choice`, `set`, `clear`, `clue`, `goto`, `if`, `ifnot`, `battle`, `befriend`, `pose`, `icon`, `end`.
- Fields by op:
  - `line`: `speaker`, `mood`, `text`
  - `narr`: `text`
  - `choice`: `options: [{text, label}]`
  - everything else: `arg`, plus `label` for `if` and `ifnot`, and `level: int` for `befriend`
- Each error is `"line N: message"`.

- [ ] **Step 1: Write failing tests:**
  - `test_line_with_mood`: `keeper(wary): Hello.` gives `{op:"line", speaker:"keeper", mood:"wary", text:"Hello."}`.
  - `test_default_mood`: no mood gives `"neutral"`.
  - `test_narration`.
  - `test_choice_group`: two consecutive `*` lines make one `choice` with 2 options.
  - `test_commands`: each `@` op parses with its args.
  - `test_unknown_command_error`: `@dance` gives an error mentioning `line 3`.
  - `test_goto_unknown_label_error`: any `goto`, `if`, `ifnot` or choice that targets a missing label is an error.
  - `test_line_outside_node_error`.
- [ ] **Step 2:** Run. Expected: FAIL, because `DlgParser` doesn't exist.
- [ ] **Step 3:** Implement `static func parse(text: String) -> Dictionary` in `dlg_parser.gd`. It validates jump targets after all nodes are read.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add .dlg dialogue parser".

### Task 3: Game state and the dialogue runner

**Files:**
- Create: `game/core/game_state_data.gd`, `game/dialogue/dlg_runner.gd`
- Test: `game/tests/unit/test_dlg_runner.gd`

**Interfaces:**
- Consumes: `DlgParser.parse` (Task 2), and `CaseFile` (Task 4). Write Task 4 first if you're working out of order, or stub `add_clue`.
- Produces `GameStateData` (`RefCounted`), with:
  - `flags: Dictionary`, `party: Array` (of `Creature`), `case_file: CaseFile`
  - `map: String = "harbour"`, `cell: Vector2i`, `facing: Vector2i = Vector2i(0, 1)`
  - `set_flag(f: String, v := true)`, `has_flag(f: String) -> bool`
  - `to_dict() -> Dictionary`, `static from_dict(d: Dictionary) -> GameStateData`
  - `const SAVE_VERSION := 1`
- Produces `DlgRunner.new(script: Dictionary, state: GameStateData)`, with:
  - `start(label: String) -> bool`. Returns false, and does nothing, if the runner is already active or the label is missing.
  - `is_active() -> bool`
  - `next() -> Dictionary`. Runs the silent ops (`set`, `clear`, `goto`, `if`, `ifnot`, and `clue` when the clue is already known) and returns the next event that needs the game or UI:
    - `{t:"line", speaker, mood, text}`
    - `{t:"narr", text}`
    - `{t:"choice", options}`
    - `{t:"clue", id}` (new clues only)
    - `{t:"battle", id}`
    - `{t:"befriend", species, level}`
    - `{t:"pose", actor, pose}`
    - `{t:"icon", actor, icon}`
    - `{t:"end"}`
  - `choose(i: int) -> void`. Valid only while a choice is pending; out of range is ignored.

- [ ] **Step 1: Write failing tests:**
  - `test_runs_lines_in_order`
  - `test_set_and_if_branching`: `@if met -> b` jumps only when the flag is set.
  - `test_choice_then_choose`
  - `test_choose_out_of_range_ignored`: the choice is still pending.
  - `test_clue_event_only_when_new`: the second `@clue keepers_lamp` emits no event.
  - `test_start_while_active_rejected`: Review Focus 2.
  - `test_end_and_fall_off_end`: both give `{t:"end"}`, and `is_active()` becomes false.
  - `test_state_roundtrip`: `from_dict(to_dict())` keeps flags, cell, facing and map.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement both classes as specified.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add game state and dialogue runner".

### Task 4: Case file logic and clue data

**Files:**
- Create: `game/case/case_file.gd`, `game/core/game_data.gd`, `game/data/clues.json`, `game/data/deductions.json`
- Test: `game/tests/unit/test_case_file.gd`

**Interfaces:**
- `GameData` is a static loader with a cached read of `res://data/*.json`:
  - `species(id) -> Dictionary`
  - `move(id) -> Dictionary`
  - `clue(id) -> Dictionary`
  - `deductions() -> Array`
  - `battle(id) -> Dictionary`
  - `speaker(id) -> Dictionary`

  Each returns `{}` when the id is unknown.
- A clue is `{id, title, text, source}`. A deduction is `{id, clues: [a, b], title, text, sets_flag}`.
- `CaseFile` (`RefCounted`):
  - `clues: Array[String]`, `deductions: Array[String]`
  - `add_clue(id) -> bool`: false if the clue is unknown or already held.
  - `has_clue(id) -> bool`
  - `try_deduce(a: String, b: String) -> String`: the deduction id, or `""`. It's order-independent. It returns `""` if a == b, if either clue isn't held, or if the deduction is already made. A wrong pair has no penalty and isn't recorded.
  - `to_dict()` and `static from_dict()`.

**The slice clue set** (ids and titles are fixed here; Task 14 can polish the body text). Pier and lock clues use the slice's harbour-only geography:

| id | title | source |
| --- | --- | --- |
| `keepers_lamp` | A lamp at midnight | Old Tobias |
| `new_boards` | New boards at the pier's end | The pier |
| `changed_lock` | Ada's lock was changed | Ada's door |
| `working_late` | "Working late" | Coyle's lad |
| `sawn_planks` | Sawn plank ends | Gull |

The deduction is `d_sabotage`: `new_boards` + `sawn_planks` gives "The pier was sabotaged" and sets the flag `ded_sabotage`.

**Slice adaptation:** the sawn planks are hidden under the quay steps, not in the marsh, because the marsh isn't in the slice.

- [ ] **Step 1: Write failing tests:**
  - `test_add_clue_once`
  - `test_unknown_clue_rejected`
  - `test_deduce_either_order`: Review Focus 4.
  - `test_deduce_same_clue_twice_rejected`
  - `test_deduce_missing_clue_rejected`
  - `test_deduce_already_made_rejected`
  - `test_wrong_pair_returns_empty_no_record`
  - `test_roundtrip`
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement, and write the two JSON files.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add case file logic and slice clues".

### Task 5: Types, creatures and species data

**Files:**
- Create: `game/battle/type_chart.gd`, `game/battle/creature.gd`, `game/data/species.json`, `game/data/moves.json`
- Test: `game/tests/unit/test_creature.gd`

**The type chart** (Claude's call; attacking type, then multiplier):

| Attacker | ×2 against | ×0.5 against |
| --- | --- | --- |
| Tide | Ember, Stone | Tide, Wild |
| Ember | Wild, Gloom | Tide, Stone, Ember |
| Stone | Ember, Gale | Wild |
| Gale | Wild, Gloom | Stone |
| Wild | Tide, Stone | Ember, Gale |
| Gloom | Gloom, Gale | Ember |

Everything else is ×1.

**Stats:**
- HP = `floor(2*base*L/100) + L + 10`
- every other stat = `floor(2*base*L/100) + 5`
- Stages go from -6 to +6. The multiplier is `(2+s)/2` for s ≥ 0 and `2/(2-s)` for s < 0.
- Experience: the total experience for level L is `L*L*L`.

**Slice species** (base stats in the order hp / atk / def / foc / res / spd, then experience yield):

| id | name | type | base stats | xp yield | learnset |
| --- | --- | --- | --- | --- | --- |
| `wick` | Wick | Ember + Gloom | 55/60/50/65/55/70 | 64 | 1 ember_flick, 1 lunge, 8 low_growl, 11 hold_fast |
| `tinclaw` | Tinclaw | Stone | 60/70/75/30/45/40 | 60 | 1 pinch, 1 brine_spray, 7 shell_up |
| `gull` | Greywing | Gale | 50/55/40/55/50/80 | 58 | 1 peck, 1 gust, 9 mourning_cry |

**Moves** (type, category, power, accuracy, effect):

| id | type | category | power | accuracy | effect |
| --- | --- | --- | --- | --- | --- |
| `ember_flick` | Ember | focus | 40 | 100 | 10% Burned |
| `lunge` | Wild | physical | 50 | 95 | |
| `low_growl` | Gloom | status | | 85 | target Shaken |
| `hold_fast` | Wild | status | | | self def +1 |
| `pinch` | Stone | physical | 45 | 100 | |
| `brine_spray` | Tide | focus | 40 | 100 | 30% Soaked |
| `shell_up` | Stone | status | | | self def +1 |
| `peck` | Wild | physical | 35 | 100 | |
| `gust` | Gale | focus | 40 | 100 | |
| `mourning_cry` | Gloom | status | | 75 | target Asleep |

**Interfaces:**
- `TypeChart.multiplier(atk: String, def: String) -> float`
- `TypeChart.multiplier_vs(atk: String, def_types: Array) -> float`: the product across the defender's types.
- In `species.json`, each species has `types` as an array of 1 or 2 type names.
- `Creature` (`RefCounted`):
  - `species_id`, `level`, `xp`, `hp`, `moves: Array[String]`, `status := ""`, `status_turns := 0`, `stages := {atk:0, def:0, foc:0, res:0, spd:0}`
  - `static create(species_id: String, level: int) -> Creature`: hp is max, xp is `level³`, and moves are the last 4 learned at or below the level.
  - `max_hp() -> int`, `stat(key) -> int` (with stages applied), `types() -> Array`, `fainted() -> bool`
  - `gain_xp(n) -> Array[int]`: returns the new levels reached, recomputes max HP, keeps damage taken, and adds moves learned at the new levels (the oldest move drops when over 4).
  - `heal_full()`: restores HP, clears status and resets stages.
  - `to_dict()` and `from_dict()`.

- [ ] **Step 1: Write failing tests:**
  - `test_type_chart`: `multiplier("Tide","Ember") == 2.0`, `("Ember","Stone") == 0.5`, `("Gale","Tide") == 1.0`.
  - `test_dual_type`: against `["Ember","Gloom"]` (Wick): Stone, Tide and Gale give 2.0, Wild gives 0.5, Ember and Gloom give 1.0. `Creature.create("wick", 12).types() == ["Ember","Gloom"]`.
  - `test_stat_formula`: `Creature.create("wick", 12)`: `max_hp() == 35`, `stat("spd") == 21`.
  - `test_learnset_at_level`: Wick at level 12 knows all 4 moves; Tinclaw at level 6 knows 2.
  - `test_stage_multiplier`: def +1 gives ×1.5; −2 gives ×0.5.
  - `test_gain_xp_levels_up`: Wick at level 12 given 600 xp reaches 13, and HP grows by the max-HP delta.
  - `test_roundtrip`
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement, and write the JSON files.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add type chart, creatures and slice species".

### Task 6: Battle engine and AI

**Files:**
- Create: `game/battle/battle_engine.gd`, `game/battle/battle_ai.gd`
- Test: `game/tests/unit/test_battle_engine.gd`

**The rules** (Claude's call):
- **Order:** higher Speed acts first. Ties are broken by the RNG.
- **Accuracy:** roll against the move's accuracy.
- **Damage** = `floor(floor(floor(2*L/5+2) * power * A / D) / 50) + 2`, then:
  - × 1.25 STAB (same-type bonus) when the move's type is any of the user's types
  - × `multiplier_vs` the defender's types
  - × a random factor from 0.85 to 1.0
  - physical attacks: A = atk and D = def; focus attacks: A = foc and D = res
  - × 0.5 for a physical attack by a Burned creature
  - × 0.5 for an Ember move used by a Soaked creature
  - the minimum is 1
- **Statuses:** only one at a time.
  - **Shaken:** 2 to 4 turns, with a 25% chance to lose each turn.
  - **Asleep:** 1 to 3 turns; it can't act.
  - **Burned:** until the battle ends, it loses `max(1, max_hp/16)` HP at the end of each turn.
  - **Soaked:** 3 turns.
  - A creature that already has a status is immune to a new one.
- **Experience:** on a win, Wick gets `floor(yield * enemy_level / 7)`.
- Story fights can't be run from. There's no "run" action in the slice.

**Interfaces:**
- `BattleEngine.new(player: Creature, enemy: Creature, rng_seed: int)`
  - `take_turn(action: Dictionary) -> Array`, where action is `{kind:"move", index:int}`.
  - The enemy's move comes from `BattleAI.choose(enemy, player, rng) -> int`.
  - It returns a list of events:
    - `{t:"move", side, move}`
    - `{t:"miss", side}`
    - `{t:"damage", side, amount, mult}`, where `side` is the creature that was hit
    - `{t:"status", side, status}`
    - `{t:"skip", side, reason}`
    - `{t:"stat", side, key, stages}`
    - `{t:"faint", side}`
    - `{t:"xp", amount}`
    - `{t:"level", level}`
  - `result: String`, which is `""`, `"won"` or `"lost"`.
- **AI:** pick the damaging move with the highest expected damage (power × `multiplier_vs` × STAB × accuracy). Use a status move instead when the target has no status and the RNG rolls below 0.3.

- [ ] **Step 1: Write failing tests** (all with a fixed seed):
  - `test_faster_moves_first`
  - `test_type_multiplier_reported`: Lunge against Tinclaw gives `mult == 2.0`.
  - `test_damage_bounds`: Wick 12's Lunge on Tinclaw 9 always deals between 13 and 16 across 200 seeds. This is the base damage 8, × 2 for type, then × 0.85 to 1.0, rounded down.
  - `test_shaken_can_skip`
  - `test_asleep_skips`
  - `test_burn_ticks`
  - `test_status_immunity_when_statused`
  - `test_win_grants_xp`
  - `test_no_actions_after_result`
  - `test_tutorial_balance`: Wick 12 using the AI against Tinclaw 9 wins at least 190 of 200 seeded battles, and Wick using only Lunge wins at least 180 of 200. Ember Flick alone is meant to struggle, because the tutorial teaches that the shell shrugs off fire.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. Keep it pure, with no nodes. All randomness goes through the engine's `RandomNumberGenerator`.
- [ ] **Step 4:** Run. Expected: PASS. If `test_tutorial_balance` fails, adjust Tinclaw's level or base stats in the JSON, not the formula, and note the change in the commit.
- [ ] **Step 5: Commit** "Add battle engine and AI".

### Task 7: The Game autoload and saving

**Files:**
- Create: `game/autoload/game.gd` (registered as the `Game` autoload), `game/core/save_system.gd`, `game/data/battles.json`, `game/data/speakers.json`
- Test: `game/tests/unit/test_save_system.gd`

**Interfaces:**
- `SaveSystem.save(state: GameStateData, path := "user://save.json") -> Error`
- `SaveSystem.load_state(path := "user://save.json") -> GameStateData`: returns `null` if the file is missing, the JSON is corrupt, or `version != SAVE_VERSION`.
- `Game` (Node):
  - `state: GameStateData`
  - `story: Dictionary`: the parsed `res://story/*.dlg` files, merged by label. A parse error is pushed to the log and fails the text test in Task 14.
  - `busy: bool`, plus the signal `busy_changed(b)`
  - the signals `clue_added(id)` and `deduction_made(id)`
  - `new_game()`: Wick at level 12 in the party, `cell = Vector2i(-1, -1)` (meaning "use the map's `PlayerStart` marker", set in Task 8), facing up.
  - `has_save() -> bool`, `continue_game() -> bool`, `save_now() -> Error`, `autosave()`
  - `make_deduction(a, b) -> String`: on success it adds the deduction, sets `sets_flag` and emits `deduction_made`.
  - `handle_battle_end(battle_id: String, result: String) -> String`: returns the next dialogue label (see Task 11).
- `battles.json`:
  ```json
  {"lad_quay": {"enemy": {"species": "tinclaw", "level": 9}, "tutorial": true,
                "on_win": "lad_after_win", "on_lose": "lad_after_lose"}}
  ```
- `speakers.json`: `{id: {name, portrait_dir}}` for rook, wick, gull, keeper and lad.

- [ ] **Step 1: Write failing tests:**
  - `test_save_load_roundtrip`: flags, clues, deductions, the party (HP, xp, moves, status), map, cell and facing all survive. Use `user://test_save.json` and delete it afterwards.
  - `test_missing_file_returns_null`
  - `test_corrupt_file_returns_null`: write `"{not json"`.
  - `test_wrong_version_returns_null`
  - `test_new_game_defaults`

  These cover Review Focus 3.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement, and register the autoload in `project.godot`.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add Game autoload and save system".

### Task 8: Overworld (grid, actors, follower, triggers)

**Files:**
- Create: `game/world/map_grid.gd`, `follower_trail.gd`, `actor.gd`, `npc.gd`, `trigger.gd`, `overworld.gd`, `game/maps/harbour.tscn` (placeholder art for now)
- Test: `game/tests/unit/test_map_grid.gd`, `game/tests/unit/test_follower_trail.gd`

**Interfaces:**
- `MapGrid` (`RefCounted`):
  - `static from_rows(rows: PackedStringArray) -> MapGrid`, where `#` is solid and `.` is floor.
  - `static from_tilemap(layer: TileMapLayer) -> MapGrid`, using the tile custom data `"solid": bool`.
  - `size: Vector2i`
  - `is_solid(c: Vector2i) -> bool`: true when out of bounds.
  - `can_enter(c: Vector2i, occupied: Dictionary) -> bool`: `occupied` maps a cell to true for NPCs that block.
  - `reachable_from(start: Vector2i, occupied: Dictionary) -> Dictionary`: a flood fill from the start cell.
- `FollowerTrail` (`RefCounted`):
  - `_init(leader: Vector2i, follower: Vector2i)`
  - `leader_moved(from: Vector2i, to: Vector2i) -> Vector2i`: the follower's new cell, which is the cell the leader just left. If the leader steps into the follower's cell, they swap.
- `Trigger` (a `Marker2D` placed on a cell), with exports:
  - `trigger_id: String`, `dlg_label: String`
  - `kind: String`, either `"examine"` (face it and press confirm) or `"step"` (walk onto it)
  - `requires_flag := ""`, `hidden_if_flag := ""`
  - `required_for_slice := false`
- `Npc` extends `Actor`, with exports `dlg_label`, `blocks := true` and `hidden_if_flag := ""`.
- **Actor movement:** 4 tiles per second walking, 8 tiles per second while holding `run`. The animation comes from 3-frame strips per direction; left is right mirrored.
- **Overworld:**
  - Reads input only while `Game.busy == false`.
  - On `confirm`, checks the cell in front of Rook in this order: the follower (Wick's idle line, labelled `wick_idle`), then an NPC, then an examine trigger.
  - Step triggers fire when Rook enters their cell.
  - The camera stays inside the map limits.
- **Debug start flags** (debug builds only): `-- --dev-cell=x,y --dev-flags=a,b --dev-label=label`, for screenshots and the bot.

- [ ] **Step 1: Write failing tests:**
  - `test_solid_and_bounds`
  - `test_can_enter_respects_occupied`
  - `test_reachable_flood_fill`
  - `test_follower_takes_vacated_cell`
  - `test_follower_swap_when_walked_into`
  - `test_overworld_ignores_input_when_busy`: with `Game.busy = true`, the overworld's seam `try_step(dir: Vector2i) -> bool` returns false and the cell is unchanged (Review Focus 2).
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement the logic classes, then the nodes and `harbour.tscn`. The map has a `PlayerStart` Marker2D. Use placeholder tiles: flat colour tiles made in Godot are fine. The layout follows art/target/style_a_16bit.png:
  - the inn at the top left
  - Ada's cottage at the top right
  - the quay running across the middle
  - the pier going down into the sea
  - the quay steps at the east end
  - the lad standing at the gap leading east

  Place triggers for `keeper`, `pier_end`, `ada_door`, `inn_door`, `lad`, `gull` and `quay_steps`.
- [ ] **Step 4:** Run. Expected: PASS. Then run the game and walk around. Arrows move Rook and Wick follows. While a dialogue is open (stub it with `Game.busy = true`), arrows and confirm do nothing (Review Focus 2).
- [ ] **Step 5: Commit** "Add overworld grid, actors, follower and triggers".

### Task 9: Dialogue box UI

**Files:**
- Create: `game/dialogue/dialogue_box.tscn` and `.gd`, `game/ui/theme.tres`, `game/ui/fonts/` (Pixelify Sans, SIL OFL, from Google Fonts, with the licence file)

**Interfaces:**
- Consumes: `DlgRunner` events (Task 3), `GameData.speaker` (Task 4).
- Produces: `DialogueBox.run(label: String) -> void`, an awaitable coroutine that finishes when the runner ends.
  - It sets `Game.busy` for the whole run.
  - It forwards `battle`, `befriend`, `pose` and `icon` events through the signals `request_battle(id)`, `request_befriend(species, level)`, `request_pose(actor, pose)` and `request_icon(actor, icon)`, and waits on `resume()` for battles.
- **Look:**
  - The box spans the bottom third, using Dusk's own frame (Task A5 art; a placeholder for now).
  - The painted portrait is about 56×56 on screen with smooth filtering, on the left. Its file is `portrait_dir/<speaker>_<mood>.png`, falling back to `_neutral`.
  - The name sits above the text. Text types out at the text speed from Options.
  - `confirm` first completes the line, then advances.
  - Choices are a vertical list moved with the arrow keys.
  - A new clue shows a toast, "Case file updated", for 2.5 s.

- [ ] **Step 1:** Write `tests/unit/test_dialogue_box.gd::test_busy_during_run`. It instantiates the box with a 2-line script, calls `begin(label)`, and asserts `Game.busy`. It then calls `advance()` 4 times (complete, next, complete, end) and asserts `Game.busy` is false. `advance()` is the testable seam that `confirm` calls.
  Also write `test_advance_never_skips_choice`: while a choice is pending, `advance()` doesn't pick an option.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. Use Wick's approved portraits in `art/portraits/wick/`, copied to `game/art/portraits/wick/` and downscaled to 160×160 with Lanczos filtering.
- [ ] **Step 4:** Run. Expected: PASS. Run the game and check a Wick line shows its portrait, and that mashing confirm never skips a choice.
- [ ] **Step 5: Commit** "Add dialogue box with portraits and choices".

### Task 10: Case file UI

**Files:**
- Create: `game/case/case_file_ui.tscn` and `.gd`

**Interfaces:**
- Consumes: `Game.state.case_file`, `Game.make_deduction`.
- **Behaviour:**
  - Opened with `case_file` (C) when `Game.busy == false`. It sets busy while open, and `cancel` or `case_file` closes it.
  - **Clues tab:** a list on the left, the selected clue's text and source on the right.
  - **Deduce:** mark one clue, then a second, then confirm.
    - On success, show the deduction card and emit the dialogue label `deduce_<id>` if that label exists in `Game.story`.
    - On failure, show "That doesn't connect." with no penalty.
  - Paper-style panel as in the spike, using Dusk's own UI art from Task A5.
  - People and Places tabs aren't in the slice.

- [ ] **Step 1:** Write `test_case_file_ui.gd::test_wrong_pair_message_no_record` and `test_right_pair_calls_make_deduction`. Drive the UI's `submit_pair(a, b)` directly.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement. `submit_pair(a: String, b: String) -> String` is the testable seam.
- [ ] **Step 4:** Run. Expected: PASS. Open it in game with the arrow keys. It can't be opened during dialogue (Review Focus 2).
- [ ] **Step 5: Commit** "Add case file screen with deductions".

### Task 11: Battle scene and the story-fight flow

**Files:**
- Create: `game/battle/battle_scene.tscn` and `.gd`
- Modify: `game/autoload/game.gd` (`handle_battle_end`)
- Test: `game/tests/unit/test_battle_flow.gd`

**Interfaces:**
- Consumes: `BattleEngine` (Task 6), `GameData.battle` (Task 7), and `DialogueBox.request_battle` (Task 9).
- `BattleScene.start(battle_id: String) -> String`: an awaitable that returns `"won"` or `"lost"`.
  - It's a `CanvasLayer` overlay over the overworld, so the overworld state stays intact.
- **Layout (Dusk's own, not Pokémon's):**
  - the painted backdrop fills the screen
  - the enemy's 96×96 front sprite at upper right, Wick's 96×96 back sprite at lower left
  - each side gets a slim name plate with a thin ember-coloured HP line and the level
  - a bottom panel with 4 move buttons showing type icons
  - event text plays in the dialogue box style
  - sprite moods swap: neutral, determined (on turn start), hurt (at 30% HP or below)
- **Tutorial (`tutorial: true`):** a fixed sequence of hint lines, spoken by Rook in narration, before turns 1 and 2: "Its shell shrugs off fire. Go for it with Lunge." and "Brine soaks embers. Keep your distance from that spray."
- `Game.handle_battle_end(id, result)`:
  - On `"won"`: award experience (already applied by the engine), set `<id>_won`, autosave, and return `on_win`.
  - On `"lost"`: `heal_full()` the whole party, put Rook on the cell in front of the lad facing him, don't set any flags, and return `on_lose`. Never a game over (Review Focus 1).

- [ ] **Step 1: Write failing tests:**
  - `test_lost_heals_and_returns_on_lose`: the party's HP is at max, the status is clear, `lad_quay_won` isn't set, and the return value is `"lad_after_lose"`.
  - `test_won_sets_flag_and_returns_on_win`
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement the scene and the flow. Placeholder sprites are fine until Tasks A3 and A4 land.
- [ ] **Step 4:** Run. Expected: PASS. Then play the fight twice in game: win once, and lose once on purpose by using only Low Growl. After the loss you can talk to the lad again and fight.
- [ ] **Step 5: Commit** "Add battle scene and story-fight flow".

### Task 12: Title, pause menu, options and autosave

**Files:**
- Create: `game/ui/title_screen.tscn` and `.gd`, `game/ui/pause_menu.tscn` and `.gd`

**Behaviour:**
- **Title:** the painted title art (Task A5; placeholder until then). Options: New Game, Continue (greyed out when `Game.has_save()` is false), Quit.
- **Pause** (Esc, when not busy): Party, Case File, Save, Options, Back.
  - **Party:** a list with each creature's name, level and HP.
  - **Options:** text speed (slow, normal, fast), master volume, window scale (×4, ×6, fullscreen), saved to `user://options.cfg`.
- **Autosave:** `Game.autosave()` runs on every map change and after every won story fight.

- [ ] **Step 1:** Write `test_menus.gd::test_continue_disabled_without_save` (delete `user://save.json` first) and `test_options_persist`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run. Expected: PASS. Then try each window scale and fullscreen in game. The pixels stay crisp, the picture is letterboxed, and the text is readable (Review Focus 5).
- [ ] **Step 5: Commit** "Add title, pause menu, options and autosave".

### Task 13: Atmosphere (lights, fog, water, dusk grade)

**Files:**
- Create: `game/world/atmosphere.tscn` and `.gd`, `game/world/shaders/fog.gdshader`, `game/world/shaders/water.gdshader`, `game/world/lamp_light.tscn`
- Modify: `game/maps/harbour.tscn`, to add the atmosphere and lights

**Values** (start from the spike's `spike/godot-demo`, then tune by eye against art/target/style_b_hd_pixel.png):
- Dusk grade: CanvasModulate `Color(0.40, 0.45, 0.60)`.
- Fog: quantised to the 320×180 grid, following the camera, density 0.55.
- `LampLight`: a PointLight2D with exports `color`, `energy` and `flicker := 0.0`. Uses: the inn windows (warm, no flicker), the keeper's lantern (flicker 0.15), and Wick's flame (flicker 0.25, on the follower node, mirrored with its facing).
- Water: shimmer plus lamplight reflection streaks under the inn windows. These can be painted into the water tiles, or added as additive sprites.

- [ ] **Step 1:** Write `tests/unit/test_scenes_load.gd::test_harbour_loads` (instantiate `harbour.tscn`, assert it has an `Atmosphere` child and at least 4 `LampLight` nodes) and `test_atmosphere_loads`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run. Expected: PASS. Capture frames: `tools/capture.sh harbour 60 out/` (this task adds that script; it uses `--write-movie` and the debug start flags). Compare them with style_b side by side.
- [ ] **Step 5: Commit** "Add harbour atmosphere: lights, fog, water, grade".

### Task 14: Slice story content

**Files:**
- Create: `game/story/harbour.dlg`
- Modify: `game/data/clues.json` (final body text)
- Test: `game/tests/unit/test_text_rules.gd`

**Required labels and beats** (Sol drafts the prose; Claude edits it for voice):

| Label | Beat | Ops it must contain |
| --- | --- | --- |
| `intro` | Rook and Wick on the quay the night after the funeral. Two to four lines. | `@set intro_done` |
| `wick_idle` | Rotates 3 short Wick reactions through flags. | `@pose wick` |
| `keeper` | Tobias: the lamp at midnight. Repeat visits get a short line. | `@clue keepers_lamp`, `@set met_keeper` |
| `pier_end` | The new pale boards. Wick goes uneasy. | `@pose wick uneasy`, `@clue new_boards` |
| `ada_door` | Police tape, and Rook's old key doesn't fit. | `@clue changed_lock` |
| `inn_door` | Flavour only ("Not tonight.") | |
| `lad` | "Mayor's town, detective. Go home." | `@battle lad_quay` |
| `lad_after_win` | He lets slip they were "working late". He walks off. | `@clue working_late`, `@set lad_gone` |
| `lad_after_lose` | He sneers. Rook steadies Wick. | |
| `gull` | Befriending choices. Walking straight up makes Gull flee (retry). Sitting on the quay, then letting Wick go to it, succeeds. | `@befriend gull 10`, `@set gull_befriended` |
| `quay_steps` | Only after `gull_befriended`: Gull drags out sawn plank ends from under the steps. Behaviour only; creatures never talk. | `@clue sawn_planks` |
| `deduce_d_sabotage` | Rook's realisation. Then Wick turns toward the lit town hall up the hill and growls. "To be continued." card. | `@pose wick growl`, `@set slice_complete` |

**The text rules test:**
- `test_story_parses`: `DlgParser.parse` on every `.dlg` gives zero errors.
- `test_no_dashes`: no U+2014 or U+2013 in any `.dlg` or `data/*.json` text.
- `test_line_fits_box`: every line or narration is 180 characters or fewer, which is three box lines at Pixelify Sans 8px. Claude tunes the number once Task 9's box exists.
- `test_required_labels_exist`: every label in the table above exists.
- `test_rook_gender_neutral`: no "he", "she", "him", "her", "his" or "hers" in any line spoken by others about Rook. Approximate this by checking lines that contain "detective" or "Rook".

- [ ] **Step 1:** Write the tests.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Brief Sol to draft `harbour.dlg` against the table. The brief includes the no-dashes rule, the warmth rule and the §6 cast voices. Claude then edits it.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5: Commit** "Add harbour slice story script".

### Task 15: The playthrough bot and the reachability check

**Files:**
- Test: `game/tests/integration/test_slice_playthrough.gd`, `game/tests/integration/test_harbour_reachability.gd`

**Interfaces:**
- Consumes: all the logic classes, `harbour.tscn` triggers and NPCs, and `Game.story`.

**The bot** (headless, no rendering):
- Start a new `GameStateData`.
- Run `DlgRunner` through these labels in order: `intro`, `keeper`, `pier_end`, `ada_door`, `lad`.
- For a `battle` event, run a `BattleEngine` with `BattleAI` choosing the player's moves, seed 7. Then route through `Game.handle_battle_end` and continue with the returned label.
- Then run `gull`. Choose options by a scripted policy: first try the wrong option, then the right sequence, to prove retries work. For a `befriend` event, add the creature to the party.
- Then `quay_steps`, then `make_deduction("sawn_planks", "new_boards")` with the pair reversed on purpose, then `deduce_d_sabotage`.
- **Assert:** all 5 clues are held, `ded_sabotage` and `slice_complete` are set, the party has 2 members (Wick and Gull), and Wick is level 12 or above.

**Reachability:**
- Load `harbour.tscn` and build `MapGrid.from_tilemap`, counting the NPCs as occupied.
- From the start cell, every `required_for_slice` trigger except those behind the lad must be reachable: the cell itself for step triggers, any neighbouring cell for examine triggers.
- With `lad_gone` set (the lad hidden), the `gull` and `quay_steps` triggers must become reachable.

- [ ] **Step 1:** Write both tests.
- [ ] **Step 2:** Run. Expected: PASS once Tasks 1 to 14 are in. Fix any content or map gap the tests expose. Don't weaken the assertions.
- [ ] **Step 3: Commit** "Add slice playthrough bot and reachability check".

---

## Art track (in parallel; Sol drafts, Claude cleans up, Vic signs off ★ items)

The shared rules for every art task:
- Drafts go in `art/<area>/work/`. Game-ready files go in `game/art/...`.
- Pixel art is snapped with `tools/sprites/snap_grid.py --size N` and checked with `tools/sprites/palette_check.py` (Task A1).
- Every asset is compared side by side with art/target/style_a_16bit.png at game scale before it's called done.
- Every Sol brief opens with the identity and approval header, names the target images, and repeats the no-dashes rule wherever text appears.

### Task A1: Master palette and harbour tileset ★

**Files:**
- Create: `tools/sprites/palette_check.py`, `game/art/palette/master.png` (48 swatches in an 8×6 grid of 4×4 cells)
- Create: `game/art/tiles/harbour_tiles.png` (16px atlas) and `game/art/tiles/harbour_props.png`

- [ ] **Step 1:** Write `palette_check.py PATH... --palette master.png`. It exits 1 and lists the file and the first off-palette pixel for any violation. Portraits and backdrops are skipped. Test it against a PNG with one off-palette pixel; expected: exit 1.
- [ ] **Step 2:** Sol drafts the palette from art/target/style_a_16bit.png (dusk blues, wet stone, warm lamp ambers, sea blacks, cream). **Vic signs off.**
- [ ] **Step 3:** Sol drafts the tiles in the target A style.
  - **Required tiles:**
    - cobble quay, with 4 variants and edges
    - the quay wall face, with mooring rings, chains and posts
    - sea water, with 3 shimmer frames
    - old pier planks and new pale planks
    - pier posts with rope
    - grass and rock verge, and the slope path
  - **Required props:**
    - the inn front (2×3 tiles high or more), the hanging sign "The Drowned Lantern", lit windows
    - Ada's cottage, with police tape across the door
    - barrels, crates, a net pile, a lamp post
    - the upturned boat (Gull's perch)
    - the quay steps going down

  Claude slices, snaps and palette-checks them, sets the `solid` custom data in Godot, and rebuilds `harbour.tscn` with the real tiles.
- [ ] **Step 4:** Capture the harbour at ×4 and show it next to target A. **Vic signs off the tileset.**
- [ ] **Step 5: Commit** "Add master palette and harbour tileset".

### Task A2: Rook ★

**Deliverables:**
- **Overworld:** 16×24, walking down, up and right with 3 frames each, in `game/art/sprites/rook/`. Trench coat and hat, as in target A.
- **Painted portraits:** about 160×160, in neutral, wary and wry, in `game/art/portraits/rook/`. Style C, gender-neutral.

- [ ] **Step 1:** Sol drafts, Claude snaps and checks. **Vic signs off the design.**
- [ ] **Step 2:** Commit "Add Rook sprites and portraits".

### Task A3: Old Tobias, Coyle's lad and Tinclaw ★

**Deliverables:**
- **Tobias:** overworld 16×24 (idle facing down and facing the sea, with the lantern), portraits neutral and grim.
- **The lad:** overworld 16×24 (idle facing in 4 directions), portraits sneer and rattled.
- **Tinclaw:** a 96×96 battle front sprite (neutral, determined, hurt), redrawn through the pipeline from the old concept: a hermit crab in a rusted cannery tin. It should look scarred and ring-used.

- [ ] **Step 1:** Sol drafts, Claude snaps and checks. **Vic signs off the Tobias, lad and Tinclaw designs.**
- [ ] **Step 2:** Commit "Add Tobias, Coyle's lad and Tinclaw".

### Task A4: Gull, and the battle back sprites ★

**Deliverables:**
- **Gull (Greywing):**
  - 96×96 battle front and back sprites
  - a 24×24 overworld set (perched, hop, walk right ×3)
  - painted portraits (wary, trusting)
  - It's a harbour gull with a black veil of feathers, traumatised.
- **Wick:** a 96×96 battle **back** sprite, matching the approved `art/sprites/wick/battle96/` front.

- [ ] **Step 1:** Sol drafts, Claude snaps and checks. **Vic signs off the Gull design.**
- [ ] **Step 2:** Commit "Add Gull and battle back sprites".

### Task A5: Battle backdrop, UI frames, title art

**Deliverables:**
- **Battle backdrop:** the harbour at dusk, 320×180, painted (style C).
- **UI frames:** 9-slice dialogue, battle and menu frames in pixel art, in `game/art/ui/`. Dusk's own look: dark navy with a brass line, not Pokémon's.
- **Type icons:** six of them, 10×10.
- **Title art:** painted, 320×180, with a "Dusk" logo area.

- [ ] **Step 1:** Sol drafts. Claude cleans up and wires them into Tasks 9 to 12.
- [ ] **Step 2:** Commit "Add battle backdrop, UI frames and title art".

### Task A6: Integration, art-bar review and the Mac build

**Files:**
- Create: `tools/export_mac.sh` (Godot export with ad-hoc signing, then zip with `START HERE.txt`), `game/export_presets.cfg`

- [ ] **Step 1:** Swap every remaining placeholder for final art. Running `palette_check.py` over `game/art/{tiles,sprites,ui}` gives exit 0.
- [ ] **Step 2:** Capture the harbour, a dialogue, the case file and a battle at ×4. Score each against the targets, as with Meridian's map scoring, fix anything below the bar, then show Vic.
- [ ] **Step 3:** Run the test command (expected: all pass). Run `tools/export_mac.sh` and open the zipped app on this Mac from a fresh folder.
- [ ] **Step 4:** Commit "Vertical slice: final art, review and Mac build". This is the build Vic can share.

---

## Not in this slice (next plans)

- In-battle befriending of wild creatures, and wild encounters
- Switching creatures in battle
- The marsh, chapel, inn interior, cottage interior and cannery
- People and Places tabs in the case file
- The creature journal
- Music
- Chapters beyond the harbour beats
