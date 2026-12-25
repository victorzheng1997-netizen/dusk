# Weaknesses

**In the game since 13 December 2026.** Vic chose hand-picked weaknesses over a type chart, the way Octopath does it, and approved the list. Astra reviewed it. The data is `weak` and `resists` in [species.json](../../game/data/species.json). Return to the [battle bible](../battle-bible.md).

Each creature has two or three weaknesses and one type it resists. Nothing multiplies and nothing cancels out, so two types on one creature never need working out.

- A weakness does 1.5 times the damage and wears down one guard. Black Flame takes one more.
- A resisted hit does 0.6 times the damage.
- A move of one of the attacker's own types still does 1.25 times.
- The health bar shows the weaknesses once the player Studies the enemy or lands a telling hit. The crossed-out icon is what it resists.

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
| Rivetusk | Water, Nature | Fire | Rock |
| Reedveil | Fire, Rock, Ice | Water | Reeds and feathers |
| Roseshore | Nature, Electric | Fire | A crystal shell |
| Maplebur | Fire, Wind | Nature | Dry leaves |
| Tug (Breakwater) | Fire, Water | Ice | Ice |

## Adding a creature

Pick two or three weaknesses and one resistance from what it looks like and how it lives. At least one weakness must not be Electric or Ice: Study hides Electric until Chapter 4 and Ice until Chapter 5, set by the encounter's `chapter`. A test checks this.

Planned, following Astra's review:

| Creature | Weak to | Resists |
| --- | --- | --- |
| Gutterjack | Rock, Dark | Wind |
