# Campaign balance pass | 20 December 2026

By Claude Opus 5.5, for Vic. Simulated players, 1,000 playthroughs a row (100 for the planner). A playtest outranks these numbers. The [tool guide](../../tools/balance/README.md) explains the players and columns.

## Goal

From Chapter 2 on, a casual player who rests wins about 80 to 85% of story fights first time with the friends the story gives them, and a masher wins under half. Chapter 1 stays easy. Difficulty comes from what enemies do. Nothing here cuts the party's health.

## Update, 24 December 2026

A burn now lasts the same number of rounds whichever side it lands on. Before, one put on the party cost an extra round of damage. Rerun with 600 playthroughs a row. Only the foreman moved clearly: casual wins went from between 86 and 92% to between 93 and 96%, and mashers from about 50% to about 60%. Every other fight stayed within about 5 points. The foreman hasn't been retuned.

## What the tool had wrong

- It never healed the party after a practice bout. The game does. Tobias's matches in Chapters 3 and 5 had been tuned around that mistake and were far easier in the game than in the reports.
- Chapters 3 to 5 started with less experience than the story pays.
- Chapter 7 had no route with only Tug added, though Chapter 5 can't end until Tug joins.
- No route carried one party through the game. `campaign.json` now does, for both rescues.

## Changes

| Fight | Change |
|---|---|
| Coyle | His order now makes hits 60% harder, up from 15%, the same as Pike's. Confront still stops it. Might 0.88 and 0.87 to 0.92. |
| All four Chapter 7 fights | The first friend in reserve now brings most of the enemies' extra might. A pair, and a full party with Tug and Moss, face the same as before. |
| Tobias's Chapter 3 match | Health 1.45 to 1.6, might 1.1 to 1.25 |
| Tobias's Chapter 5 match | Level 15 to 16, health 1.15 to 1.25, might 0.75 to 0.9. It pays 465 experience, up from 435. |

## Before and after

First try wins. Both columns use the corrected tool. The planner wins every fight below every time.

| Fight | Party | Casual | Masher |
|---|---|---|---|
| Coyle | Wick, Gull and Tug | 97% to 86% | 93% to 45% |
| Coyle | Wick and Gull | 86% to 73% | 45% to 27% |
| Coyle | With Crumb and Brim | 90% to 72% | 68% to 28% |
| Coyle | With Tug and Moss | 96% to 89% | 88% to 46% |
| Foreman | Wick, Gull and Tug | 92% to 87% | 61% to 48% |
| Foreman | Wick and Gull | 93% to 93% | 37% to 37% |
| Foreman | With Crumb and Brim | 95% to 92% | 69% to 59% |
| Foreman | With Tug and Moss | 92% to 92% | 58% to 58% |
| Handlers at the van | Wick, Gull and Tug | 100% to 99% | 50% to 34% |
| Handlers at the ward | Wick, Gull and Tug | 100% to 100% | 92% to 81% |
| Tobias, Chapter 3 | Wick and Gull | 99% to 94% | 72% to 28% |
| Tobias, Chapter 3 | Four friends | 99% to 90% | 94% to 47% |
| Tobias, Chapter 5 | Wick and Gull | 100% to 93% | 80% to 20% |
| Tobias, Chapter 5 | Four friends | 100% to 98% | 100% to 78% |

The two rescues are now about level for the party the story gives, with the crew's route a little kinder to someone who mashes through its first fight.

## Left alone

- Chapter 1, the Marsh Road driver (87% casual), Lettie's match (77%) and Coyle's lad (92%).
- Moss and Tug's practice bouts. They introduce a friend and cost nothing to lose.
- The West Road wall. It's optional and has no owner, so it doesn't get tougher for four friends.

## Still open

1. **Players who do every fight.** Answered on 21 December, below.
2. **Coyle with Crumb and Brim.** Answered on 21 December, at the end.
3. The casual player has every clue Confront needs, except at the van. The tool doesn't use Call, choose moves or change traits.

## Finales that keep up | 21 December 2026

Wick reaches the finales at level 16 on the story route and 19 after every fight. Coyle's and the foreman's creatures now gain a level when Wick arrives at 18 and another at 19. Fenlure stops at one. Nothing changes at 17 or below, and nobody else in the story does this. In `battles.json` it is `"keeps_up": {"past": 17, "most": 2}` on each creature.

First try wins, resting, 1,000 playthroughs a row:

| Fight | Party | Casual | Masher |
|---|---|---|---|
| Coyle | Every fight done | 100% to 95% | 100% to 86% |
| Foreman | Every fight done | 100% to 98% | 100% to 93% |
| Coyle | Story fights only | 86%, unchanged | 45%, unchanged |
| Foreman | Story fights only | 87%, unchanged | 48%, unchanged |

Twelve more runs covered players in between, 400 playthroughs a row, with Wick at 17, 18 and 19 and different friends along. Each did at least as well as the same friends without the extra fights.

Two stronger versions were dropped. Starting the foreman at Wick 17 took a player with one optional match from 91% to 73%, below someone who skipped everything. Two levels on both of Coyle's creatures left a player who had done every fight no better off than one who hadn't.

## Coyle after a faint | 21 December 2026

When a friend fell, both of Coyle's creatures went for the one still standing, so one faint often brought the next. Crumb is weak to all of their attacks, so that party suffered most. Now each creature picks between the survivor and whoever steps in. If Coyle gives an order that round, both go at the newcomer, so his sign stays true. His order makes hits 70% harder, up from 60%, to keep the fight from getting easier for a masher with the story party. The rule is part of the `focus_exposed` habit, which only his two creatures have.

First try wins against Coyle, resting, 1,000 playthroughs a row:

| Party | Casual | Masher |
|---|---|---|
| Wick, Gull, Crumb and Brim | 72% to 82% | 28% to 39% |
| Wick, Gull and Tug, story fights only | 86% to 86% | 45% to 39% |
| Wick, Gull, Tug and Moss | 88% to 88% | 41% to 48% |
| Wick, Gull, Brim and Reed | 81% to 84% | 30% to 40% |
| Wick and Gull | 73% to 74% | 27% to 23% |
| Every fight done | 94% to 94% | 86% to 88% |

Wick and Gull alone are now the hardest party for him, but only for a player who leaves Tug behind. Dropping his order for a round after a faint was also tried, and made the fight too easy for a masher with the story party.

## The Sootmouse | 21 December 2026

Chapter 4 now has one required fight, `fire_mouse`, a level 15 Sootmouse with 3 guard. It ends when Rook calms it, at half health or with its guard broken. It pays 117 experience, which leaves Wick at 15 and Gull at 14, so the typed starts for Chapters 5 to 7 go up by that much.

Resting, 300 playthroughs a row:

| Party | Player | First try | Rounds | Health left | A friend fainted |
|---|---|---|---|---|---|
| Wick and Gull | Casual | 100% | 4 | 69% | 2% |
| Wick and Gull | Masher | 100% | 4 | 58% | 16% |
| Four companions | Casual | 100% | 4 | 85% | 1% |

Coyle and the foreman stay in their usual range on all six campaign paths.
