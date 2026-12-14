# Dusk | Battle bible

**Design draft for Vic • 13 December 2026 • Astra and Claude Opus 5.5**

[Interactive type chart and damage calculator](battle/matchups.html) · [Growth, moves and 28 trait concepts](battle/progression.md) · [Research and balance runs](battle/research.md) · [Roster](creature-roster.md)

**Recorded direction.** The [13 December rework](superpowers/specs/2026-12-13-dusk-battle-rework-design.md) records turn-based team battles, visible enemy plans, Rook as full-time support and open layout A with levels and flat type icons as Vic’s choices. Its remaining details are proposals. Use one future ruleset even when Wick is the only companion.

**Ownership.** The [combat rework](superpowers/specs/2026-12-13-dusk-battle-rework-design.md) governs rounds, guard, conditions, costs, combos, the screen, the six Chapter 1 encounters and their five starter kits. This bible governs the type chart and [progression](battle/progression.md), including rewards, later learnsets and traits. Sections 2 to 5 document existing behaviour or experiments. The rework takes precedence for future combat.

**Expansion direction.** Aim for at least eight types, 12 to 15 learnable moves per species, four equipped moves and four travelling companions. Let friends remember their whole repertoire. Pay for resolving encounters, including peaceful solutions. Make preparation, reading an opponent and protecting a friend as valuable as landing a hit.

This document distinguishes the **campaign** in the working tree based on 370cb6d, the isolated **Pike rehearsal**, and **proposals** for future builds. The earlier [Chapter 1 design, sections 7.4 and 7.5](superpowers/specs/2026-12-10-dusk-chapter-1-design.md) records Vic's decisions on Wick's permanent party place and multiplying dual types. No new rule here is approved simply by being documented.

## 1. A player's first six questions

| Question | Campaign today | Recommendation to test |
|---|---|---|
| Who travels? | Wick plus up to three others. One fights at a time. | Rook acts alongside up to two active companions. A single companion still gets Rook’s support. |
| What is strong? | Six types, one or two per creature. The move determines the attacking type. | Show exact damage, reveal weaknesses through Read or a hit. Preserve all 36 existing cells for the Chapter 1 baseline. |
| How do I level? | The finishing creature earns XP. Level thresholds are cubes. | 100 points per level, shared by all friends, with catch-up and one payment per encounter. |
| How do I learn? | Level moves arrive automatically. Only the latest four survive. | Permanent known moves from levels, lessons and story moments. Equip four freely between fights. |
| What about abilities? | There are no passive abilities in the campaign. | Call them traits. After baseline testing, try choices at recruitment, 20 and 30. Equip one. No random rolls. |
| Do I have to fight? | Some confrontations are required. The marsh gate and ring each have another solution. | Protect those alternatives. No mandatory grinding, optional recruits or combat-only evidence for a peaceful route. |

## 2. Campaign type chart

Read across from the **move** to the **defender**. A column gives the weaknesses of one defending type. Every number is a damage multiplier before affinity, stats and conditions. [Source](../game/battle/type_chart.gd)

| Move ↓ / Defender → | Tide | Ember | Stone | Gale | Wild | Gloom |
|---|---:|---:|---:|---:|---:|---:|
| Tide | 0.5 | 2 | 2 | 1 | 0.5 | 1 |
| Ember | 0.5 | 0.5 | 0.5 | 1 | 2 | 2 |
| Stone | 1 | 2 | 1 | 2 | 0.5 | 1 |
| Gale | 1 | 1 | 0.5 | 1 | 2 | 2 |
| Wild | 2 | 0.5 | 2 | 0.5 | 1 | 1 |
| Gloom | 1 | 0.5 | 1 | 2 | 1 | 2 |

| Defender | Weak to | Resists |
|---|---|---|
| Tide | Wild | Tide, Ember |
| Ember | Tide, Stone | Ember, Wild, Gloom |
| Stone | Tide, Wild | Ember, Gale |
| Gale | Stone, Gloom | Wild |
| Wild | Ember, Gale | Tide, Stone |
| Gloom | Ember, Gale, Gloom | Nothing |

Multiply both columns for dual types. Affinity adds a separate 1.25× once when the move matches either of the user's types. There are no type immunities. Pure status moves ignore the damage chart. A condition caused by a damaging move is rolled separately.

**Worked example.** Wick's Ember Flick into Drownbell gets 0.5× from Tide and 2× from Gloom, giving 1× before Wick's affinity. Lunge gets 2× from Tide and 1× from Gloom with no affinity. At levels 12 and 15, a clean Ember Flick deals 6 to 7 HP and Lunge deals 10 to 12 HP on hit. The stronger hit here is the off-type move.

### Every implemented species

The table includes unplaced species. It lists incoming damage only. Omitted types deal 1×. Derived from [species data](../game/data/species.json).

| Species | Types | 4× | 2× | 0.5× | 0.25× |
|---|---|---|---|---|---|
| Wick | Ember / Gloom | | Tide, Stone, Gale | Wild | |
| Tinclaw | Stone | | Tide, Wild | Ember, Gale | |
| Mourngull | Gale | | Stone, Gloom | Wild | |
| Haarmoth | Gale / Gloom | Gloom | Ember, Stone, Gale | Wild | |
| Drownbell | Tide / Gloom | | Gale, Wild, Gloom | Tide | |
| Kilnback | Ember / Stone | Tide | Stone | Gale, Gloom | Ember |
| Fenlure | Wild / Tide | | Gale, Wild | Stone | Tide |
| Cairnram | Wild / Stone | | Wild | Stone | |
| Thistlehop | Wild / Gale | | Ember, Gale, Gloom | Tide, Wild | |
| Bellfry | Gale / Stone | | Tide, Stone, Gloom | Ember, Gale | |
| Briarhound | Wild / Gloom | Ember, Gale | Gloom | Tide, Stone | |
| Sootmouse | Ember | | Tide, Stone | Ember, Wild, Gloom | |
| Cindermoor | Ember / Wild | | Gale | Wild, Gloom | |
| Steamussel | Tide / Ember | | Stone | Gloom | Ember |

### Expansion after the six-fight baseline

Vic wants at least eight types. Frost and Spark are the proposed additions. Eight types allow eight single profiles and 28 distinct pairs. The initial sketch had inconsistent attack and defence lists. Discard it. No new type name, matchup, icon or species reassignment is final.

- Freeze the existing six-by-six matrix and species typings through the first balance pass. The calculator's Gloom trial is an archived experiment, excluded from that pass.
- Author the 28 additional cells once, then derive weaknesses and resistances by reading columns. Check 64 single matchups and 224 incoming combinations against dual types. Verify cancellation, double weakness, affinity once and guard results with the combat owner before any existing cell changes.
- The current [22 moves](../game/data/moves.json) include 17 attacks but no damaging Gloom move. The rework proposes Black Flame for Wick. Test it against the unchanged chart before considering a Gloom revision. Do not count a status move as offensive type coverage.
- Keep the two Chapter 1 combinations. A new type does not require a new condition or combo. Check Frost and Spark coverage, learnsets and flat icons together once their names are settled.

## 3. Campaign turn contract

[Rules](../game/battle/battle_engine.gd) · [Enemy AI](../game/battle/battle_ai.gd) · [Scene](../game/battle/battle_scene.gd) · [Settlement](../game/autoload/game.gd) · [Party](../game/core/game_state_data.gd)

1. Start with the first available partner. Clear temporary stages. Keep current HP and conditions. The player picks a move, a legal replacement or a wild-only action. An invalid choice does nothing.
2. Leaving a wild fight ends it immediately. Forced replacement after a faint costs no turn. Otherwise the opponent selects its move before seeing a switch. Voluntary switching consumes the action and the incoming friend takes the attack. Reset the outgoing friend's stages. Status stays.
3. For two moves compare adjusted Speed. A seeded coin flip breaks ties. Order is fixed for that turn. A failed friendship attempt allows the opponent to act. A success ends the encounter.
4. Check sleep or fear, roll accuracy for foe-targeted actions, apply damage and then the secondary effect if the target survived. A knockout skips even a self-boost attached to that hit. Stat effects apply on every eligible hit. Only status effects read a chance field.
5. Check victory or forced replacement after each action. With no pending replacement or result, tick end effects for active fighters, player then enemy. A double burn knockout currently checks the enemy faint first. Add a regression test and specify the outcome before changing rewards.
6. Resolve events in order. The engine has already advanced when the scene plays them. Use the event's HP and status snapshot. Clear stages on settlement. Loss fully restores the travelling and resting creatures and permits retry. The follow-up dialogue precedes the overworld save.

**Opponent decisions.** The AI estimates power × type × affinity × accuracy, retaining the first highest score. With a healthy-status target it has a 30% chance of choosing uniformly from status moves when available. This includes self buffs. It ignores the actual attacking and defending stats, damage rolls, buff ceilings and status penalties. Improve the score using the same preview as the player, reject useless actions and keep a simple tutorial policy. Never read the player's queued move.

### Stats and damage

[Creature formulas](../game/battle/creature.gd). Use **Resolve** for the special defence stat `res` to match the original design. Physical uses Attack against Defence. Focus moves use Focus against Resolve. HP is never staged.

```text
L = level
maxHP = floor(2 × baseHP × L / 100) + L + 10
other = floor(2 × baseStat × L / 100) + 5
stage = clamp(stage, -6, 6)
factor = (2 + stage) / 2 if stage >= 0, otherwise 2 / (2 - stage)
adjusted = floor(other × factor)
A = adjusted attacking stat
D = max(1, adjusted defending stat)
base = floor(floor(floor(2 × L / 5 + 2) × power × A / D) / 50) + 2
damage = max(1, floor(base × affinity × type × random(0.85, 1) × penalties))
```

Roll once for each hit. No critical hits, equipment, individual stat rolls, move-use limits, stamina or innate abilities in this engine. A +1 stage gives 1.5×, a +2 doubles and a −1 gives two thirds. Final integer damage can mask small changes at low levels.

| Condition | Campaign effect | Timer |
|---|---|---|
| Burned | User's physical damage halves. Lose max(1, floor(maxHP / 16)) HP at turn end. | Until healed. First tick can be on application. |
| Soaked | User's Ember damage halves. | Three active end ticks including application when applicable. |
| Shaken | 25% chance to lose a move attempt. | Two to four attempted moves. |
| Asleep | Lose the move attempt, including the one on which the creature wakes. | One to three attempted moves. |

Only one condition can occupy the slot. A second fails, even if different. A damaging move still deals its hit. Switching pauses the benched creature's timers. A full heal clears conditions and stages.

## 4. Campaign progress and friendships

Wick starts at level 12 with 1,728 XP and all four current moves. For level L the threshold is L³ and the next level costs 3L² + 3L + 1. The current ceiling is 100. Gain as many levels as the award crosses, adding the max HP increase to current HP. Four moves can be equipped. A fifth learned move currently removes the oldest. No current learnset reaches five. There is no manual relearning or passive selection.

A win pays floor(yield × enemy level / 7) to the active finisher, tripled after flooring for a non-wild encounter. A scripted peaceful reward pays the first standing friend once. [Encounters](../game/data/battles.json) · [Dialogue reward](../game/dialogue/dlg_runner.gd) · [Marsh](../game/story/marsh.dlg) · [Cannery](../game/story/cannery.dlg)

| Encounter | Opponent | XP today | Resolution |
|---|---|---:|---|
| Quay | Tinclaw 8 | 204 | Tutorial. Gull joins separately at 10. |
| Marsh | Tinclaw 10 | 85 | Optional. Offer food. |
| Marsh | Haarmoth 10 | 97 | Optional. Sit still. |
| Ferris | Haarmoth 13 | 378 | Fight or resolve through dialogue. |
| Pike | Mourngull 11 | 273 | Story fight. Full recovery afterwards. |
| Ring | Drownbell 15 | 705 | Fight or use the scarf after noticing the mitten and pulley. |

Wild XP above is for victory. Friendship and leaving currently give zero. A wild creature joins at half HP or lower with the correct action if nobody of that species is travelling or resting. The new companion starts healthy at encounter level. A full party sends it to rest and allows an exchange. Wick travels permanently but can switch out. A story rescue should remain possible independently of party capacity and willingness to recruit.

The four story outcomes total **1,560 XP**. If Wick receives all four, she finishes at 3,288 XP, level 14, 87 short of 15. Simply appending Black Flame at 15 would miss the tutorial and erase Ember Flick on learning. If approved, give it to Wick at the start of the rework and keep Hold Fast in her library. Implement permanent learning before expanding kits.

**Proposed progression.** See [the chapter budgets and migration plan](battle/progression.md). Wick would finish Chapter 1 at 15 and the story near 38. Shared rewards and catch-up support defensive play. Try one equipped trait with choices on joining and at 20 and 30 after combat balance. Level moves, reusable lessons and story moves enter a permanent library. An unlock never interrupts a grief scene. No evolution required.

## 5. Paired battles in rehearsal

The [Pike prototype](../game/tools/battle_draft/rules.gd) is a standalone experiment. It has a fixed Wick 13 and Gull 12 against Mourngull 12 and Tinclaw 11. Both enemies start with four guard and 1.72× normal HP rounded to the nearest integer. The rehearsal hardcodes kits. Wick has Black Flame and Gull has Squall. Both are absent from the current campaign. **Do not use that win rate to approve a campaign encounter.**

| System | Pike rehearsal |
|---|---|
| Order | Enemies show plans. Choose one action each for Rook and the two friends in any order, then surviving plans resolve. Speed does not order these actions. |
| Effort | Shared pool starts at 1, caps at 5 and recovers 1 each later round. Ember Flick, Lunge, Peck and Gust each build 1. Black Flame costs 3. |
| Rook | Read marks a weakness, Steady bolsters a friend, Step in redirects danger, Patch up heals or revives with two supplies, Confront uses evidence to disrupt Pike. |
| Damage | Use the same base stats and 1.25× affinity. Convert combined type to 0.6×, 1× or 1.5×. No random damage or accuracy rolls. Round final damage to nearest, minimum 1. Enemy guard multiplies by 0.65 while intact and 1.5 while open. |
| Breaking guard | Effective attacks wear guard, as can a mark or combo. At zero, cancel the plan, clear charge and brace, and open through the end of the next round. The hit that breaks guard still meets the old guard. |
| Conditions | A new condition replaces the old. Burned ticks for 7% rounded, minimum 1, over three rounds. Soaked halves outgoing Ember for three. Shaken multiplies outgoing damage by 0.65 for two. Asleep cancels a plan and lasts one round unless hit. |
| Combos | Gale into Burned creates Flare. Wild into Asleep creates Pounce. Each multiplies that hit by 2.2 and consumes the setup. Any damaging hit wakes a sleeper. |

## 6. Handoff to team combat

Use the [current combat specification](superpowers/specs/2026-12-13-dusk-battle-rework-design.md) for implementation. In particular, use its stop and Alert rules, waking, protection, Speed, evidence checks and starter kits. The rehearsal above is historical. Wick’s starting Black Flame and Pike’s additional Tinclaw still await Vic’s decision.

**First balance pass.** Use current levels, existing types, the combat spec’s test kits and no traits. Preserve all 14 species and 22 existing move records when migrating data. Compare the [baseline runs](battle/research.md) only with equivalent parties and routes.

**Settlement proposal.** One payment per resolution ID, regardless of enemy count. Calculate from a single pre-recruitment snapshot. Store the paid ID with party and story changes. Compare peaceful routes with victories. A loss, leave or preview never marks an encounter paid. Use [the proposed migration](battle/progression.md#save-migration-from-version-2-to-3) only after approval.

**Later balance passes.** Test expanded move libraries, new type matchups and traits separately. Verify every triggered trait in the forecast and confirm it cannot bypass Alert. Run the same routes with and without optional companions. Record first attempts, turns, recovery use and unused moves.
