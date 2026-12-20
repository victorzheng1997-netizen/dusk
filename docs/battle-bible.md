# Dusk | Battle bible

**Design draft for Vic • 13 December 2026 • Astra and Claude Opus 5.5**

[Weaknesses](battle/weaknesses.md) · [Damage calculator](battle/matchups.html) · [Growth, moves and 28 trait concepts](battle/progression.md) · [Research and test plan](battle/research.md) · [Roster](creature-roster.md)

**Current build.** The [team battle design](superpowers/specs/2026-12-13-dusk-battle-rework-design.md) is playable. Use [battle rules](../game/battle/battle_rules.gd), [enemy plans](../game/battle/battle_plans.gd) and [encounters](../game/data/battles.json) for current tuning.

**Eight types, no chart.** Every creature lists its own [weaknesses](battle/weaknesses.md). Study introduces Electric in Chapter 4 and Ice in Chapter 5. Their first creatures and attacks remain future content.

**Expansion direction.** Aim for 12 to 15 learnable moves per species, four equipped moves and four travelling companions. Let friends remember their whole repertoire. Pay for resolving encounters, including peaceful solutions. Make preparation, reading an opponent and protecting a friend as valuable as landing a hit.

## 1. A player's first six questions

| Question | Campaign today | Recommendation to test |
|---|---|---|
| Who travels? | Wick plus up to three others. Up to two fight alongside Rook. | Keep solo encounters viable. |
| What is strong? | Each creature has two or three weaknesses and one resistance. The move determines the attacking type. | Keep Study useful as new types appear. Keep the original six visible in Chapter 1. |
| How do I level? | All travelling friends earn XP. Level thresholds are cubes. | 100 points per level, shared by all friends, with catch-up and one payment per encounter. |
| How do I learn? | Nothing is forgotten. Four go into a fight, changed freely on the Party page. | Add lessons and story moments as ways to learn. |
| What about abilities? | There are no passive abilities in the campaign. | Call them traits. After baseline testing, try choices at recruitment, 20 and 30. Equip one. No random rolls. |
| Do I have to fight? | Some confrontations are required. The marsh gate and office steps each have another solution. | Protect those alternatives. No mandatory grinding, optional recruits or combat-only evidence for a peaceful route. |

## 2. Weaknesses

Each creature's weaknesses are picked by hand and shown on its health bar once found. A weakness does 1.5 times the damage, a resisted hit 0.6 times and anything else is ordinary. A move of the attacker's own type earns 1.25 times once. Status moves skip damage. [Why each was picked, and how to add one](battle/weaknesses.md).

**Worked example.** Drownbell is weak to Nature, Wind and Electric and resists Water. Wick's Lunge is Nature, so it does 1.5 times the damage and takes one guard. Ember Flick does ordinary damage with Wick's 1.25 times for Fire and takes no guard.

| Species | Types | Weak to | Resists |
|---|---|---|---|
| Wick | Fire / Dark | Water, Wind | Fire |
| Tinclaw | Rock | Water, Nature | Fire |
| Drownbell | Water / Dark | Nature, Wind, Electric | Water |
| Haarmoth | Wind / Dark | Fire, Wind, Rock | Nature |
| Greywing | Wind | Rock, Electric | Nature |
| Kilnback | Fire / Rock | Water, Ice | Fire |
| Fenlure | Nature / Water | Electric, Wind | Water |
| Cairnram | Nature / Rock | Ice, Nature | Rock |
| Thistlehop | Nature / Wind | Fire, Wind, Ice | Nature |
| Bellfry | Wind / Rock | Water, Dark | Wind |
| Briarhound | Nature / Dark | Fire, Ice | Water |
| Sootmouse | Fire | Water, Rock | Fire |
| Cindermoor | Fire / Nature | Water, Wind | Nature |
| Steamussel | Water / Fire | Rock, Electric | Fire |

## 3. Team battles

Enemies show plans. Rook and up to two companions act in any order before the surviving plans resolve. Shared effort normally starts at one and caps at five. See [moves](../game/data/moves.json) for costs and gains. Wick learns Black Flame at 11 and Behind Me in Pike's scene, from the story rather than a level (`"taught"` in `species.json`, `@learn` in the script). Greywing learns Squall at 10. Crumb learns Shelter at 11 and Pry at 13, Brim Downdraft at 11 and Drowse at 13. [Pike](../game/data/battles.json) fields Bellfry and Tinclaw.

- **Study** reveals weaknesses and marks the next hit for one extra guard. **Encourage** strengthens the next attack and clears Weakened. **Cover** redirects hits meant for a partner. Braced takes precedence over Cover's reduction and ends with the round. Patch up can revive. Confront uses evidence. **Two Taps** is Rook and Wick's own: from round two, once a fight and free, it ends Wick's condition and lets her act again this round.
- **Wick's voice.** She says at most two short lines a fight over her own head, from `data/wick_lines.json` or a fight's own remarks, so she notices wind-ups and weaknesses the way a partner would.
- **Guard** usually starts at three, or five for the two lone bosses. Intact guard does not reduce damage. A weakness takes one guard, plus any effective move bonus. Mark and combo each add one. Breaking guard clears Braced and opens the enemy to 1.5× damage on subsequent hits through the following round.
- **Control** costs an enemy one planned action per successful break or sleep. A damaging hit wakes a sleeper and restores the sleep-cancelled action. A stopped enemy gets Alert next round, preventing another stop.
- **Conditions** share one slot for Burned, Soaked, Weakened or Asleep. Exposed and Braced are separate. Wind into Burned triggers Flare and Nature into Asleep triggers Pounce. Both deal 1.8× and consume the setup.

### Damage

Use [creature stats](../game/battle/creature.gd). Physical moves compare Attack to Defence. Elemental moves (`"category": "focus"` in `moves.json`) compare Elemental attack to Elemental defence (`foc` and `res`). Players see these names on the Party page card and in move notes. Each level raises every stat by the species formula, and the line after "reaches level" says what went up. Growth is fixed (Vic, 15 December). Speed affects damage, not action order. A slower attacker deals 0.85×. Soaked makes the user slower than a dry opponent and halves outgoing Fire damage. Two soaked creatures skip the speed penalty.

```text
maxHP = floor(2 × baseHP × level / 100) + level + 10
other = floor(2 × baseStat × level / 100) + 5
base = floor(floor(2 × level / 5 + 2) × power × attack / max(1, defence) / 50) + 2
damage = max(1, round(base × type band × affinity × other applicable modifiers))
```

## 4. Rewards and growth

[Victory and friendship](../game/battle/battle_scene.gd) pay every [travelling friend](../game/core/game_state_data.gd) the largest individual enemy award. Each enemy is worth floor(yield × level / 7), tripled after flooring outside wild encounters. [Peaceful rewards](../game/dialogue/dlg_runner.gd) use the same encounter calculation. Friends resting at Ada's earn the same XP. Each wild encounter pays once, whether won or befriended. The quay stall offers six permanent lessons alongside lunch. Chapter 7 shifts some of the challenge for larger parties from incoming damage to enemy health.

Wick starts at 12. Level thresholds are cubic up to 100. A fifth move waits until the player [brings it](superpowers/specs/2026-12-14-dusk-choose-your-moves-design.md). The [progression proposal](battle/progression.md) adds 100 points per level and catch-up for all friends. Target level 38 near the ending.

**Settlement proposal.** One payment per resolution ID, regardless of enemy count. Calculate from a single pre-recruitment snapshot. Store the paid ID with party and story changes. Compare peaceful routes with victories. A loss, leave or preview never marks an encounter paid. Use [the proposed migration](battle/progression.md#save-migration-from-version-2-to-3) only after approval.

**Later balance passes.** Test expanded move libraries, new type matchups and traits separately. Verify every triggered trait in the forecast and confirm it cannot bypass Alert. Run the same routes with and without optional companions. Record first attempts, turns, recovery use and unused moves.
