# Hand-picked weaknesses | Draft

**For Vic to approve, 13 December 2026. Nothing here is in the game.** Claude drafted it. Astra owns the [type chart](../battle-bible.md) and hasn't reviewed it.

Each creature gets two or three weaknesses and one type it resists. There is no chart to learn and nothing cancels out. Moves keep their types. A weakness still does 1.5 times the damage and wears down one guard. A resisted hit still does 0.6 times. The old double weakness, which took two guard, goes.

| Creature | Weak to | Resists | Why |
| --- | --- | --- | --- |
| Wick | Water, Wind | Fire | A candle |
| Gull (Greywing) | Rock, Electric | Nature | A bird in the open |
| Crumb (Tinclaw) | Water, Nature | Fire | As the first fight teaches it |
| Brim (Haarmoth) | Fire, Wind, Rock | Nature | A moth |
| Drownbell | Nature, Wind, Electric | Water | It lives in the water |
| Bellfry | Water, Dark | Wind | Stone wings that ride the wind |
| Thistlehop | Fire, Wind, Ice | Nature | Dandelion fluff |
| Kilnback | Water, Ice | Fire | Hot stone cracks |
| Fenlure | Electric, Wind | Water | A marsh animal |
| Cairnram | Ice, Nature | Rock | Frost and roots split stone |
| Briarhound | Fire, Ice | Water | Brambles |
| Sootmouse | Water, Rock | Fire | A match |
| Cindermoor | Water, Wind | Nature | A smouldering bush |
| Steamussel | Rock, Electric | Fire | A shell full of hot water |

Three of these weaknesses are new: Electric for Drownbell, Ice for Kilnback and Water for Cindermoor. The rest are already in the chart. Wick's Fire resistance is new too.

## Win rates

First try, from `tools/balance.sh --quick` with 1,000 playthroughs a row. All four companions.

| Player and fight | Today | Draft |
| --- | --- | --- |
| Casual, rests, Ferris | 97% | 88% |
| Casual, rests, Pike | 100% | 100% |
| Casual, rests, Drownbell | 97% | 97% |
| Casual, skips rests, Pike | 85% | 75% |
| Button masher, rests, Pike | 73% | 95% |
| Button masher, rests, Drownbell | 86% | 86% |
| Button masher, skips rests, Pike | 12% | 13% |

The dock lad and both wild fights stay at 100%.
