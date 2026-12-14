# Dusk 2.5D Milestone 2: the Slice on the New World

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The whole 2D slice plays again in the lit 3D harbour: talk and
examine, the case file, the lad fight staged side-on, befriending Gull, the
ending card, saves, and the bot and reachability checks.

**Architecture:** Port, don't redesign. The 2D `Overworld`, `Npc`, `Trigger`
and `BattleScene` on `main` (786bfa9) are the reference; their rules and tests
carry over, their grid maths becomes 3D areas and distances. NPCs and triggers
are rows in `HarbourLayout`, built into `maps/harbour.tscn` by
`build_harbour.gd` like everything else. A root script `Harbour` takes over
the old `Overworld` job (dialogue, case file, pause, autosave, dev flags).
Battles stage in the same lit scene: the camera swings low and side-on, and
the 320×180 battle UI draws on top.

**Tech Stack:** Godot 4.7.2 (Forward+, Metal), GDScript, the headless runner
(`tests/run_tests.gd`), Python 3 + Pillow for the art checker.

**Spec:** `docs/superpowers/specs/2026-12-11-dusk-hd2d-design.md` §6, §7, §8,
§9 step 2. Story and cast: `docs/superpowers/specs/2026-12-10-dusk-chapter-1-design.md`.

## Global Constraints

- Follow the current [branch and commit rules](../../../AGENTS.md#code-and-git).
- Every commit credits each model whose work is in it: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`, plus `Co-Authored-By: GPT-6.2 Sol (OpenAI Codex) <noreply@openai.com>` when Sol's art or writing is in it. A new model or third-party asset gets a line in `CREDITS.md`.
- 32 texels per metre on every world sprite. Sprites `TEXTURE_FILTER_NEAREST`, no mipmaps.
- 60 fps in normal play, no hitch entering or leaving battle.
- No procedural or code-drawn sprites. Stand-ins live only under
  `game/art/world/chars/placeholder/` and are old hand-made 2D sprites from
  `main`, never shapes or tints.
- Wick is the mature form only. Never the baby form, including portraits.
- Game text, briefs and docs: no em or en dashes. Rook is gender-neutral.
- Befriending, not capture. The party holds 4.
- `maps/harbour.tscn` is generated. Change `harbour_layout.gd` or
  `build_harbour.gd`, then rebuild; never hand-edit the scene.
- Rules from spec §7 that the 2D code enforced and must come back with tests:
  no usable creature counts as a loss; an HP bar moves only when its hit is
  shown; autosave on dialogue end and area load, never mid follow-up; after a
  loss the party is healed and Rook faces the opponent; a new game plays the
  intro, dev flags skip it.

## Review Focus

1. **Walking round the lad.** The 3D quay is 7 m deep, not one tile. Any lane
   past the lad (along the water edge, hugging the fence, diagonally) must be
   shut while he's there and open once he's gone. Pinned in Task 1.2.
2. **Confirm with nothing obvious in front.** Standing diagonally to Tobias,
   or with Wick and a door both in reach. Expect: the thing Rook faces and is
   closest to answers; nothing behind Rook ever does. Pinned in Task 1.3.
3. **Moving during dialogue.** Holding an arrow key as a dialogue opens or
   closes must not walk Rook through it. Pinned in Task 1.1.
4. **Standing on a step trigger.** It fires once on entry, not every frame,
   and again only after Rook steps off and back on. Pinned in Task 1.3.
5. **Befriending with a full party.** With 4 in the party, Gull must not be
   marked befriended and vanish without joining. Pinned in chunk 3.

---

## Chunk order

Each chunk ends with captures for Vic and a commit. Art comes from Sol in
parallel (track A) and swaps in at chunk 5; until then stand-ins follow the
placeholder rule above.

| # | Chunk | Vic sees | Size |
| --- | --- | --- | --- |
| 1 | **Talk and examine on the quay:** NPCs, triggers, dialogue, Wick's poses, case file and pause menu, the lad's gate, intro | walking up to Tobias, talking, examining the pier end, the lad blocking the east quay | 4 tasks |
| 2 | **The lad fight, side-on:** camera swing, Wick and Tinclaw face off in the lit scene, battle UI over it, win and loss flows | the fight from swing-in to swing-out | 4 tasks |
| 3 | **Gull and the ending:** Gull on the east quay, befriending, party of 4 rule, quay steps, deduction, "To be continued." | the slice played to the card | 3 tasks |
| 4 | **Saves, bot, reachability:** save v2 with 3D position, Continue, the bot walking the real scene, reachability over the walkable area | Continue putting Rook back where they were; test counts | 3 tasks |
| 5 | **Art swap-in:** Sol's NPC sets, Gull perched and hopping, side-view battle sprites, battle backdrop, Wick poses and emotes, mature Wick portraits, title touch-up | A/B picks for each character set, then the slice with final art | as art lands |

**Track A (Sol, parallel, starts with Vic's go):** briefs to Vic's personal
Sol per the style guide, in this order: Tobias, Coyle's lad, Gull (4
directions, walk cycles; Gull perched and hop); Wick's 5 poses and 2 emote
icons; side-view battle sprites for Wick, Tinclaw and Gull (idle, attack,
hurt); the east quay backdrop the battle camera sees; Wick's six portraits in
the mature form; the title's Wick. Vic signs off each character set (A/B).

Only chunk 1 is broken into steps below. Each later chunk gets the same
treatment, from what chunk 1 actually built, before it starts.

### Overworld story animations

The first harbour pass is playable. Compare Rook and Wick in the same place
on two occasions in `tools/shots/two_taps.json`.

1. Rook turns towards Wick, crouches, settles with one knee raised and taps
   twice. Match the hand contacts to the existing `two_taps` clip, 211 ms
   apart. Wick rests her chin on the knee. When the player advances the
   memory, she adds one paw, then the other.
2. After the chain knocks, Rook makes the same invitation. This time Wick
   rests only her chin. Hold the pose until the player advances.

Rook also crouches to inspect the pier boards and check on Wick after
a loss. Approaching Gull has a distinct seated silhouette. The boat
and plank retrieval use Gull's eight story poses. Review those scenes
with `tools/shots/acting.json` and `tools/shots/gull_retry.json`.

For future scenes, follow the same rules. Keep feet anchored and avoid a visible slide when characters
turn. Check both facing directions, fast text, skipped lines and the return
to walking. The player should never have to wait for a repeated gesture.
Use the approved sprites and the world art workflow.

---

## Chunk 1: Talk and examine on the quay

### Task 1.1: Walker stops for dialogue and keeps a true facing

**Files:**
- Modify: `game/world/walker.gd`
- Test: `game/tests/integration/test_walker.gd`

**Interfaces:**
- Produces: `Walker.facing_vec: Vector2` (unit, last input direction, 8-way;
  `facing` stays the 4-way sprite name). `Walker.face_toward(p: Vector3) -> void`
  sets both from a world point. A player-controlled Walker reads no keyboard
  input and decelerates to rest while `Game.busy` is true.

- [ ] **Step 1: Write the failing tests**
  - `test_busy_ignores_keyboard`: set `Game.busy = true`, hold
    `Input.action_press("move_right")` 30 ticks; Rook's x moves < 0.05. Release, clear busy.
  - `test_facing_vec_follows_diagonal`: `input_override = Vector2(1, -1)`, 20
    ticks; `facing_vec.is_equal_approx(Vector2(1, -1).normalized())`, `facing == "right"` or `"up"`.
  - `test_face_toward`: Rook at origin, `face_toward(Vector3(0, 0, -3))`;
    `facing == "up"`, `facing_vec == Vector2(0, -1)`.
- [ ] **Step 2: Run, expect FAIL** `godot --headless --path game --script res://tests/run_tests.gd -- --only=walker`
- [ ] **Step 3: Implement** in `walker.gd`. `input_override` and dev-walk
  steps still drive Rook while busy (tests and captures need that); only the
  keyboard is gated.
- [ ] **Step 4: Run, expect PASS**, then the full suite (153 + 3).
- [ ] **Step 5: Commit** `Walker: ignore keys while busy, keep an 8-way facing`

### Task 1.2: NPCs, triggers and the lad's gate in the layout

**Files:**
- Create: `game/world/npc.gd` (`class_name Npc extends Walker`)
- Create: `game/world/trigger.gd` (`class_name Trigger extends Area3D`)
- Modify: `game/world/harbour_layout.gd`, `game/tools/build_harbour.gd`, `game/world/camera_rig.gd` (limits only)
- Create: `game/art/world/chars/placeholder/{tobias,lad,gull}/` (old 2D sprites from `main`, renamed to `idle_<dir>_0.png`)
- Test: `game/tests/integration/test_harbour3d.gd`

**Interfaces:**
- Produces `Npc`: exports `dlg_label: String`, `hidden_if_flag: String`,
  `start_facing: String`, `block_size: Vector3` (zero means the capsule only;
  otherwise a box collider of that size centred on the feet, used for the lad's
  gate), `placeholder_scale: float = 1.0` (sprite scale for stand-ins only).
  Methods `is_present(state: GameStateData) -> bool`, `set_present(on: bool)`
  (visibility and every collider together). NPC bodies sit on collision layer 1
  so Rook and Wick bump into them.
- Produces `Trigger`: exports `trigger_id`, `dlg_label`, `kind` (`"examine"` or
  `"step"`), `requires_flag`, `hidden_if_flag`, `required_for_slice: bool`,
  `size: Vector3`. Methods `is_active(state) -> bool`,
  `distance_to_point(p: Vector3) -> float` (0 inside the box). Monitors layer 2.
- Produces in `HarbourLayout`: `NPCS` rows `{name, dlg_label, frames, pos, facing, hidden_if, block_size, scale}`,
  `TRIGGERS` rows `{name, id, dlg_label, kind, pos, size, requires, hidden_if, required}`,
  and a solid `EastBarricade` wall plus its crate, barrel and net props.
- Produces in the scene: `Harbour/Npcs/<Name>`, `Harbour/Triggers/<Name>`;
  Tobias carries a `Lantern` FlickerLight child.

Placements (Proposal, tuned by eye on the captures; metres, x east, z toward camera):

| Name | Label | Pos | Notes |
| --- | --- | --- | --- |
| Tobias | `keeper` | (7.2, 0, 1.0) | faces left, lantern light #EEA964, energy 1.2, range 4 |
| Lad | `lad` | (17.0, 0, 1.7) | faces left, hidden if `lad_gone`, `block_size` (1.2, 2, 1.8) |
| Gull | `gull` | (20.5, 0, 1.6) | faces left, hidden if `gull_befriended` |
| PierEnd | `pier_end` examine | (4.0, 0, 13.5), size (2, 1.5, 1) | required |
| AdaDoor | `ada_door` examine | (8.5, 0, -4.4), size (1.4, 2, 0.6) | required |
| InnDoor | `inn_door` examine | (-9.0, 0, -3.9), size (1.4, 2, 0.6) | |
| QuaySteps | `quay_steps` step | (22.5, 0, 2.0), size (2, 1, 1.2) | requires `gull_befriended`, required |
| EastBarricade | wall | min (16.4, -1, -4.8), max (17.6, 3, 0.8) | crates, barrels and net stacked on it |

Camera `limits_x` becomes (-13, 19) so the east quay frames.

- [ ] **Step 1: Write the failing tests** in `test_harbour3d.gd`
  - `test_harbour_has_npcs_and_triggers`: nodes for every row above; the
    triggers marked required are `pier_end`, `ada_door`, `quay_steps`.
  - `test_npcs_stand_on_the_quay`: a down ray from each NPC's pos + (0, 1, 0)
    hits the world within 1.1 m.
  - `test_lad_shuts_every_lane` (Review Focus 1): Rook placed at x 14 on lanes
    z = -4.2, -2, 0, 1.2, 2.2, walks right 120 ticks; final x < 16.4 on every lane.
  - `test_lane_opens_when_lad_gone`: `set_present(false)` on the lad; Rook at
    (14, 0, 1.7) walks right 120 ticks; final x > 18.
  - `test_tobias_lantern_has_source`: `Npcs/Tobias/Lantern` exists and is not culled to the character layer.
- [ ] **Step 2: Run, expect FAIL** `... -- --only=harbour3d`
- [ ] **Step 3: Implement** `npc.gd`, `trigger.gd`, the layout rows and the
  builder (`_build_npcs`, `_build_triggers`, called from `_extend`). Copy the
  stand-ins with `git show main:game/art/sprites/<who>/<file>`.
- [ ] **Step 4: Rebuild and run** `godot --headless --path game --script res://tools/build_harbour.gd` (prints `harbour.tscn: OK`), then the full suite. Expect PASS.
- [ ] **Step 5: Commit** `NPCs, triggers and the lad's gate on the 3D quay`

### Task 1.3: The Harbour script: talk, examine, step, story hooks

**Files:**
- Create: `game/world/harbour.gd` (`class_name Harbour extends Node3D`), set as the root script by the builder
- Test: `game/tests/integration/test_harbour_play.gd`; restore `test_dialogue_end_autosaves` in `test_review_fixes.gd`

**Interfaces:**
- Consumes: `Npc`, `Trigger`, `Walker.facing_vec`, `Walker.face_toward`
  (Tasks 1.1, 1.2); `DialogueBox` (`run`, `request_pose`, `request_icon`,
  `request_battle`, `request_befriend`), `CaseFileUI` (`open`,
  `deduction_dialogue`), `PauseMenu` (`open`, `open_case_file`), `Game.autosave()`.
- Produces: `signal dialogue_requested(label: String)`; `@export var run_dialogue := true`;
  `interact() -> bool`; `refresh() -> void`; `actor_named(id: String) -> Walker`;
  `npcs() -> Array`, `triggers() -> Array`, `find_npc(label) -> Npc`.
  Constants `REACH := 1.3` (m, Rook's feet to an NPC's feet or a trigger box)
  and `FACE_CONE_DEG := 55.0` (half-angle off `facing_vec`). Battle and
  befriend handlers are stubs that resume the dialogue; chunks 2 and 3 fill them.

`interact()` order, as in 2D: Wick, then a present NPC with a label, then an
active examine trigger. Among candidates in reach and inside the cone, the
nearest wins; the NPC (or Wick) then `face_toward`s Rook. Step triggers fire
on `body_entered` by Rook, once per entry. Dev flags carry over from
`Overworld._apply_dev_args` with `--dev-cell` replaced by `--dev-pos=x,z`.

- [ ] **Step 1: Write the failing tests** (`run_dialogue = false`, catching `dialogue_requested`)
  - `test_ignores_confirm_when_busy`: `Game.busy = true`; Rook facing Tobias at 1 m; `interact()` is false.
  - `test_talks_to_npc_in_front`: Rook at Tobias + (-1, 0, 0) facing right → `"keeper"`; Tobias turns to Rook (`facing == "left"`).
  - `test_diagonal_counts_behind_does_not` (Review Focus 2): Rook at Tobias + (-0.8, 0, 0.8), `facing_vec` toward him → `"keeper"`; same spot facing away → false.
  - `test_wick_beats_door`: Wick and the AdaDoor both in reach and cone, Wick nearer → `"wick_idle"`.
  - `test_examine_trigger`: Rook at (4, 0, 12.2) facing down (+z) → `"pier_end"`.
  - `test_hidden_npc_neither_blocks_nor_talks`: flag `lad_gone`, `refresh()`; the lad is invisible, its colliders disabled, `interact()` beside it is false.
  - `test_step_trigger_once_per_entry` (Review Focus 4): flag `gull_befriended`; Rook walks into QuaySteps and stands 60 ticks → one `"quay_steps"`; walks out and back → two.
  - `test_new_game_plays_intro_once` and `test_dev_flag_skips_intro`: ported from `main:game/tests/integration/test_overworld.gd`.
  - `test_dialogue_end_autosaves`: ported from `main:game/tests/integration/test_review_fixes.gd`.
- [ ] **Step 2: Run, expect FAIL** `... -- --only=harbour_play`
- [ ] **Step 3: Implement** `harbour.gd`, porting `main:game/world/overworld.gd`
  function by function; rebuild the harbour.
- [ ] **Step 4: Run the full suite, expect PASS.**
- [ ] **Step 5: Commit** `Harbour: talk, examine and step triggers in 3D`

### Task 1.4: Captures for Vic

**Files:** none committed (deliverables in `build/m2c1/`).

- [ ] **Step 1:** Clip at 1920×1080, `--fixed-fps 60`, absolute `--write-movie`
  path, `--dev-walk` route: spawn, walk to Tobias, talk (dialogue over the lit
  scene), turn to the pier, walk to the end, examine, back up the pier, east to
  the lad, bump the gate, talk to the lad up to the battle line.
- [ ] **Step 2:** Stills: Tobias mid-dialogue, the pier end examine, the lad's
  gate in frame, the case file open over the 3D, the pause menu.
- [ ] **Step 3:** Encode with ffmpeg to `build/m2c1/chunk1.mp4`; check every
  frame isn't identical (a stalled run); score the stills against the style
  guide before sending.
- [ ] **Step 4:** Report to Vic: clip, stills, short list, questions last.

---

## Chunk 2: The lad fight, side-on

Port `main:game/battle/battle_scene.gd` (the 2D overlay) and stage it in the
lit harbour. Rules, AI and engine are unchanged. Run tests with
`tools/test.sh`; capture with the shot tools Neon is building (fallback
`tools/capture.sh`).

### Task 2.1: BattleStage: the fight staged in the scene

**Files:**
- Create: `game/battle/battle_stage.gd` (`class_name BattleStage extends Node3D`)
- Modify: `game/world/camera_rig.gd`, `game/world/harbour_layout.gd` (`ARENAS`), `game/tools/build_harbour.gd` (adds `Harbour/BattleStage`)
- Create: `game/art/world/battle/placeholder/tinclaw/idle.png` (the old 2D `front_neutral.png` from `main`, a stand-in)
- Test: `game/tests/integration/test_battle_stage.gd`

**Interfaces:**
- Produces `HarbourLayout.ARENAS`: `{"lad_quay": {"centre": Vector3(14.0, 0, 1.4), "spread": 1.6, "rook_back": 1.6}}`.
  Wick stands at centre - (spread, 0, 0) facing right, the foe at centre + (spread, 0, 0)
  facing left, Rook a further `rook_back` behind Wick, the opponent NPC stays where it stands.
- Produces `BattleStage.enter(battle_id: String, player_species: String, foe_species: String) -> void`
  (awaitable, about 0.8 s: places everyone, hides the follower, swings the camera),
  `exit() -> void` (awaitable: removes the combatants, shows the follower beside Rook, swings back),
  `act(side: String, kind: String) -> void` (awaitable; kind `"attack"` lunges 0.5 m at the other side and back,
  `"hurt"` flashes and knocks back 0.15 m, `"faint"` fades out), `combatant(side) -> Sprite3D`.
- Produces `CameraRig.frame_battle(centre: Vector3) -> void` and `release() -> void`, both awaitable tweens:
  battle framing is pitch 14°, distance 16 m, aimed at the arena centre with no look-ahead.
  Outside a battle the framing tests keep passing unchanged.
- Combatant frames: `res://art/world/battle/<species>/{idle,attack,hurt}.png` (Sol, chunk 5); missing frames
  fall back to `idle`, then to `res://art/world/battle/placeholder/<species>/idle.png`, then for Wick to its
  overworld `idle_right_0.png`. Combatants are `WorldScale.sprite`s on the character layer, so the fill light reaches them.

- [ ] **Step 1: Write the failing tests**
  - `test_enter_places_side_on`: after `enter("lad_quay", "wick", "tinclaw")`, the player combatant is left of the foe on x,
    both within 0.05 m of centre z, Rook is left of Wick, the follower Wick is hidden.
  - `test_camera_swings_low_and_back`: after `enter`, the camera pitch is between -18° and -10°; after `exit`, back to -32° ± 1°.
  - `test_exit_restores`: combatants freed, follower visible again within 1.5 m of Rook.
  - `test_attack_lunges_and_returns`: during `act("player", "attack")` the combatant's x rises by at least 0.4 m; afterwards it's back within 0.01 m.
  - `test_missing_art_falls_back`: a species with no frames gets the placeholder or Wick's overworld frame, never a null texture.
- [ ] **Step 2: Run, expect FAIL** `tools/test.sh --only=battle_stage`
- [ ] **Step 3: Implement** stage, arena row, camera methods; rebuild the harbour.
- [ ] **Step 4: Run, expect PASS**, then the full suite.
- [ ] **Step 5: Commit** `BattleStage: fights staged side-on in the lit harbour`

### Task 2.2: BattleScene: the 2D battle UI over the 3D stage

**Files:**
- Create: `game/battle/battle_scene.gd`, `game/battle/battle_scene.tscn` (restored from `main`, backdrop and TextureRect sprites removed)
- Test: `game/tests/integration/test_battle_scene.gd` (restored from `main`, adapted)

**Interfaces:**
- Consumes: `BattleStage.act` (Task 2.1).
- Produces: `BattleScene.start(battle_id: String, stage: BattleStage = null) -> String` (awaitable, `"won"` or `"lost"`),
  test seams `autoplay`, `autoplay_move`, `text_time` as on `main`. With a stage, each `move` event plays
  `act(side, "attack")`, each `damage` event `act(target, "hurt")` before its plate moves, each `faint` `act(side, "faint")`.

- [ ] **Step 1: Write the failing tests** (restored from `main` plus one)
  - `test_autoplay_fight_finishes`, `test_low_growl_only_can_lose_without_game_over`, `test_battle_with_no_party_is_not_a_win` (spec §7).
  - `test_plate_moves_only_when_hit_shown` (spec §7): play a damage event for the foe with `hp` 10 while the
    foe's real hp is already 0; the foe bar width is `96 * 10 / max_hp`, not 0.
- [ ] **Step 2: Run, expect FAIL** `tools/test.sh --only=battle_scene`
- [ ] **Step 3: Implement** the port; plates, move menu, tutorial hints and text unchanged.
- [ ] **Step 4: Run, expect PASS**, then the full suite.
- [ ] **Step 5: Commit** `Battle UI over the 3D stage`

### Task 2.3: The fight from the lad's dialogue, win and loss

**Files:**
- Modify: `game/world/harbour.gd` (`_on_battle`, `place_after_loss`, `--dev-battle=`)
- Test: `game/tests/integration/test_harbour_battle.gd`

**Interfaces:**
- Consumes: Tasks 2.1, 2.2; `Game.handle_battle_end(id, result) -> String`; `DialogueBox.resume(label)`.
- Produces: `Harbour.battle: BattleScene`, `Harbour.place_after_loss(battle_id: String) -> void`.
  `_on_battle(id)`: stage enter, `battle.start(id, stage)`, stage exit, `handle_battle_end`, after a loss
  `place_after_loss`, then `dialogue.resume(label)`. `place_after_loss` puts Rook 1.0 m from the opponent toward
  the arena centre, facing the opponent, Wick beside Rook.

- [ ] **Step 1: Write the failing tests** (`autoplay` on, `text_time` 0)
  - `test_win_runs_follow_up_and_opens_the_gate`: run the `lad` dialogue with a winning autoplay; afterwards `lad_gone` is set,
    the lad is hidden and `working_late` is in the case file.
  - `test_loss_puts_rook_in_front_of_lad` (spec §7): after a loss the party is at full HP, Rook is within `Harbour.REACH`
    of the lad and `interact()` returns true with `"lad"` requested.
  - `test_win_saves_only_after_follow_up` (spec §7): no save file exists between the win and the end of `lad_after_win`; one exists after.
- [ ] **Step 2: Run, expect FAIL** `tools/test.sh --only=harbour_battle`
- [ ] **Step 3: Implement** the wiring and `--dev-battle=`.
- [ ] **Step 4: Run, expect PASS**, then the full suite.
- [ ] **Step 5: Commit** `The lad fight: from dialogue to side-on battle and back`

### Task 2.4: Captures for Vic

- [ ] **Step 1:** One shot: talk to the lad, the camera swings in, a few turns (scripted picks: Lunge), the win, the
  swing back, the lad walks off, Rook walks through the open gate. Stills: swing-in, a lunge, a hurt flash, the follow-up line.
- [ ] **Step 2:** A second shot of a loss (Low Growl only) ending with Rook in front of the lad.
- [ ] **Step 3:** Report: clip, stills, short list, questions last. Raw frames deleted.
