# Wick in Fights Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Wick talks during fights, Rook gains Two Taps, and Wick learns Behind Me from a story moment instead of a level.

**Architecture:** Two Taps is one more of Rook's commands in `BattleRules` (rules first, screen second, as every command is). Wick's lines reuse the remark bubble that opponents already use, fed by a new data file and new moments in `BattleScene`. Story moves are a species list of `[flag, move]` pairs, taught by a new `@learn` story command and caught up on load.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tools/test.sh`).

**Spec:** `docs/superpowers/specs/2026-12-15-dusk-wick-in-fights-design.md`

## Global Constraints

- No em or en dashes in game text, docs or commit messages (a test checks `data/*.json` and `.dlg`).
- Rook is they/them. Wick is she/her.
- Every prompt goes through `Controls.prompt`. Never write a key's name in a label.
- Never hand-edit `game/maps/*.tscn`.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- At most two Wick lines a fight. An opponent's line already showing wins.
- Two Taps: no effort, once a fight, from round 2, only while Wick is on the field and standing.
- Chapter 1 stays a little easy. Show balance numbers to Vic before tuning anything.

## Review Focus

1. Two Taps while Wick is asleep: she wakes and can act (Asleep is in `LASTS` and blocks `left_to_act`). Test in Task 1.
2. Two Taps after Wick fainted or was switched out: not offered. Test in Task 1.
3. A copy of the rules (previews, the pilot) keeps the tapped and extra-turn state, or previews lie. Test in Task 1.
4. Wick's line when she is in reserve or fainted: nothing is said, and no bubble floats over an empty spot. Test in Task 4.
5. A save already past Pike's scene, made before this change: Wick knows Behind Me after loading, exactly once. Test in Task 5.

---

### Task 1: Two Taps in the rules

**Files:**
- Modify: `game/battle/battle_rules.gd`
- Test: `game/tests/unit/test_two_taps.gd` (new)

**Interfaces:**
- Produces: Rook command id `"taps"` in `BattleRules.ROOK` with `{"name": "Two Taps", "note": "Wick comes back to Rook's side. Anything wrong with her ends, and she acts again this round. Once a fight."}`.
- Produces: `BattleRules.TAPS_OPENS := 2`, `var tapped := false`, `var again := {}` (unit id -> true), both carried by `copy()`. `again` clears in `_new_round`.
- Produces: `func wick() -> String`: the id of the friend whose species is `"wick"` if on the field and standing, else `""`.
- Produces: event `{"t": "rook", "id": "taps", "target": <wick id>, "cleared": <status or "">}`.

- [ ] **Step 1: Write the failing tests** in `test_two_taps.gd`, building rules with `BattleRules.create(GameData.battle("lad_quay"), [Creature.create("wick", 12), Creature.create("gull", 12)], 7)`:
  - `test_not_in_round_one_then_once`: `"taps" in` command ids of `commands("rook")`; `targets("rook", "taps") == []` in round 1; after `end_round()`, `targets == ["p0"]`; after using it and `end_round()`, `targets == []`.
  - `test_wick_acts_again_after_acting`: round 2, `act("p0", "lunge", "e0")`, then `act("rook", "taps", "p0")`; `"p0" in left_to_act()`; after a second `act("p0", ...)`, `"p0" not in left_to_act()`.
  - `test_wick_gets_two_turns_if_she_has_not_acted`: round 2, taps first; she acts twice before leaving `left_to_act()`.
  - `test_it_ends_her_condition`: for each of `Burned`, `Soaked`, `Shaken`, `Asleep`, set `units.p0.status`, tap, assert `status == ""` and the event's `cleared` names it; asleep Wick is then in `left_to_act()`.
  - `test_not_while_she_is_away`: `units.p0.hp = 0` gives `targets == []`; a party with Wick in reserve (third member) gives `[]`.
  - `test_a_copy_remembers`: after tapping, `copy().tapped` is true and `copy().left_to_act()` matches.
  - `test_it_costs_no_effort`: effort unchanged by the tap.

- [ ] **Step 2: Run** `tools/test.sh --only=two_taps`. Expected: FAIL (no command `taps`).

- [ ] **Step 3: Implement** in `battle_rules.gd`: add `"taps"` to Rook's list in `commands()` (after `"steady"`); a `"taps"` branch in `targets()` returning `[wick()]` when `not tapped`, `round_no >= TAPS_OPENS` and `wick() != ""`; a `"taps"` branch in `_rook()` that sets `tapped`, clears the status into `e.cleared`, and gives the extra turn: if `acted.has(target)` erase it, else `again[target] = true`. In `act()`, after a friend's move, if `again.has(who)`: erase it and erase `acted[who]`. Add `tapped` and `again` to `copy()`.

- [ ] **Step 4: Run** `tools/test.sh --only=two_taps` then `tools/test.sh --only=battle_rules`. Expected: all PASS.

- [ ] **Step 5: Commit** `Give Rook and Wick Two Taps in the rules`.

### Task 2: Two Taps on stage

**Files:**
- Modify: `game/battle/battle_scene.gd` (`ROOK_POSE`, `_rook()`)
- Modify: `game/battle/battle_fighter.gd` (flame flare)
- Modify: `game/battle/battle_stage.gd` (`flare(who: String)`)
- Test: `game/tests/integration/test_two_taps_stage.gd` (new)
- Create: `tools/shots/two_taps_fight.json`

**Interfaces:**
- Consumes: Task 1's `"taps"` event.
- Produces: `BattleFighter.flare() -> void`: a short rise in flame heat (to about 1.8 times, back to normal over 0.8 s) through a `boost` factor in `_update_flame()`.
- Produces: `BattleStage.flare(who: String) -> void`.

- [ ] **Step 1: Write the failing test** `test_two_taps_plays_out`: open the lad's fight with `--dev-battle` style setup used by `test_battle_scene.gd`, reach round 2, choose `rook taps p0`, and assert: the HUD line reads `"Rook taps their knee twice."`, `stage.fighters.p0.boost > 1.0` right after, and Wick is offered a turn again (`"p0" in hud.ready_to_act()`).
- [ ] **Step 2: Run** `tools/test.sh --only=two_taps_stage`. Expected: FAIL.
- [ ] **Step 3: Implement:** `ROOK_POSE.taps = "tap"` (Rook's existing knee-tap frame, `game/art/world/chars/rook/pose_tap.png`); in `_rook()` a `"taps"` branch: `cue.emit("two_taps")` (existing foley), the line above, `stage.pose_rook("tap")`, then `stage.flare(on)`, then Wick's reply `"I'm here."` through Task 4's `_wick_says` once that task lands (until then, nothing). Hold 0.6 s like the whistle.
- [ ] **Step 4: Run** the test, then `tools/test.sh`. Expected: PASS.
- [ ] **Step 5: Write** `tools/shots/two_taps_fight.json` (lad's fight, Study, Lunge, round 2 Two Taps, Lunge again) and film it: `tools/shoot.sh tools/shots/two_taps_fight.json build/two-taps-fight`. Check the knee-tap pose reads at gameplay speed. If it doesn't read, say so in the report (new art is Vic's call).
- [ ] **Step 6: Commit** `Stage Two Taps: the knee, the sound, Wick's flame`.

### Task 3: The simulated players use Two Taps

**Files:**
- Modify: `game/tools/balance_sim.gd` (`_casual_rook`, `_casual`)
- Test: `game/tests/unit/test_balance_routes.gd`

**Interfaces:**
- Consumes: Task 1. `BattlePilot.plan` needs no change: it already tries every ready command through `copy()`.

- [ ] **Step 1: Write the failing test** `test_the_casual_player_taps_sometimes`: run the sim's casual player through `pike` 50 times with a fixed seed and count rounds where `rules.tapped` became true; assert the count is above 10 and below 50.
- [ ] **Step 2: Run** `tools/test.sh --only=balance_routes`. Expected: FAIL.
- [ ] **Step 3: Implement:** in `_casual_rook`, after the patch check, tap when Wick has any status (chance 0.7), otherwise when available with chance 0.3; after a tap, give Wick's extra action to `_strongest`.
- [ ] **Step 4: Run** the test. Expected: PASS.
- [ ] **Step 5: Record numbers:** `tools/balance.sh` before (stash the change) and after. Keep both tables for the report. Do not tune.
- [ ] **Step 6: Commit** `Let the balance tool's players use Two Taps`.

### Task 4: Wick's voice

**Files:**
- Create: `game/data/wick_lines.json`
- Modify: `game/core/game_data.gd` (`static func wick_lines(moment: String) -> Array`)
- Modify: `game/battle/battle_scene.gd` (moments, limit, `"by": "wick"`)
- Modify: `game/battle/battle_hud.gd` (`_follow`: keep the bubble over a friend clear of its plate)
- Test: `game/tests/integration/test_wick_lines.gd` (new)

**Interfaces:**
- Produces: `BattleScene.WICK_MOST := 2`, `func _wick(moment: String, name := "") -> void`, `func _wick_says(t: String) -> bool` (skips the limit; for the Two Taps reply).
- Produces: `battles.json` remarks with `"by": "wick"` are said over Wick's unit, and count toward the limit.

**Moments and copy** (`wick_lines.json`, exact; Vic reads them in game):

```json
{
  "start": ["Watch its head, Rook. It shows what's coming.", "Stay behind me.", "I can smell how scared it is."],
  "windup": ["It's breathing in. Something big's coming.", "It's winding up. Brace."],
  "broken": ["It's open. Now.", "Its guard's gone, Rook."],
  "weak": ["There. That's where it hurts.", "Did you see it flinch?"],
  "friend_low": ["{name}'s hurt, Rook.", "{name} can't take much more."],
  "won": ["Can we go home now?", "I've earned the crust, haven't I?"]
}
```

- `start`: once, on round 1's menu, unless the round already has a windup.
- `windup`: when a round begins and any enemy plan's move has `"then"` (Deep Breath, Climb).
- `broken`: after the opponent's `broken` remark had its chance.
- `weak`: after Study reveals a weakness the player hadn't met.
- `friend_low`: a friend other than Wick drops to a third of their health or less; `{name}` is `hud.name_of(id)`.
- `won`: in `_win()`, before the reward lines.
- Choose the line least recently said for that moment (a static dictionary is enough).

- [ ] **Step 1: Write the failing tests:** `test_at_most_two_a_fight` (play a full lad fight with autoplay and count Wick bubbles: at most 2); `test_windup_is_noticed` (ring fight, force Drownbell's plan to `deep_breath`, assert the bubble text is from `windup` and sits over Wick's unit); `test_silent_when_she_is_away` (Wick fainted: `_wick("won")` shows nothing); `test_a_fight_can_give_her_its_own_line` (a remark with `"by": "wick"` appears over her); `test_every_line_fits` (each line breaks into at most two rows with `hud._in_two`).
- [ ] **Step 2: Run** `tools/test.sh --only=wick_lines`. Expected: FAIL.
- [ ] **Step 3: Implement** the data file, `GameData.wick_lines`, the moments above, the limit counter reset in `start()`, and `by: "wick"` resolving to `rules.wick()`. Wire Task 2's reply.
- [ ] **Step 4: Run** the tests, then `tools/test.sh` and `tools/playthrough.sh`. Expected: PASS.
- [ ] **Step 5: Film** `tools/shoot.sh tools/shots/two_taps_fight.json tools/shots/pike_fight.json build/wick-voice` and check each line at gameplay speed, at Fast and with the text box up.
- [ ] **Step 6: Commit** `Let Wick talk during fights`.

### Task 5: Behind Me from the story

**Files:**
- Modify: `game/data/species.json` (wick: drop `[13, "behind_me"]`, add `"taught": [["pike_tried", "behind_me"]]`)
- Modify: `game/battle/creature.gd` (`func teach(move: String) -> bool`, public wrapper of `_learn`, true if new)
- Modify: `game/dialogue/dlg_parser.gd` (`@learn species move`), `game/dialogue/dlg_runner.gd` (returns `{"t": "narr", "text": "<Name> learns <Move>."}` for each friend of that species who didn't know it, travelling or resting; nothing if none)
- Modify: `game/story/cannery.dlg` (`pike_press`)
- Modify: `game/core/game_state_data.gd` (catch up on load)
- Modify: `game/tools/balance_sim.gd` and `tools/balance/chapter1.json` (step `{"learn": "behind_me", "by": "wick"}` before each `pike`)
- Test: `game/tests/unit/test_story_moves.gd` (new); update `game/tests/unit/test_moves_page.gd` (`test_a_win_names_the_new_move...` moves from Behind Me at 13 to Kindle at 14)

**Interfaces:**
- Produces: `Creature.teach(move: String) -> bool`; `GameStateData.catch_up_story_moves() -> void`, called at the end of `from_dict`.

**Story copy** (exact), after `> A Tinclaw comes round from behind Pike and stands beside it.`:

```
> Wick steps in front of Rook and lowers her head.
@learn wick behind_me
```

- [ ] **Step 1: Write the failing tests:** `test_wick_no_longer_learns_it_by_level` (`Creature.create("wick", 15)` lacks `behind_me`); `test_pikes_scene_teaches_it_once` (run `pike_press` to the battle: one narration `"Wick learns Behind Me."`; replaying via `pike_rematch` says nothing); `test_old_saves_catch_up` (a dict with flag `pike_tried` and Wick at 14 without it loads knowing it; loading twice adds it once; without the flag, not known); `test_the_parser_checks_learn` (`@learn wick` alone is an error).
- [ ] **Step 2: Run** `tools/test.sh --only=story_moves`. Expected: FAIL.
- [ ] **Step 3: Implement** as above. A move taught while Wick already brings four goes to `unseen`, so the Party page marks it.
- [ ] **Step 4: Run** `tools/test.sh`, `tools/playthrough.sh` and `tools/balance.sh --only=pike,ring`. Expected: PASS, and balance within a few points of Task 3's numbers.
- [ ] **Step 5: Commit** `Teach Wick Behind Me in Pike's scene`.

### Task 6: Docs and report

**Files:**
- Modify: `docs/HANDOFF.md` (new dated section), `docs/battle-bible.md` (Two Taps, story moves, Wick's lines)

- [ ] **Step 1:** Write the sections: what each piece does, the data files, the shot lists, and that Two Taps' later steps and later story moves come with each chapter. Note that the growth part awaits Astra's review.
- [ ] **Step 2:** `tools/dev.sh`, `tools/playthrough.sh`, and the art check. Expected: all PASS.
- [ ] **Step 3: Commit** `Hand off Wick's voice, Two Taps and story moves`.
- [ ] **Step 4:** Report to Vic: the clip and stills, the balance before and after, the lines as drafted, and questions last. Delete raw clips after Vic has seen them.
