# Chapter 3: The Missing | Encounter Plan

**Playable version.** All three Chapter 3 encounters are built. The optional West Road dry-stone wall skirmish (`west_road_wall`, Lv 15 Bellfry and Lv 15 Cindermoor) stands on the cobbles east of the practice frontage from `#4 The kennel office` onward, allows withdraw and retry, and pays experience once on the first win. Moss (`spar_moss`) uses the marsh gate arena after Grace leaves the gauge, with two stamps warning of Slate Charge; winning unlocks a permanent invitation on the bank, while stopping, losing and walking past leave the route home open. Once `sparred_cairnram` is set, Ada's bowl offers a zero-stakes Cairnram practice spar (`spar_cairnram`) so a player who befriended Moss can test it before Chapter 4. Run `tools/balance.sh --route=chapter3` and `tools/balance.sh --route=sparring` to check every setup.


**Status:** Preproduction encounter spec for Vic and implementation teams. Grounded in live Chapter 1 and 2 data ([battles.json](../../game/data/battles.json), [species.json](../../game/data/species.json), [moves.json](../../game/data/moves.json), [traits.json](../../game/data/traits.json), [battle_rules.gd](../../game/battle/battle_rules.gd)), the [fixed companion roster](../creature-roster.md), [chapter-3-preproduction.md](../story/chapter-3-preproduction.md) and the [current dialogue rehearsal](../story/chapter-3-rehearsal.html).

**Scope:** Nonvisual encounter design, tuning, progression, data contracts and test targets only. Items marked **[Proposal]** await Vic's sign-off before locking data or scripts.

---

## 1. Live Baseline Entering Chapter 3

### Party Levels and XP (Live Cubic Curve)

The live game uses cubic XP thresholds (`level^3` in [creature.gd](../../game/battle/creature.gd)) and pays `floor(xp_yield * level / 7)` (tripled outside wild fights) to every travelling and resting friend via [GameStateData.reward()](../../game/core/game_state_data.gd).

| Incoming route from Chapter 1 and 2 | Wick | Gull | Crumb / Brim (if recruited) |
| --- | --- | --- | --- |
| Minimal required Ch1 (`lad_quay`, `marsh_gate`, `pike`, `ring`) + Ch2 `paper_follow` (live quirk: 0 Ch2 XP) | Lv 14 (89%) | Lv 13 (32%) | Not in party |
| Standard required Ch1 + Ch2 `marsh_driver` (win or "Show the dates", +552 XP) | Lv 15 (67%) | Lv 14 (29%) | Not in party |
| Ch1 + Ch1 wilds (`wild_tinclaw`, `wild_haarmoth`) + Ch2 `marsh_driver` | Lv 15 (92%) | Lv 14 (58%) | Lv 14 (44% / 29%) |
| All Ch1 + Ch2 wilds (`maplebur`, `reedveil`, `roseshore`) + Ch2 `marsh_driver` | Lv 16 (40%) | Lv 15 (16%) | Lv 14 (90% / 76%) |

**Design anchor:** Tune all Chapter 3 encounters for **Wick Lv 14 to 16** and **partners Lv 13 to 15**, with **Wick + Gull** as the guaranteed baseline pair.

**Progression note:** [progression.md](progression.md) proposes a future 100-points-per-level curve placing Chapter 3 at Lv 18 to 21 (ceiling 22, 300 required points). That system is not yet live. Section 6 shows how these encounters map onto both live cubic XP and the proposed 100-point curve.

### Fixed Companion Roster and Live Party Realities

Per [creature-roster.md](../creature-roster.md), Vic locked a fixed cast of ten companions across the campaign:

- **Chapter 1 (live):** Wick (story), Gull (story), Crumb (`tinclaw`, optional), Brim (`haarmoth`, optional).
- **Chapter 2 (planned vs live):** Reed (`fenlure`) and Hob (`kilnback`) are planned story companions in the roster doc, but neither joins yet in live [paper_trail.dlg](../../game/story/paper_trail.dlg). Meanwhile, live [road_wildlife.dlg](../../game/story/road_wildlife.dlg) currently allows befriending `maplebur`, `reedveil` and `roseshore`, so real Chapter 2 saves may already arrive at the four-slot party cap (`DlgRunner.PARTY_MAX == 4`) with friends resting at Ada's.
- **Chapter 3 (fixed roster):** **Moss (`cairnram`, Nature / Rock)** is the **sole recruitable companion** in Chapter 3. No other Chapter 3 encounter should use `wild: true` befriending or add a companion.

### Guaranteed Party Kit Entering Chapter 3

Every player arrives with at least:
- **Wick (Lv 14 to 16):** `lunge` (Nature, Phys, 50, +1 effort), `ember_flick` (Fire, Foc, 40, +1, Burned), `low_growl` (Dark, all Shaken), `black_flame` (Dark, Foc, 72, cost 3, +1 guard on weakness), plus `kindle` (Lv 14, unseen), `behind_me` (taught at Pike, Cover + Braced, cost 1) and optional `hold_fast` (quay stall lesson). Traits: `low_light`, `faithful`.
- **Gull (Lv 13 to 15):** `peck` (Nature, Phys, 35, +1 effort), `gust` (Wind, Foc, 40, +1, Flare on Burned), `mourning_cry` (Dark, cost 2, Asleep), `squall` (Wind, Foc, 54, cost 2, all), plus `tailwind` (Lv 11, +2 effort, unseen) and `swoop` (Lv 13, Wind, Phys, 65, unbraces, unseen). Traits: `lookout` (+20% vs charging foe), `sea_legs`.

---

## 2. Encounter Count and Story Placement

### Recommendation

- **Mandatory fights:** **0.** Chapter 3 is an investigation and grief chapter. Every clue, record and deduction must remain reachable without winning a fight.
- **Optional Chapter 3 encounters:** **2** (1 anchor encounter from preproduction + 1 **[Proposal]** early warm-up skirmish), plus **1 [Proposal]** post-meeting Ada's bowl sparring unlock so players who recruit Moss can test Moss before leaving for Chapter 4.
  - **Minimal fallback [Proposal]:** If Vic wants Chapter 3 completely quiet until the end of the search, drop `west_road_wall` and ship **1 optional encounter (`spar_moss`)** plus the Ada's bowl unlock.

### Story Beat Map (Grounded in `chapter-3-rehearsal.html`)

| Rehearsal scene | Story beat | Encounter policy |
| --- | --- | --- |
| #1 Last night | Gate wave / walk home | **Protected.** No encounters. |
| #2 Before opening | 3:30 am rota, feed order or linen shelves | **Protected.** Domestic promise kept. |
| #3 The dresser | City hearing letter, Ada's letter, door height marks | **Protected.** Core grief beat. |
| #4 The kennel office | Kit calls island ferry office; walk west to vet | Free walking opens; no forced combat. |
| #5 The practice | Collar gingham thread, bill 906, treasurer request | **Protected** inside practice and at Grace's waiting spot. **[Proposal]** `west_road_wall` sits off-path along the west road stone wall during free walking (opt-in, never blocks the practice door). |
| #6 The cupboard | Coat hem scrap, K03 Barney match, vet calls back | Investigation only; no combat. |
| #7 Behind the office door | Kit's private pier account or kept boundary | **Protected.** Emotional trust beat. |
| #8 Outside Greyhallow | Barney's rug routine and Ada's fridge list | **Strictly protected.** Zero battle, recruitment, reward or forced contact. K03 stays permanently. |
| #9 Two rows of stitches | Grace identifies her stitching on Nell's ribbon | **Protected.** Grief and memory beat. |
| #10 The records window | Sam finds the first poster; Wick lunch callback | Quiet working detour; no combat. |
| #11 The tide gauge | Retracing the prologue search map with Grace | **Protected** through deduction solve. |
| #12 On the way home | Grace keeps original; Rook copies map; marsh bank side path | **Encounter 1: `spar_moss`** (Moss, Cairnram). Voluntary spar strictly after Grace finishes speaking. |
| #13 The kitchen door | Hearing notice, Wick's question, cardboard hinge wedge | **Protected.** Quiet chapter close. |

### Protected Scene Rules

1. **Barney (K03) is never fought, challenged or recruited.** Do not place a Briarhound encounter anywhere in Chapter 3 so Barney's scene carries no combat echo.
2. **Never interrupt Grace or Kit during an active escort or emotional beat.** Both optional encounters live on explicit opt-in side spots with an immediate pass option (`Leave them be` / `Take the quay road home`).
3. **Never gate clues, diary entries or Chapter 4 handoff on an encounter.** Passing every encounter leaves the case file, search map and pending treasurer/ferry requests 100% intact.
4. **Do not spoil future roster companions.** Exclude `kilnback`, `fenlure` and `thistlehop` from Chapter 3 opponents (consistent with the [sparring design spec](../superpowers/specs/2026-12-14-dusk-sparring-and-rumble-design.md)).

---

## 3. Encounter 1: Moss's Voluntary Spar (`spar_moss`)

Grounded in [chapter-3-preproduction.md](../story/chapter-3-preproduction.md) ("Prototype a voluntary spar after Grace finishes speaking. Telegraph Slate Charge and let the player brace or switch. Win opens a join choice.") and [chapter-3-rehearsal.html](../story/chapter-3-rehearsal.html) lines 500 to 526.

### Identity and Weaknesses (Live `species.json`)

- **Species:** `cairnram` (Nature / Rock), base stats `HP 76, ATK 82, DEF 78, FOC 38, RES 54, SPD 52`, `xp_yield: 96`.
- **Weaknesses:** `Ice`, `Nature`. **Resists:** `Rock`.
- **Chapter 3 visibility:** `TypeChart.MET_FROM` hides `Ice` until Chapter 5, so **Nature** is Moss's sole visible and usable weakness here. Both guaranteed companions carry free Nature moves (`Wick`'s `lunge` and `Gull`'s `peck`), ensuring every party can break guard without optional recruits.

### Moss in the playable chapter

The encounter at the marsh gate is optional. Moss matches Wick's level. Health stays at 1.55 times base health, with the usual spar bonus against two friends. Guard stays at four. Moss now has two actions per round at 0.56 might each. The weights are four for Lunge, two for Bramble Rush, four for Stamp Twice and one for Hold Fast.

Stamp Twice spends one action without dealing damage. Slate Charge takes the first action next round, so a guard break or sleep can cancel it unless Moss is alert. The second action can still land. Moss charges the weaker friend: Slate Charge goes at whoever has the smaller share of their health left, and the other action that round follows it (the `charges_the_weaker` habit in `battles.json`, from 18 December). Both arrows point at that friend before the player acts. Wick can cover Gull with Behind Me, or the player can use Low Growl to weaken both attacks.

At level 15 against Wick and a level 14 Gull, Moss has 106 HP. With no other effects, Slate Charge and Bramble Rush together deal 26 of Wick's 41 HP or 35 of Gull's 38 HP. A healthy pair can survive both hits on the same target. Check this at Wick levels 14 through 16 in [the spar tests](../../game/tests/unit/test_moss_spar.gd).

### Balance check

Run `tools/balance.sh --route=chapter3 --runs=1000` with the default seed. In the rested simulation, Wick and Gull won 44% of first attempts by repeating their strongest attacks, down from 66% before Moss charged the weaker friend and 99% before that. The casual strategy finished with 67% of party health on average and still won every time. Rook's patching keeps that player safe from anything Moss does. A heavier charge or more might left the casual player at 93% to 95% but dropped the masher to 7% to 11%, so neither was kept. Both strategies won every simulated first attempt with four companions. The planner won all 100 trials per party. Fights lasted four to five turns. The casual and full-party win rates remain above the original targets below. Keep the added safety of reserves in mind during human playtesting.

### Outcomes

Stopping or losing heals the party and offers a rematch. Winning sets `spar_moss_won`. Saying goodbye keeps the invitation available on the bank, including after the ending. Only accepting sets `cairnram_befriended` and brings Moss along at level 14. With four active friends, Moss waits at Ada's while the player chooses who rests. Wick stays in the party.

---

## 4. Optional Encounter 2 and Sandbox Spar `[Built]`

### Encounter 2: West Road Wall Skirmish (`west_road_wall`) `[Built]`

- **Placement:** An opt-in gap in the dry-stone wall on the west road between the quay and the vet frontage, well clear of the practice door and Grace's waiting spot. Available during free walking from `#4 The kennel office` onward. Always presents an explicit opt-out (*Leave them be*).
- **Species (100% live assets, non-roster):** **Bellfry** (Lv 15, Wind / Rock, weak Water/Dark, resists Wind) + **Cindermoor** (Lv 15, Fire / Nature, weak Water/Wind, resists Nature). Both fit the west road's slate eaves and stone wall gaps per [field_guide.gd](../../game/core/field_guide.gd). Neither is recruitable.
- **Mechanical purpose:**
  - Foreshadows Moss's telegraphing earlier in the chapter via Bellfry's `climb` -> `dive` two-turn wind-up with `charges_the_weaker` (rewarding Gull's `lookout`, guard breaks and `behind_me` / `Cover`).
  - Pairs Cindermoor's `ember_flick` burn with Bellfry's `gust` Flare combo and rewards `swoop` (unbraces Cindermoor's `smouldercoat`), Wick's `black_flame` (+1 guard on Dark-weak Bellfry) and Wind hits into Cindermoor.
  - Gives players who skipped Chapter 2's `marsh_driver` XP (including the `paper_follow` path) an optional catch-up bout before leaving Greyhallow.

```json
"west_road_wall": {
  "withdraw": true, "chapter": 3,
  "enemies": [
    {
      "species": "bellfry",
      "level": 15,
      "health": 1.85,
      "might": 0.9,
      "guard": 4,
      "plans": {"gust": 5, "climb": 4, "echo_chamber": 3},
      "habits": ["charges_the_weaker"]
    },
    {
      "species": "cindermoor",
      "level": 15,
      "health": 1.8,
      "might": 0.88,
      "guard": 4,
      "plans": {"ember_flick": 5, "bramble_rush": 4, "smouldercoat": 1}
    }
  ],
  "arena": "west_road",
  "confront": {"nothing": "Nobody's directing them.", "ways": []},
  "on_win": "west_road_wall_win",
  "on_lose": "west_road_wall_retry",
  "on_leave": "west_road_wall_retry"
}
```

- **Verified Lv 15 tuning:** Bellfry 72 HP (guard 4), Cindermoor 79 HP (guard 4). Against Wick Lv 15 / Gull Lv 14: `dive` hits Wick for 22 (54%) and Gull for 17 (45%); `echo_chamber` hits Gull for 11 (29%, Exposed); `ember_flick` hits Wick for 4 (resisted) and Gull for 7; `bramble_rush` hits Wick for 10 and Gull for 8. Even against healthy Lv 14 Wick (39 HP) or Lv 13 Gull (36 HP), no single round knocks either out (`test_west_road_wall_data_and_single_round_survival`).
- **Balance check (`tools/balance.sh --route=chapter3 --runs=500`):** With Wick Lv 15 and Gull Lv 14 (rested), casual wins 92% of first tries in 6 turns (down from 100% before adding `charges_the_weaker`, guard 4 and tuned plans), masher wins 18% (down from 70%) and planner wins 100% in 4 turns. With four companions, all three strategies win 100% in 4 to 6 turns.
- **One-time clear:** Winning sets `west_road_wall_won`, pays one-time XP (456 XP under live `BattleRules.reward`), and clears the pair permanently (no repeatable XP farming). Withdrawing or losing heals everyone (`handle_battle_end`) and leaves the wall gap available to retry or ignore.

### Post-Meeting Sandbox Spar (`spar_cairnram`) `[Built]`

- **Placement:** Unlocks as a zero-stakes practice bout at Ada's bowl (`bowl_others` in `game/story/harbour.dlg`) once `sparred_cairnram` is set.
- **Purpose:** Lets players who recruit Moss at Scene #12 immediately test Moss's moves (`lunge`, `hold_fast`, `bramble_rush`, `slate_charge`) in a safe bout before ending Chapter 3 at `#13 The kitchen door`.
- **Rules:** Standard `spar: true`, 0 XP, heals before and after, `Stop` enabled, reuses `spar_moss` enemy block with `"arena": "spar"` and default `spar_win` / `spar_loss` / `spar_stop` flow.
- **Balance check (`tools/balance.sh --route=sparring --only=spar_cairnram --runs=500`):** With Wick and Gull (rested), casual wins 100% in 4 turns, planner 100% in 4 turns, masher 78% in 5 turns. With four companions, all three strategies win 100% in 4 to 5 turns.

---

## 5. Fair Retry, Rewards and Minimal Engine Hooks

### Retry and Failure Guarantees

- **Zero soft-locks or attrition traps:** Every Chapter 3 encounter supports leaving/stopping mid-fight (`spar: true` or `withdraw: true`). Loss or withdrawal heals the full party (including resting friends) and returns Rook cleanly to the spot with immediate retry or walk-away options.
- **No save traps:** Follow the existing pattern in [harbour.gd](../../game/world/harbour.gd): autosave runs only after the post-battle dialogue concludes, never mid-transition.

### Reward Budget

| Path through Chapter 3 | Live cubic XP added | Exit Wick / Gull (from standard Ch2) | Exit Wick / Gull (from `paper_follow` floor) |
| --- | ---: | --- | --- |
| Skip all optional encounters | 0 XP | Lv 15 (67%) / Lv 14 (29%) | Lv 14 (89%) / Lv 13 (32%) |
| Win `spar_moss` only (`spar: true`, 0 XP) | 0 XP + Moss (Lv 14) | Lv 15 (67%) / Lv 14 (29%) | Lv 14 (89%) / Lv 13 (32%) |
| Win `west_road_wall` + `spar_moss` | +456 XP + Moss (Lv 14) | Lv 16 (27%) / Lv 15 (1%) | Lv 15 (54%) / Lv 14 (14%) |
| Full Ch1 + Ch2 wilds + both Ch3 encounters | +456 XP + Moss (Lv 14) | Lv 16 (96%) / Lv 15 (79%) | N/A |

- **No XP farming:** `spar_moss` and `spar_cairnram` pay 0 XP (`spar: true`); `west_road_wall` clears permanently on first win (`west_road_wall_won`).
- **If [progression.md](progression.md) (100 pts/level) is adopted later [Proposal]:** Grant Chapter 3's 300 required points across three non-combat case milestones (100 pts on completing both vet checks, 100 pts after Barney's visit and Grace's stitch identification, 100 pts on solving the tide gauge map), with `west_road_wall` and `spar_moss` paying 20 one-time optional points each (capped by the chapter ceiling of 22).

### Required Nonvisual Engine Hooks

1. **`game/autoload/game.gd` (`handle_battle_end`):** Currently, `spar: true` ignores `on_win`/`on_lose`/`on_leave` and jumps straight to `on_finish` or `spar_win`/`spar_stop`/`spar_loss`, without setting `battle_id + "_won"`. Update the `spar` branch to:
   - Set `state.set_flag(battle_id + "_won")` when `result == "won"`.
   - Check `{"won": "on_win", "left": "on_leave"}.get(result, "on_lose")` on `b` first; if that key exists, return it; otherwise preserve the existing `on_finish` / `spar_*` fallback so all Ada's bowl and quay bouts stay unchanged.
2. **`game/battle/battle_scene.gd:233` (only if `west_road_wall` is adopted):** Change `"%s blocks the way." % names[0]` to join multiple enemy names (`"%s block%s the way." % [" and ".join(names), "s" if names.size() == 1 else ""]`) so a two-foe non-opponent skirmish introduces both creatures cleanly.
3. **`game/world/encounters.gd:27` (only if `west_road_wall` uses overworld creature NPCs):** Allow non-wild creature encounters with no human `opponent` to hide their overworld NPC during the fight and restore it on loss/leave (matching `ring` and `wild_*`).

---

## 6. Balance and Test Targets

### Balance Route (`tools/balance/chapter3.json`) `[Proposal]`

[test_balance_routes.gd](../../game/tests/unit/test_balance_routes.gd) fails if any battle in `battles.json` is absent from `tools/balance/*.json`. Add `tools/balance/chapter3.json` with three paths starting from live Chapter 2 exit states:
1. **Minimal floor (`paper_follow`):** Wick Lv 14, Gull Lv 13 -> `west_road_wall` -> rest -> `spar_moss`.
2. **Standard two-friend route:** Wick Lv 15, Gull Lv 14 (with `behind_me` taught) -> `west_road_wall` -> rest -> `spar_moss`.
3. **Full four-friend route:** Wick Lv 16, Gull Lv 15, Crumb Lv 14, Brim Lv 14 -> `west_road_wall` -> rest -> `spar_moss`.

### Simulator Gates (`tools/balance.sh --route=chapter3`)

| Encounter | Casual (rested, first try) | Planner (first try) | Masher (rested) | Median turns | Notes |
| --- | --- | --- | --- | --- | --- |
| `spar_moss` | 75% to 90% | >= 95% | 45% to 75% | 4 to 6 | Masher should trail casual/planner so `Stamp Twice` -> `Slate Charge` rewards reading the telegraph, without dropping casual below 75%. |
| `west_road_wall` | 80% to 95% | >= 95% | 65% to 85% | 4 to 6 | Comfortable warm-up; no single round should KO healthy Lv 14 Wick or Lv 13 Gull from full HP. |
| `spar_cairnram` | >= 85% | >= 95% | >= 75% | 4 to 6 | Consistent with existing Ada's bowl spars in `tools/balance/sparring.json`. |

*(Run with both default 4-move loadouts and `--moves` swaps including `behind_me`, `swoop`, `shelter` and `drowse`. Vic's playtest outranks simulator output.)*

### Automated Test Targets

1. **Unit (`game/tests/unit/test_battle_rules.gd`):**
   - `stamp_twice` queues `slate_charge` for the next round, triggers Gull's `lookout` (+20%) while charging, and is cancelled by a guard break or sleep (and kept when `Alert`).
   - `Behind Me` and `Cover` redirect `slate_charge` off Gull onto Wick/Crumb at reduced damage.
   - `test_every_fight_names_real_things()` passes with `spar_moss` (and `west_road_wall` / `spar_cairnram` if adopted).
   - `Game.handle_battle_end()` on a `spar: true` battle with `on_win`/`on_lose`/`on_leave` sets `spar_moss_won`, heals the party, and routes each outcome to its own label while preserving existing `on_finish` / `spar_*` bouts.
2. **Unit (`game/tests/unit/test_balance_routes.gd` and `test_late_creatures.gd`):**
   - Every new battle ID is covered by `tools/balance/chapter3.json`.
   - `Creature.create("cairnram", 14)` owns all four moves (`lunge`, `hold_fast`, `bramble_rush`, `slate_charge`) and `own_name() == "Moss"`.
   - `TypeChart.met(cairnram, "weak", 3)` exposes `["Nature"]` only (hiding `Ice` until Chapter 5).
3. **Integration (`game/tests/integration/test_chapter_three_encounters.gd` [Proposal]):**
   - Passing Moss on the marsh bank completes Chapter 3 with all clues intact and zero fights run.
   - `spar_moss` loss and `Stop` both heal the party, leave `spar_moss_won` false, and permit an immediate rematch.
   - `spar_moss` win offers join/decline; declining keeps Moss available; accepting recruits Moss at Lv 14.
   - Accepting Moss with a full party of 4 places Moss in `resting`, sets `Game.choose_who_rests`, opens the newcomer swap flow, keeps Wick immovable, and round-trips cleanly through `SaveSystem`.
   - Barney's scene (`#8 Outside Greyhallow`) completes with zero battles triggered and no party change.
   - If `west_road_wall` is adopted: withdrawing/losing heals and allows retry; winning awards XP once and clears the encounter on reload.

---

## 7. Open Proposals for Vic

1. **Encounter count (decided, built):** Vic approved both optional encounters (`west_road_wall` and `spar_moss`) plus the Ada's bowl unlock (`spar_cairnram`). All three are now built and tested (`game/tests/integration/test_chapter_three_extras.gd`).
2. **Moss's level rule:** Keep `spar: true` (matches Wick's Lv 14 to 16, 0 XP, `Stop` button, auto-heal) or switch Moss to fixed Lv 15?
3. **Chapter 2 `paper_follow` XP quirk:** Confirm whether `paper_follow` in Chapter 2 should stay 0 XP or call `@reward marsh_driver` like `paper_papers` (affects the Lv 14 vs Lv 15 floor entering Chapter 3).
4. **Traits timing:** Keep Cairnram's proposed traits (`sure_footed`, `headlong`) deferred until the next traits pass, or add them alongside Moss's debut?
5. **Decided by Vic, 19 December:** the West Road wall stays open in later chapters until it is won. The Cairnram keeps its carrot at Ada's bowl. The reed in front of Wick at the start of the West Road fight is cleared.
