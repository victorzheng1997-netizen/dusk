# Ice and Electric | Approved matchups

**Approved 13 December 2026.** The chart adds 28 matchups. All 36 [original cells](../../game/battle/type_chart.gd) and all 14 [implemented species](../../game/data/species.json) stay as they are. [Try the calculator](matchups.html) or return to the [battle bible](../battle-bible.md).

**Dark beats and resists Electric.** Think of a blackout swallowing the light. Dark gets its first resistance. Electric still punishes Mourngull, but Haarmoth and Drownbell each cancel that weakness with Dark. Wick already has a good answer to both new types. Black Flame also strips two guard from a pure Electric enemy for three effort.

## How to read the chart

Read the first two columns after the type when attacking, the last two when defending. Strong and weak-to entries count as 2×, resisted entries as 0.5×. Every omitted matchup is neutral, including Ice against Electric in both directions. These are inputs to the damage calculation.

| Type | Strong against | Resisted by | Weak to | Resists |
|---|---|---|---|---|
| Water | Fire, Rock, Ice | Water, Nature | Nature, Electric | Water, Fire, Ice |
| Fire | Nature, Dark, Ice | Water, Fire, Rock | Water, Rock | Fire, Nature, Dark, Ice |
| Rock | Fire, Wind, Electric | Nature | Water, Nature, Ice | Fire, Wind, Electric |
| Wind | Nature, Dark | Rock, Electric | Rock, Dark, Electric | Nature |
| Nature | Water, Rock | Fire, Wind, Ice | Fire, Wind, Ice | Water, Rock |
| Dark | Wind, Dark, Electric | Fire | Fire, Wind, Dark | Electric |
| Ice | Rock, Nature | Water, Fire, Ice | Water, Fire | Nature, Ice |
| Electric | Water, Wind | Rock, Dark, Electric | Rock, Dark | Wind, Electric |

Ice splits Rock and freezes Nature. Fire melts it and salt water eats through shore ice. Electric travels through Water and strikes exposed fliers. Rock grounds it. The new attacks share no strong targets. Fire now resists four types, so check whether players ever need to switch Wick out in the introductory fights.

## First meetings

Use two [planned species](../creature-roster.md) within the 28. Keep both single-type for their first lesson. Neither needs a new condition or combo.

- **Chapter 4, Electric Gutterjack (#15).** Under the railway platform, its pale stripe lights up just before the signal lamps do. Telegraph a plain Electric hit at Gull. Players can use Cover, bring a Rock friend or spend effort on Wick's Black Flame.
- **Chapter 5, Ice Breakwater (#16).** Give the working walrus a crust of frozen spray across its shoulders. Show one breaking ice around a stranded boat. Let players see an Ice hit threaten Rock, then use Fire or Water in return. Introduce this before pairing it against Cairnram.

## Regression checks

- Enumerating eight attacks against eight singles and 28 distinct pairs gives 64 single and 224 dual results. Every profile has a weakness. The pairs give 14 quarter, 55 half, 74 neutral, 65 double and 16 quadruple results.
- Multiply first, then apply [battle rules](../../game/battle/battle_rules.gd). Both resisted results give 0.6× damage, neutral gives 1× and both advantages give 1.5×. Matching either attacker type grants 1.25× once. Intact guard gives no damage reduction.
- For an ordinary hit on an unmarked enemy without a combo, Ice into Kilnback (Fire / Rock) cancels to neutral and takes zero guard. Ice into Tinclaw takes one. Ice into Cairnram (Nature / Rock) and Electric into Water / Wind take two each. A move's extra guard applies only on advantage. A mark and a combo each add one independently.
- [Study](../../game/battle/battle_hud.gd) uses the encounter’s `chapter` number for both icon layout and display. The default is 1. Set this field on later encounters so Electric appears from Chapter 4 and Ice from Chapter 5. The damage calculation always uses all eight types.
- The [Chapter 1](../../game/data/battles.json) simulation produced identical reports before and after the chart change with `tools/balance.sh --runs=30 --seed=2026 --quick`. This checks the existing routes. Test the new species separately once their kits exist.
