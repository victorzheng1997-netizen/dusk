# Chapter 5: The People We Trust | Encounter Plan

## Implemented optional encounters

The plan below predates the extra matches. Its level estimates assume the player skips them. Tobias offers Roseshore and Tinclaw from Chapter 3, Lettie offers Maplebur and Reedveil from Chapter 4, and Tobias brings Steamussel and Bellfry once Chapter 6 starts (moved from Chapter 5 on 21 December). Open matches come first on the stall's menu, and the case file names who is waiting. Each win awards experience and a lunch ticket once. Practice remains available.

Coyle's lad waits east of the cannery gate from Kit's signature until the chapter ends. His level 17 Rock type, Rivetusk, can use Lunge, Pry, Low Growl and Stamp Twice into Slate Charge. The player can withdraw or lose and return. Only victory reveals the ward card. The card is optional on every route.

**Status:** Preproduction encounter spec for Vic and implementation teams. Grounded in live code and data ([battles.json](../../game/data/battles.json), [species.json](../../game/data/species.json), [moves.json](../../game/data/moves.json), [type_chart.gd](../../game/battle/type_chart.gd), [battle_rules.gd](../../game/battle/battle_rules.gd), [game.gd](../../game/autoload/game.gd), [chapter_four.gd](../../game/world/chapter_four.gd)), the [fixed companion roster](../creature-roster.md), [weaknesses.md](weaknesses.md), [chapter-5-preproduction.md](../story/chapter-5-preproduction.md) and [chapter-5-rehearsal.html](../story/chapter-5-rehearsal.html).

**Scope:** Nonvisual encounter design, pacing, Ice debut, recruitment, save contracts, QA targets and pose/asset hook requirements for **Tug (`breakwater`)**. Items marked **[Proposal]** await Vic's sign-off before locking data, scripts or art.

---

## 1. Chapter 4 Carryover and Live Baseline

### Actual Levels Entering Chapter 5 (Live Cubic Curve)

Chapter 3 (`spar_moss` is `spar: true`, 0 XP) and Chapter 4 (0 battles) award zero XP. Every Chapter 4 save (`chapter_four_done`) enters Chapter 5 at the exact live cubic level band from Chapter 2 exit (`level^3` in [creature.gd](../../game/battle/creature.gd)):

| Incoming save route through Chapter 4 | Wick | Gull | Optional recruits |
| --- | --- | --- | --- |
| Minimal floor (Ch1 required + Ch2 `paper_follow`, 0 Ch2 XP) | Lv 14 (89%) | Lv 13 (32%) | None |
| Standard required route (Ch1 required + Ch2 `marsh_driver`) | Lv 15 (67%) | Lv 14 (29%) | None |
| Thorough route (Ch1 + wilds + Ch2 `marsh_driver` + road wilds + Moss) | Lv 16 (40%) | Lv 15 (16%) | Crumb/Brim Lv 14, Moss Lv 14, road wilds |

- **Guaranteed party:** **Wick (Lv 14 to 16) + Gull (Lv 13 to 15).** Live Chapters 2 to 4 do not yet recruit Reed (`fenlure`), Hob (`kilnback`) or Sparks (`gutterjack`), and Moss (`cairnram`) is optional. Tuning must never rely on Moss, Hob, Crumb or Water coverage.
- **Guaranteed Fire/Water coverage against Breakwater (`weak: Fire, Water`):**
  - **Fire (guaranteed):** Wick always carries free `ember_flick` (Fire, Foc, 40, +1 effort, Burned) and unlocks `kindle` at Lv 14 (Fire, Foc, 42, cost 2, spends Burned for 1.8x combo). Paired with Gull's `gust` (Flare 1.8x combo on Burned, wears +1 guard even though Wind is neutral), every guaranteed pair can break Tug's guard cleanly without optional allies.
  - **Water (optional bonus):** Crumb (`tinclaw`) and Roseshore (`roseshore`) bring `brine_spray` (Water, Foc, 40, +1 effort, Soaked). Note that `Soaked` halves Wick's Fire damage, giving multi-companion parties an interesting sequencing choice rather than a free bypass.
- **Planned curve note:** [progression.md](progression.md) (100 pts/level, Ch5 band Lv 23 to 27) is not live yet. Because `spar_tug` uses `spar: true`, Tug automatically matches Wick's level under both the live cubic curve (Lv 14 to 16) and any future 100-point migration without re-tuning the battle definition.

### Chapter 4 Flags Read by Chapter 5

Tug's encounter does not depend on any Chapter 4 choice (`fire_route`, `fire_rota`, `fire_helped`, `fire_kit_called`, `fire_bread`, `fire_photo`, `missing_invited_wick`). Those flags drive Thursday night's phone call, Friday morning's ramp reunion and Nell's notebook lead; Tug's quay scene stays reachable on every carryover history.

---

## 2. Encounter Count, Pacing and Protected Scenes

- **Mandatory fights:** **0.** All three investigations (Bill 906 / Mrs Vale, Ward cards / ferry log / cancellations, Nell's night / K03 emergency entry) and the ferry records remain 100% reachable without fighting or winning.
- **Optional Chapter 5 encounters:** **1** story practice bout (**`spar_tug`** on the quay slip), plus **1 [Proposal]** post-recruitment Ada's bowl rematch (**`spar_breakwater`**) so players can test Tug or revisit the Ice matchup after Chapter 5.
- **Strictly protected scenes (zero combat, zero encounter interrupts):**
  - `#1 Thursday night` (flat phone call, washhouse radio/dish scrape, foster ramp call).
  - `#2 Friday morning` (West Road dog ramp reunion, gate slip, Kit's works statement and signing).
  - `#5-#6 Who got paid?` (County Records Bill 906, Mrs Vale's spare room, dock worker blue slip 318).
  - `#7-#9 Who took them home?` (May ledger, Christmas photograph family call, former driver call, ferry office log, Ada's kitchen cancellation calls).
  - `#10 Nell's night` (porter blind-spot walk, 14 August shift sheet, Greyhallow Practice K03 entry and Wick's wrist nudge).
  - `#11-#12 Close` (Kit's swap confession at the hook, chosen family call about the green blanket, chapter end).

---

## 3. Tug (`breakwater`) Data and Ice Tell `[Proposal]`

### Species Definition (`game/data/species.json`)

Matches [creature-roster.md](../creature-roster.md) (Ice physical tank, signature move **Breaker Wall**) and [weaknesses.md](weaknesses.md) (`weak: ["Fire", "Water"]`, `resists: ["Ice"]`). Passes `test_creature.gd` (at least one non-Electric/Ice weakness). No new stats or conditions added.

```json
"breakwater": {
  "id": "breakwater",
  "name": "Breakwater",
  "types": ["Ice"],
  "weak": ["Fire", "Water"],
  "resists": ["Ice"],
  "favour": "breaker_wall",
  "base": {"hp": 88, "atk": 78, "def": 82, "foc": 42, "res": 58, "spd": 30},
  "xp_yield": 98,
  "learnset": [
    [1, "rime_shove"],
    [1, "hold_fast"],
    [9, "brine_spray"],
    [14, "breaker_wall"]
  ]
}
```

- **Speaker name (`game/data/speakers.json`):** `"breakwater": {"name": "Tug", "portrait_dir": "res://art/portraits/breakwater"}` so `Creature.own_name()` returns `"Tug"` once recruited while `display_name()` returns `"Breakwater"` before joining (exact pattern used by `cairnram` / Moss in [test_moss_spar.gd](../../game/tests/unit/test_moss_spar.gd)).
- **Traits:** Defer Breakwater's traits to the next global traits pass (same as `cairnram`), keeping `traits.json` untouched for Chapter 5's first slice.

### Moves (`game/data/moves.json`)

Uses only existing `BattleRules` fields (`then`, `self`, `gain`, `cost`). Zero new status effects or combat rules required.

```json
"rime_shove": {
  "id": "rime_shove", "name": "Rime Shove", "type": "Ice", "category": "physical",
  "power": 45, "gain": 1, "note": "A heavy shoulder check that chills the air."
},
"rime_swell": {
  "id": "rime_swell", "name": "Rime Swell", "type": "Ice", "category": "status",
  "power": 0, "then": "breaker_wall"
},
"breaker_wall": {
  "id": "breaker_wall", "name": "Breaker Wall", "type": "Ice", "category": "physical",
  "power": 68, "cost": 3, "self": "Braced",
  "note": "A heavy Ice heave that braces Tug for the rest of the round."
}
```

### Practice Encounter (`game/data/battles.json`: `spar_tug`)

```json
"spar_tug": {
  "chapter": 5,
  "enemies": [{
    "species": "breakwater",
    "health": 1.65,
    "might": 0.65,
    "guard": 4,
    "acts": 2,
    "plans": {"rime_shove": 4, "brine_spray": 2, "rime_swell": 4, "hold_fast": 1}
  }],
  "spar": true,
  "arena": "quay_slip",
  "on_win": "trust_tug_win",
  "on_lose": "trust_tug_lose",
  "on_leave": "trust_tug_stop"
}
```

### The Ice Tell and Study Debut

1. **In-battle visual and UI telegraph:** When Tug plans `rime_swell` (`then: "breaker_wall"`), the engine automatically drives the full two-turn tell without new UI widgets:
   - `UiArt.plan_icon()` follows `m.then` and displays the existing [type_ice.png](../../game/art/ui/type_ice.png) icon in `BattleHUD`'s Ice tint (`#D6CDF2`, already defined at [battle_hud.gd:25](../../game/battle/battle_hud.gd#L25)).
   - `PlanBadge` draws the half-ring (`ring = 0.5`) on the `rime_swell` turn and full ring (`ring = 1.0`) on the `breaker_wall` turn, while the forecast reads `"Next: gets ready to use Breaker Wall"`.
   - `battle_scene.gd:194` triggers the charge pose (`windup`) and frost particles along Tug's shoulders (matching the rehearsal line: *"Frost creeps over Tug's shoulders. He digs both flippers into the shingle."*).
   - Gull's `Lookout` (+20% against a charging foe) activates on the `breaker_wall` turn; guard break or `Mourning Cry` cancels the heavy hit cleanly unless Alert.
2. **Study introduces Ice:** `"chapter": 5` on `spar_tug` passes `5` to `TypeChart.met()` ([battle_hud.gd:250](../../game/battle/battle_hud.gd#L250)), crossing `TypeChart.MET_FROM["Ice"] == 5` ([type_chart.gd:11](../../game/battle/type_chart.gd#L11)). Using **Study** immediately displays **Weak: Fire, Water** and **Resists: Ice** (crossed-out `type_ice.png`).
3. **Required engine hook for out-of-battle Ice visibility:** [GameStateData.chapter()](../../game/core/game_state_data.gd#L77-L78) currently returns only `2 if has_flag("chapter1_complete") else 1`. Extend it to check chapter completion/start flags through Chapter 5 (returning `5` once Chapter 5 has started or `breakwater_befriended` / `saw_breakwater` is set). Otherwise `PartyRoster`, `UiArt.weak_strip()` and `FieldGuide` will keep hiding Ice even after Tug joins.

### Verified Damage Math (Live `BattleRules.hit()` Formula)

At **Wick Lv 15** (41 HP, DEF 20, RES 21, FOC 24, SPD 26) and **Gull Lv 14** (38 HP, DEF 16, RES 19, FOC 20, SPD 27) against **Tug Lv 15** (`max_hp` 51 base -> **122 HP** with `1.65 * SPAR_HEALTH 1.45`; solo Wick: 84 HP; ATK 28, DEF 29, FOC 17, RES 22, SPD 14; effective `might = 0.65 * SPAR_MIGHT 1.3 = 0.845`; `NIMBLE = 0.85` because Tug SPD 14 < party):

| Hit / combo | Target | Verified damage | Share of HP / tactical role |
| --- | --- | ---: | --- |
| Tug `breaker_wall` (Ice, Phys, 68, STAB) | Wick Lv 15 (neutral) | 15 | 37% (Braced: 8; Behind Me + Faithful: 6) |
| Tug `breaker_wall` (Ice, Phys, 68, STAB) | Gull Lv 14 (neutral) | 19 | 50% (Braced: 9; Lv 13 floor: 20 / 56%) |
| Tug `breaker_wall` (Ice, Phys, 68, STAB) | Moss Lv 14 (**1.5x Ice weak**) | 18 | 40% of 45 HP (teaches Ice weakness safely) |
| Tug `rime_shove` (Ice, Phys, 45, STAB) | Wick Lv 15 / Gull Lv 14 | 11 / 13 | 27% / 34% |
| Worst-case same-target round (`breaker_wall` + `rime_shove`) | Wick Lv 15 / Gull Lv 14 / Gull Lv 13 | 26 / 32 / 34 | **Survivable from full HP** (41 / 38 / 36 HP) |
| Tug `brine_spray` (Water, Foc, 40) | Wick Lv 15 (**1.5x Water weak**) | 8 + Soaked | Halves Wick's Fire; teaches Two Taps / Patch Up |
| Wick Lv 15 `ember_flick` (Fire, Foc, 40, **1.5x**) | Tug Lv 15 (122 HP, RES 22) | 15 + Burned (9/rd) | Wears 1 guard (2 after Study), starts Burned |
| Gull Lv 14 `gust` on Burned Tug (**1.8x Flare**) | Tug Lv 15 | 16 | Wears 1 guard via Flare combo |
| Wick Lv 15 `kindle` on Burned Tug (**1.5x + 1.8x**) | Tug Lv 15 | 30 (45 Open) | Finishes Tug in 4 to 5 rounds |

- **No `charges_the_weaker` habit:** Unlike Moss's agile mountain ram spar, Tug is a heavy retired harbour animal testing his footing rather than hunting the weakest ally. Keeping standard target selection (plus `brine_spray` Soaking Wick as a Water wrinkle) differentiates Tug cleanly from Moss while preserving a 4 to 5 round fight.

---

## 4. Staging, Outcomes and Story Recruitment

### Placement and Trigger Flow (`harbour`)

- **Trigger window:** Opens on `harbour` immediately after Kit signs her statement (`ch5_signed` / `signed`).
- **First trigger & fallback:** On the first trip across the quay after signing, a fish barrow rattles past and Wick notices it (prompting the player down to the east slip near `LANDING` / `quay_steps`). If the player walks past or takes another exit first, re-surface the barrow/deckhand cue on the walk back toward the kennels so Tug is never missable before `#11 Back at the kennels`.
- **Pre-bout sequence (mirrors [chapter-5-rehearsal.html](../story/chapter-5-rehearsal.html) `#3 The quay`):**
  1. Tug frees the grounded skiff on the slip (`skiff` / `shoulder` beat).
  2. Deckhand tosses a fish; Tug swims past it to fetch the loose towline. Optional fish-pickup beat (`trust_tug_fish`) merges straight back into the rope beat.
  3. Player takes the towline and walks it to the bollard / iron ring (`moor`). Tug checks the knot, then takes his fish.
  4. Deckhand offers a friendly round: **Try a practice bout** (`@battle spar_tug`) or **Take him for a walk instead** (skips bout cleanly).
- **Arena (`quay_slip` [Proposal]):** Add `"quay_slip"` in [harbour_layout.gd](../../game/world/harbour_layout.gd) near the east landing/slip (`centre: Vector3(20.5, 0, 1.4)`, `spread: 2.25`, `rook_back: 1.75`, `owner: Vector3(4.2, 0, -0.2)` for the deckhand), clear of `GullBoat` and `LandingLamp`. Fallback if reusing an existing arena during greybox: `"spar"` (`Vector3(13.25, 0, 1.2)`).

### Win, Loss, Stop and Skip Paths

Every branch heals the party (via `Game.handle_battle_end` for `spar: true`), awards **0 XP** (no farming), keeps the ferry office and all three investigations unobstructed, and flows into Tug's story recruitment:

| Outcome | Label | Flags set | Party / progression result |
| --- | --- | --- | --- |
| **Skip** (*Take him for a walk instead*) | `trust_tug_walk` | `saw_breakwater`, `tug_done`, `breakwater_befriended` | Zero fights; Tug follows Rook up the slip and joins immediately. |
| **Win** (`spar_tug` won) | `trust_tug_win` -> `trust_tug_walk` | `saw_breakwater`, `sparred_breakwater`, `spar_tug_won`, `tug_done`, `breakwater_befriended` | Wick melts the crust on Tug's shoulders; Tug rolls onto his back; unlocks optional Ada's bowl rematch `spar_breakwater` [Proposal]; Tug joins. |
| **Lose** (`spar_tug` lost) | `trust_tug_lose` | `saw_breakwater`, `sparred_breakwater` | Party healed; wave knocks Wick off her feet and Tug tows her back by the collar; offers **Try again** (`spar_tug`) or **Take him for a walk instead** (`trust_tug_walk`, still recruits Tug). |
| **Stop / Leave** (`Stop` button) | `trust_tug_stop` | `saw_breakwater`, `sparred_breakwater` | Party healed; same calm two-choice menu (**Try again** / **Take him for a walk instead** -> `trust_tug_walk`). |

- **Join level:** Recruit Tug via `@befriend breakwater 14` (or `maxi(14, Wick.level - 1)` if higher-level saves arrive later; at live Lv 14 to 16 this keeps Tug at Lv 14 or 15 with all four starter moves learned: `rime_shove`, `hold_fast`, `brine_spray`, `breaker_wall`).
- **No duplicate recruitment:** Guard the slip trigger with `@if breakwater_befriended -> trust_tug_after` (short deckhand ambient line) and rely on `GameStateData.welcome()` / `knows("breakwater")` idempotency.

---

## 5. Full Party Handling and Friday Routine

### Mechanical Flow (`PARTY_MAX == 4`)

Use the exact live pipeline in [harbour.gd:410-422](../../game/world/harbour.gd#L410-L422), [game_state_data.gd:51](../../game/core/game_state_data.gd#L51) and [pause_menu.gd:268-308](../../game/ui/pause_menu.gd#L268-L308):
1. `@befriend breakwater 14` creates Tug and calls `Game.state.welcome(tug)`.
2. If `party.size() < 4`: Tug joins `party` directly.
3. If `party.size() == 4`: `welcome()` appends Tug to `resting` and sets `Game.choose_who_rests = true`.
4. As soon as `trust_tug_walk` closes, `harbour.gd:410` automatically opens `pause_menu.open_newcomer()` (*"Who goes home to Ada's so Tug can come along?"*), letting the player either swap out any non-Wick companion or cancel (`Send Tug home`) to leave Tug resting. Wick remains immovable (`can_rest(0) == false`).

### Story Framing for Tug's Friday Routine `[Proposal]`

Addresses preproduction's open question (*"Decide how the crew covers Tug's Friday routine when the party is full"*):
- **Add one conditional line in `trust_tug_walk` when `party.size() >= 4` (or via deckhand ambient line):** The deckhand laughs that Friday's fish barrow still runs whether Tug is down at the slip or curled up by Ada's yard, and they will leave a mackerel by the wall if Rook brings him back on rounds.
- **In-battle Whistle (`Call`):** When Tug rests at Ada's, Rook's `Call` command brings Tug in for his `"favour": "breaker_wall"`, letting full-party players still see Tug's Ice wall even when he stays home.

---

## 6. Saves, Continue and Case Journal Contracts

- **Autosave checkpoints:** Rely on `harbour.gd`'s existing post-dialogue autosave (never mid-battle or mid-transition). Safe checkpoints:
  1. Immediately after Thursday night's call / Friday morning ramp transition (`ch5_morning`).
  2. After Kit signs (`ch5_signed`) before walking to the quay.
  3. On `harbour` after declining/stopping/losing `spar_tug` (before recruitment) -> Continue resumes at the slip with the deckhand/Tug still offering the bout or walk.
  4. After `trust_tug_walk` (and after `open_newcomer()` closes if party was full) -> `breakwater_befriended`, `tug_done`, `party` and `resting` persist cleanly; Continue never replays the barrow, towline or recruitment.
  5. Mid-investigation saves (e.g. midway through Bill 906 vouchers or Nell's counter/steps split) never reset `tug_done` or `spar_tug_won`.
- **Save slot summary ([save_slots.gd](../../game/core/save_slots.gd)):** Add Chapter 5 branches above `chapter_four_done` (`chapter_five_done` -> `"Chapter 5 finished"`, `ch5_started` -> `"Chapter 5"`).
- **Case file journal ([case_pages.gd](../../game/case/case_pages.gd)):** Follow the exact `cairnram` pattern (lines 115-118):
  - After `saw_breakwater` (before joining): title `"Breakwater"`, subtitle `"Ice"`, note about freeing the skiff and fetching the towline before the fish.
  - Once `"breakwater"` is in `party` or `resting`: title `"Tug"`, subtitle `"Breakwater, Ice"`, note about following Rook up the slip on Fridays.

---

## 7. Balance, QA and Automated Test Targets

### Balance Route (`tools/balance/chapter5.json`) `[Proposal]`

Required by [test_balance_routes.gd](../../game/tests/unit/test_balance_routes.gd) whenever a new battle is added to `battles.json`. Include three paths from live Chapter 4 exit states:
1. **Minimal floor (`paper_follow`):** Wick Lv 14, Gull Lv 13 -> `spar_tug`.
2. **Standard required pair:** Wick Lv 15, Gull Lv 14 -> `spar_tug`.
3. **Full four-friend party (with Ice-weak Moss):** Wick Lv 16, Gull Lv 15, Crumb Lv 14, Moss Lv 14 -> `spar_tug`.

### Simulator Gates (`tools/balance.sh --route=chapter5 --runs=1000`)

| Party | Casual (rested, first try) | Planner (first try) | Masher (rested) | Median turns |
| --- | --- | --- | --- | --- |
| Wick Lv 14 + Gull Lv 13 (floor) | >= 75% | >= 95% | 35% to 65% | 4 to 6 |
| Wick Lv 15 + Gull Lv 14 (standard) | 80% to 95% | >= 95% | 45% to 70% | 4 to 5 |
| Four companions (Wick/Gull/Crumb/Moss) | >= 90% | >= 95% | >= 75% | 4 to 5 |

*(Also verify `spar_breakwater` in `tools/balance/sparring.json` if adopted. Vic's playtest overrides simulator output.)*

### Automated Test Targets

1. **Unit (`game/tests/unit/test_tug_spar.gd` [Proposal], mirroring [test_moss_spar.gd](../../game/tests/unit/test_moss_spar.gd)):**
   - `spar_tug` data check: `spar == true`, `chapter == 5`, valid `HarbourLayout.ARENAS[b.arena]`, `BattleRules.reward(b) == 0`, `on_win`/`on_lose`/`on_leave` labels exist in `Game.story`, `BattleFoley.CLIPS` covers `rime_shove`, `rime_swell`, `breaker_wall`.
   - Two-turn Ice tell: `rime_swell` deals 0 damage, queues `breaker_wall` for next round, exposes non-empty forecast, triggers Gull's `Lookout` (+20%), and is cancelled by `Mourning Cry` or Guard Break (kept when Alert).
   - Survival invariant: fresh Wick Lv 14 + Gull Lv 13 and Wick Lv 15 + Gull Lv 14 survive worst-case `breaker_wall` + `rime_shove` on the same target from full HP.
   - `breaker_wall` on player Tug applies `Braced` for the rest of the round.
   - `Game.handle_battle_end("spar_tug", result)` heals everyone on `won`/`lost`/`left`, sets `sparred_breakwater` on all outcomes, sets `spar_tug_won` only on `won`, and routes each outcome to its label without breaking older spars.
   - Portraits and journal: `Breakwater` before joining, `Tug` after joining; `160x160` portrait and `640x640` bust load cleanly.
2. **Unit (`test_creature.gd`, `test_field_guide.gd`, `test_battle_scene.gd`, `test_balance_routes.gd`):**
   - `TypeChart.met(breakwater, "resists", 4)` is `[]`; `TypeChart.met(breakwater, "resists", 5)` is `["Ice"]`.
   - `GameStateData.chapter()` returns `5` once Chapter 5 is active, exposing Ice on `PartyRoster`, `UiArt.weak_strip()` and `FieldGuide` without leaking Ice into Chapters 1 to 4 tests.
   - Study on `spar_tug` shows `Fire`, `Water` weak and `Ice` resisted.
3. **Integration & Walkthrough (`game/tests/integration/test_chapter_five_tug.gd` [Proposal] + `play_bot.gd`):**
   - Skip, lose, stop and win paths all recruit Tug cleanly and leave the ferry office / all three investigations accessible.
   - Full party of 4 places Tug in `resting`, triggers `open_newcomer()`, keeps Wick locked, and survives `SaveSystem` save + `Continue` with zero duplicate recruitment or replayed barrow cues.
   - Fast advance / skip through the quay sequence preserves flags and never soft-locks the slip.

---

## 8. Required Poses, FX and Audio Hooks `[Proposals for Art/Audio Handoff]`

*(Vic signs off Tug A/B designs side by side before sprite production. All world sprites must follow `docs/art/hd2d-style-guide.md`, `art/palette/master_palette.txt` and `check_world_art.py`.)*

| Asset / hook | Exact requirement | Code reference |
| --- | --- | --- |
| **8 Battle poses** (`game/art/world/battle/breakwater/*.png`) | `idle`, `breathe`, `windup` (frost forming on shoulders / flippers dug in), `attack` (heavy Breaker Wall heave), `cast` (Rime Swell / Brine Spray), `guard`, `hurt`, `faint` (8 px `FOOT_INSET`) | [battle_fighter.gd:6-8](../../game/battle/battle_fighter.gd#L6-L8) |
| **Overworld sprites** (`game/art/world/chars/breakwater/*.png`) | Standard `idle_right_0`, `idle_right_1` (+ walk frames if following up slip), plus scene poses: `pose_heave` (shoulder under skiff), `pose_tow` (towline in tusks), `pose_roll` (win belly-up roll) | [walker.gd](../../game/world/walker.gd), `harbour_acting.gd` |
| **Portraits** | `game/art/portraits/breakwater/breakwater_neutral.png` (160x160 hard pixel) + `game/art/busts/breakwater_neutral.png` (640x640 painted bust) | [party_roster.gd](../../game/ui/party_roster.gd), [test_moss_spar.gd:165-175](../../game/tests/unit/test_moss_spar.gd#L165-L175) |
| **Battle FX & anchor hooks** | Add `"breakwater"` height in [battle_effects.gd:237](../../game/battle/battle_effects.gd#L237), frost-crust/ice-shard VFX for `rime_swell`/`breaker_wall`/`rime_shove`, breathing period (~1.55 s) in [battle_fighter.gd:163](../../game/battle/battle_fighter.gd#L163), and `plan_badge.gd` head anchor | [battle_effects.gd](../../game/battle/battle_effects.gd), [plan_badge.gd:22](../../game/battle/plan_badge.gd#L22) |
| **Props & NPCs (reusable or new)** | Fish barrow, grounded skiff, loose towline prop, deckhand NPC (`chars/worker` or dedicated deckhand sprite) | `harbour_layout.gd` |
| **Battle foley** | Register `rime_shove`, `rime_swell` (cracking frost) and `breaker_wall` (heavy ice/surf impact) in [battle_foley.gd](../../game/audio/battle_foley.gd); confirm quay ambience loop survives the bout | [battle_foley.gd](../../game/audio/battle_foley.gd) |
