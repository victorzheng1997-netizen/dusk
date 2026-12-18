# Chapter 3: The Missing | Encounter Plan

**Playable version.** Moss uses the existing marsh gate arena after Grace leaves the gauge. Two stamps warn of Slate Charge. Winning unlocks a permanent invitation on the bank. Stopping, losing and walking past all leave the route home open. The player may return after the chapter ends. Run `tools/balance.sh --route=chapter3 --quick --runs=300` for the two party setups. The other encounters below remain proposals.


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

### Signature Mechanic: Two-Beat Telegraphed Slate Charge `[Proposal]`

Cairnram's base ATK (82) is the highest of any creature met so far, and `slate_charge` (Rock, Physical, Power 70, STAB 1.25x) hits Gull and Brim for 1.5x weakness damage. Firing `slate_charge` cold on one round risks sudden one-shots; telegraphing it across two beats turns the spar into a memorable tactical conversation that directly matches the rehearsal line (*"The Cairnram backs up, stamps twice and waits for Wick to do the same"*).

**Proposed enemy wind-up move (`game/data/moves.json`):**

```json
"stamp_twice": {
  "id": "stamp_twice",
  "name": "Stamp Twice",
  "type": "Rock",
  "category": "status",
  "power": 0,
  "then": "slate_charge",
  "plan": "stamps twice, readying Slate Charge"
}
```

*(Uses the exact existing `"then"` wind-up pipeline from `climb` -> `dive` and `deep_breath` -> `toll` in [battle_rules.gd](../../game/battle/battle_rules.gd) and [battle_plans.gd](../../game/battle/battle_plans.gd). Automatically triggers Wick's `"windup"` bark `"It's winding up. Brace."` and Gull's `lookout` trait for +20% damage while charging.)*

**Player counterplay on the Slate Charge turn (all viable with Wick + Gull alone):**
1. **Break guard (`guard: 4`)** with Nature hits (`lunge`, `peck`) plus `Study` mark to cancel `slate_charge` outright (unless Moss is `Alert` from the previous round).
2. **Put Moss to sleep** (`mourning_cry` or Brim's `drowse`) to cancel the charge.
3. **Intercept with Wick:** `behind_me` (Cover + Braced, cost 1) redirects Gull's lethal Rock hit onto neutral-DEF Wick at half damage (about 7 to 9 HP), or Rook's `Cover` redirects onto Wick or Crumb.
4. **Brace or Switch:** Crumb's `shelter` (team Braced), Wick's `hold_fast`, or switching Gull/Brim out to Wick/Crumb/a reserve friend before impact.
5. **Weaken:** `low_growl` (`Shaken`, -35% damage) drops `slate_charge` on Gull from ~82% to ~52% HP.

### Proposed `battles.json` Entry `[Proposal]`

```json
"spar_moss": {
  "enemies": [
    {
      "species": "cairnram",
      "health": 1.55,
      "might": 0.72,
      "guard": 4,
      "acts": 1,
      "plans": {
        "lunge": 4,
        "bramble_rush": 2,
        "stamp_twice": 3,
        "hold_fast": 1
      }
    }
  ],
  "spar": true,
  "arena": "marsh_bank",
  "on_win": "moss_spar_win",
  "on_lose": "moss_spar_stop",
  "on_leave": "moss_spar_stop"
}
```

**Why these exact multipliers (verified against `BattleRules.create()`):**
- With `spar: true`, Moss automatically matches Wick's level (14, 15 or 16) and, when outnumbered 2v1, receives `SPAR_HEALTH` (1.45x) and `SPAR_MIGHT` (1.3x).
- **Effective 2v1 stats at Lv 15:** `HP = 106`, `effective might = 0.936`, `guard = 4`, `acts = 1`.
- **Effective 1v1 stats (Wick solo edge case at Lv 15):** `HP = 73`, `effective might = 0.72` (survivable without soft-locking).
- **Incoming damage at Lv 15 (Wick 41 HP / Gull Lv 14 38 HP / Crumb Lv 14 40 HP / Brim Lv 14 40 HP):**
  - `lunge`: Wick 13 (32%), Gull 10 (26%), Crumb 18 (45%), Brim 8 (20%).
  - `bramble_rush`: Wick 15 (37%), Gull 11 (29%), Crumb 21 (52%), Brim 10 (25%).
  - `slate_charge`: Wick 18 (44%; braced 9), **Gull 33 (87%; braced 16; shaken 21)**, Crumb 16 (40%), Brim 28 (70%; braced 14). Threatening enough to demand a response without full-HP instant KO.
- **Outgoing damage at Lv 15 into Moss (106 HP):** Wick `lunge` 12 (open 18), `black_flame` open 28; Gull `peck` 8 (lookout 9, open 11). Typical fight length: **4 to 6 rounds** with 1 to 2 guard breaks.
- **Alternative if Vic rejects level-scaling on Moss [Proposal]:** Remove `"spar": true` scaling by giving Moss a fixed `"level": 15`, `"health": 2.1` (99 HP), `"might": 0.95`, `"withdraw": true`, no `"opponent"` (avoids `CROWD_*` bloat). Tradeoff: fixed Lv 15 requires separate heal-on-start/end wiring and loses the `Stop` tab wording unless `spar` rules are decoupled from level-matching.

### Outcome Flow, Recruitment and Full-Party Handling

- **Win (`moss_spar_win`):** Sets `spar_moss_won` and `sparred_cairnram`. Heals everyone. Opens the voluntary join choice:
  - *Invite Moss along* -> `@befriend cairnram 14` (joins at **Lv 14**, matching Gull/Crumb/Brim and knowing all four live moves: `lunge`, `hold_fast`, `bramble_rush`, `slate_charge`). Sets `moss_joined` (or `cairnram_befriended`).
  - *Say goodbye* -> Moss stays on the bank (`moss_declined`), leaving the player free to invite Moss on a return visit before closing the chapter, or spar again.
- **Full party (`party.size() >= 4`):** `Harbour._on_befriend()` calls `Game.state.welcome(c)`, placing Moss in `resting` (at Ada's) and setting `Game.choose_who_rests = true` so `pause_menu.open_newcomer()` asks who should rest as soon as the dialogue closes. Wick remains locked in slot 0.
- **Loss or Stop (`moss_spar_stop`):** Heals everyone immediately; Moss stays on the bank with two choices: *Try again* (re-enters `spar_moss`) or *Head home* (moves on to `#13 The kitchen door` with zero clue penalty).

### Data Checklist for Moss (`cairnram`)

Audit of live files shows `cairnram` already has species stats, learnset, battle foley, battle sprites (`game/art/world/battle/cairnram/`) and world sprites (`game/art/world/chars/cairnram/`), but still needs:
1. **`game/data/speakers.json`:** Add `"cairnram": {"name": "Moss", "portrait_dir": "res://art/portraits/cairnram"}` so `Creature.own_name()` displays **Moss** instead of `Cairnram`.
2. **`game/data/species.json`:** Optionally add `"favour": "slate_charge"` (explicit Whistle move when resting at Ada's; already falls back to highest-power move) and later `"traits": ["sure_footed", "headlong"]` once those two traits are added to `traits.json` and `battle_rules.gd`.
3. **`game/core/field_guide.gd`:** Add `cairnram` entries to `HABITAT`, `TRAITS`, `FRIEND`, `HOMES`, `SIGHTINGS` and add `stamp_twice` to `MOVE_NOTES`.
4. **`game/audio/battle_foley.gd`:** Map `stamp_twice` to an existing heavy stomp/charge cue.
5. **Art handoff note (out of scope here):** `game/art/busts/cairnram_neutral.png` does not exist yet (required by `test_sparring.gd` style checks if Moss appears in portrait/guide UI).

---

## 4. Optional Encounter 2 and Sandbox Spar `[Proposals]`

### Encounter 2: West Road Wall Skirmish (`west_road_wall`) `[Proposal]`

- **Placement:** An opt-in gap in the dry-stone wall on the west road between the quay and the vet frontage, well clear of the practice door and Grace's waiting spot. Available during free walking from `#4 The kennel office` onward. Always presents an explicit opt-out (*Leave them be*).
- **Species (100% live assets, non-roster):** **Bellfry** (Lv 15, Wind / Rock, weak Water/Dark, resists Wind) + **Cindermoor** (Lv 15, Fire / Nature, weak Water/Wind, resists Nature). Both fit the west road's slate eaves and stone wall gaps per [field_guide.gd](../../game/core/field_guide.gd). Neither is recruitable.
- **Mechanical purpose:**
  - Foreshadows Moss's telegraphing earlier in the chapter via Bellfry's `climb` -> `dive` two-turn wind-up (rewarding Gull's `lookout`, guard breaks and `behind_me` / `Cover`).
  - Rewards `swoop` (unbraces Cindermoor's `smouldercoat`), Wick's `black_flame` (+1 guard on Dark-weak Bellfry) and Wind hits into Cindermoor.
  - Gives players who skipped Chapter 2's `marsh_driver` XP (including the `paper_follow` path) an optional catch-up bout before leaving Greyhallow.

```json
"west_road_wall": {
  "enemies": [
    {
      "species": "bellfry",
      "level": 15,
      "health": 1.45,
      "might": 0.95,
      "guard": 3,
      "plans": {"gust": 4, "climb": 3, "echo_chamber": 3}
    },
    {
      "species": "cindermoor",
      "level": 15,
      "health": 1.4,
      "might": 0.95,
      "guard": 3,
      "plans": {"ember_flick": 4, "smouldercoat": 3, "bramble_rush": 3}
    }
  ],
  "withdraw": true,
  "arena": "west_road",
  "on_win": "west_road_wall_win",
  "on_lose": "west_road_wall_retry",
  "on_leave": "west_road_wall_retry"
}
```

- **Verified Lv 15 tuning:** Bellfry 57 HP, Cindermoor 62 HP. `dive` hits Wick for 23 (56%; braced 11) and Gull for 18 (47%; braced 9); `echo_chamber` hits Gull for 12 (32%, Exposed); `ember_flick` hits Wick for 5 (resisted) and Gull for 8; `bramble_rush` hits Wick for 11 and Gull for 8.
- **One-time clear:** Winning sets `west_road_wall_won`, pays one-time XP (456 XP under live `BattleRules.reward`), and clears the pair for the rest of Chapter 3 (no repeatable XP farming). Withdrawing or losing heals everyone (`handle_battle_end`) and leaves the nook available to retry or ignore.

### Post-Meeting Sandbox Spar (`spar_cairnram`) `[Proposal]`

- **Placement:** Unlocks as a zero-stakes practice bout at Ada's bowl (or quay practice slate) once `sparred_cairnram` is set.
- **Purpose:** Lets players who recruit Moss at Scene #12 immediately test Moss's moves (`lunge`, `hold_fast`, `bramble_rush`, `slate_charge`) in a safe bout before ending Chapter 3 at `#13 The kitchen door`.
- **Rules:** Standard `spar: true`, 0 XP, heals before and after, `Stop` enabled, reuses `spar_moss` enemy block with `"arena": "spar"` and default `spar_win` / `spar_loss` / `spar_stop` flow.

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

1. **Encounter count:** Keep **2 optional encounters** (`spar_moss` + `west_road_wall`) plus the post-meeting Ada's bowl unlock, or trim Chapter 3 to **1 optional encounter** (`spar_moss` only)?
2. **Moss's telegraph:** Approve adding enemy-only `stamp_twice` (`"then": "slate_charge"`) so Slate Charge is a two-beat wind-up matching the rehearsal staging?
3. **Moss's level rule:** Keep `spar: true` (matches Wick's Lv 14 to 16, 0 XP, `Stop` button, auto-heal) or switch Moss to fixed Lv 15?
4. **Chapter 2 `paper_follow` XP quirk:** Confirm whether `paper_follow` in Chapter 2 should stay 0 XP or call `@reward marsh_driver` like `paper_papers` (affects the Lv 14 vs Lv 15 floor entering Chapter 3).
5. **Traits timing:** Keep Cairnram's proposed traits (`sure_footed`, `headlong`) deferred until the next traits pass, or add them alongside Moss's debut?
