# Weaknesses

**In the game since 13 December 2026.** Vic chose hand-picked weaknesses over a type chart, the way Octopath does it, and approved the list. Astra reviewed it. The data is `weak` and `resists` in [species.json](../../game/data/species.json). [Try the calculator](matchups.html) or return to the [battle bible](../battle-bible.md).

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

## Adding a creature

Pick two or three weaknesses and one resistance from what it looks like and how it lives. At least one weakness must not be Electric or Ice: Study hides Electric until Chapter 4 and Ice until Chapter 5, set by the encounter's `chapter`. A test checks this.

Planned, following Astra's review:

| Creature | Weak to | Resists |
| --- | --- | --- |
| Gutterjack | Rock, Dark | Wind |
| Breakwater | Fire, Water | Ice |

## Order of meetings

- **Chapter 2, Steamussel.** Rock is its only weakness the player can use yet, and Crumb can be missed. Its first required fight comes after Hob joins with Kiln Heave at level 13.
- **Chapter 2, Kilnback.** Water is its only one. Reed joins before any required fight with it.
- **Chapter 4, Gutterjack** brings in Electric. Under the railway platform, its pale stripe lights up just before the signal lamps do. It goes for Gull. Players can use Cover or answer with Rock or Black Flame. Rock friends don't resist Electric.
- **Chapter 5, Breakwater** brings in Ice. Give the working walrus a crust of frozen spray and show one breaking ice around a stranded boat. It threatens Hob. Crumb takes ordinary damage from Ice and Moss can be missed.

## Win rates

First try, from `tools/balance.sh --quick` with 1,000 playthroughs a row and all four companions. Pike's shouted orders went from 1.45 to 1.6 times the damage at the same time, on Astra's suggestion, so that mashing attacks doesn't get easier than it should.

| Player and fight | Old chart | Now |
| --- | --- | --- |
| Casual, rests, Ferris | 97% | 90% |
| Casual, rests, Pike | 100% | 99% |
| Casual, rests, Drownbell | 97% | 96% |
| Casual, skips rests, Pike | 85% | 73% |
| Button masher, rests, Pike | 73% | 90% |
| Button masher, rests, Drownbell | 86% | 85% |
