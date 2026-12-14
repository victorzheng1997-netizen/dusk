# Dusk | Battle bible

**Design draft for Vic • 13 December 2026 • Astra and Claude Opus 5.5**

[Interactive type chart and damage calculator](battle/matchups.html) · [Growth, moves and 28 trait concepts](battle/progression.md) · [Research and test plan](battle/research.md) · [Roster](creature-roster.md)

**Current build.** The [team battle design](superpowers/specs/2026-12-13-dusk-battle-rework-design.md) is playable. Use [battle rules](../game/battle/battle_rules.gd), [enemy plans](../game/battle/battle_plans.gd) and [encounters](../game/data/battles.json) for current tuning.

**Eight types are live.** The [Ice and Electric chart](battle/ice-electric.md) preserves the original 36 matchups. Study introduces Electric in Chapter 4 and Ice in Chapter 5. Their first creatures and attacks remain future content.

**Expansion direction.** Aim for 12 to 15 learnable moves per species, four equipped moves and four travelling companions. Let friends remember their whole repertoire. Pay for resolving encounters, including peaceful solutions. Make preparation, reading an opponent and protecting a friend as valuable as landing a hit.

## 1. A player's first six questions

| Question | Campaign today | Recommendation to test |
|---|---|---|
| Who travels? | Wick plus up to three others. Up to two fight alongside Rook. | Keep solo encounters viable. |
| What is strong? | Eight types, one or two per creature. The move determines the attacking type. | Keep Study useful as new types appear. Keep the original six visible in Chapter 1. |
| How do I level? | All travelling friends earn XP. Level thresholds are cubes. | 100 points per level, shared by all friends, with catch-up and one payment per encounter. |
| How do I learn? | Level moves arrive automatically. Only the latest four survive. | Permanent known moves from levels, lessons and story moments. Equip four freely between fights. |
| What about abilities? | There are no passive abilities in the campaign. | Call them traits. After baseline testing, try choices at recruitment, 20 and 30. Equip one. No random rolls. |
| Do I have to fight? | Some confrontations are required. The marsh gate and ring each have another solution. | Protect those alternatives. No mandatory grinding, optional recruits or combat-only evidence for a peaceful route. |

## 2. Campaign type chart

Read across from the **move** to the **defender**. A column gives the weaknesses of one defending type. These raw values determine damage bands and guard wear. [Source](../game/battle/type_chart.gd)

| Move ↓ / Defender → | Water | Fire | Rock | Wind | Nature | Dark | Ice | Electric |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Water | 0.5 | 2 | 2 | 1 | 0.5 | 1 | 2 | 1 |
| Fire | 0.5 | 0.5 | 0.5 | 1 | 2 | 2 | 2 | 1 |
| Rock | 1 | 2 | 1 | 2 | 0.5 | 1 | 1 | 2 |
| Wind | 1 | 1 | 0.5 | 1 | 2 | 2 | 1 | 0.5 |
| Nature | 2 | 0.5 | 2 | 0.5 | 1 | 1 | 0.5 | 1 |
| Dark | 1 | 0.5 | 1 | 2 | 1 | 2 | 1 | 2 |
| Ice | 0.5 | 0.5 | 2 | 1 | 2 | 1 | 0.5 | 1 |
| Electric | 2 | 1 | 0.5 | 2 | 1 | 0.5 | 1 | 0.5 |

See the [defensive summary](battle/ice-electric.md#how-to-read-the-chart) for weaknesses and resistances.

Multiply the two entries for a dual defender. Below 1 gives 0.6× damage, exactly 1 gives normal damage and above 1 gives 1.5×. A matching move earns 1.25× affinity once. Status moves skip damage.

**Worked example.** Wick's Ember Flick into Drownbell gets 0.5× from Water and 2× from Dark. They cancel, so Wick gets affinity and takes no guard from type advantage. Lunge is Nature and gets 2× against Water and 1× against Dark. It deals 1.5× damage without affinity and takes one guard.

### Every implemented species

The table includes unplaced species. It lists raw incoming matchups. Omitted types are neutral. Derived from [species data](../game/data/species.json).

| Species | Types | 4× | 2× | 0.5× | 0.25× |
|---|---|---|---|---|---|
| Wick | Fire / Dark |  | Water, Rock, Wind | Nature, Ice, Electric |  |
| Tinclaw | Rock |  | Water, Nature, Ice | Fire, Wind, Electric |  |
| Mourngull | Wind |  | Rock, Dark, Electric | Nature |  |
| Haarmoth | Wind / Dark | Dark | Fire, Rock, Wind | Nature |  |
| Drownbell | Water / Dark |  | Wind, Nature, Dark | Water, Ice |  |
| Kilnback | Fire / Rock | Water | Rock | Wind, Dark, Electric | Fire |
| Fenlure | Nature / Water |  | Wind, Nature, Electric | Rock | Water |
| Cairnram | Nature / Rock | Ice | Nature | Rock, Electric |  |
| Thistlehop | Nature / Wind |  | Fire, Wind, Dark, Ice, Electric | Water, Nature |  |
| Bellfry | Wind / Rock |  | Water, Rock, Dark, Ice | Fire, Wind |  |
| Briarhound | Nature / Dark | Fire, Wind | Dark, Ice | Water, Rock, Electric |  |
| Sootmouse | Fire |  | Water, Rock | Fire, Nature, Dark, Ice |  |
| Cindermoor | Fire / Nature |  | Wind | Nature, Dark |  |
| Steamussel | Water / Fire |  | Rock, Electric | Dark | Fire, Ice |

## 3. Team battles

Enemies show plans. Rook and up to two companions act in any order before the surviving plans resolve. Shared effort normally starts at one and caps at five. See [moves](../game/data/moves.json) for costs and gains. Wick learns Black Flame at 11 and Mourngull learns Squall at 10. [Pike](../game/data/battles.json) fields Mourngull and Tinclaw.

- **Study** reveals weaknesses and marks the next hit for one extra guard. **Encourage** strengthens the next attack and clears Weakened. **Cover** redirects hits meant for a partner. Braced takes precedence over Cover's reduction and ends with the round. Patch up can revive. Confront uses evidence.
- **Guard** usually starts at three, or five for the two lone bosses. Intact guard does not reduce damage. A raw 2× takes one guard and 4× takes two, plus any effective move bonus. Mark and combo each add one. Breaking guard clears Braced and opens the enemy to 1.5× damage on subsequent hits through the following round.
- **Control** costs an enemy one planned action per successful break or sleep. A damaging hit wakes a sleeper and restores the sleep-cancelled action. A stopped enemy gets Alert next round, preventing another stop.
- **Conditions** share one slot for Burned, Soaked, Weakened or Asleep. Exposed and Braced are separate. Wind into Burned triggers Flare and Nature into Asleep triggers Pounce. Both deal 1.8× and consume the setup.

### Damage

Use [creature stats](../game/battle/creature.gd). Physical compares Attack to Defence and focus compares Focus to Resolve. Speed affects damage, not action order. A slower attacker deals 0.85×. Soaked makes the user slower than a dry opponent and halves outgoing Fire damage. Two soaked creatures skip the speed penalty.

```text
maxHP = floor(2 × baseHP × level / 100) + level + 10
other = floor(2 × baseStat × level / 100) + 5
base = floor(floor(2 × level / 5 + 2) × power × attack / max(1, defence) / 50) + 2
damage = max(1, round(base × type band × affinity × other applicable modifiers))
```

## 4. Rewards and growth

[Victory and friendship](../game/battle/battle_scene.gd) pay every [travelling friend](../game/core/game_state_data.gd) the largest individual enemy award. Each enemy is worth floor(yield × level / 7), tripled after flooring outside wild encounters. [Peaceful rewards](../game/dialogue/dlg_runner.gd) use the same encounter calculation. Resting friends currently miss out.

Wick starts at 12. Level thresholds are cubic up to 100. A fifth move removes the oldest. No implemented species currently needs a fifth slot. The [progression proposal](battle/progression.md) replaces this with permanent learning, four equipped moves, 100 points per level and catch-up for all friends. Target level 38 near the ending.

**Settlement proposal.** One payment per resolution ID, regardless of enemy count. Calculate from a single pre-recruitment snapshot. Store the paid ID with party and story changes. Compare peaceful routes with victories. A loss, leave or preview never marks an encounter paid. Use [the proposed migration](battle/progression.md#save-migration-from-version-2-to-3) only after approval.

**Later balance passes.** Test expanded move libraries, new type matchups and traits separately. Verify every triggered trait in the forecast and confirm it cannot bypass Alert. Run the same routes with and without optional companions. Record first attempts, turns, recovery use and unused moves.
