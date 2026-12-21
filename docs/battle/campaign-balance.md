# Campaign balance pass | 20 December 2026

By Claude Opus 5.5, for Vic. Simulated players, 1,000 playthroughs a row (100 for the planner). A playtest outranks these numbers. The [tool guide](../../tools/balance/README.md) explains the players and columns.

## Goal

From Chapter 2 on, a casual player who rests wins about 80 to 85% of story fights first time with the friends the story gives them, and a masher wins under half. Chapter 1 stays easy. Difficulty comes from what enemies do. Nothing here cuts the party's health.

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

1. **Players who do every fight.** Wick reaches Chapter 7 at level 19 instead of 15 and every simulated player wins both finales first time. That is within 15 points of the casual target, the limit in [progression.md](progression.md#balance-gates), but mashing works too. Coyle's pair at level 21 would give this party 80% casual and 45% masher (200 playthroughs). That means enemies whose level follows Wick's, as practice bouts do, so it needs Vic's yes.
2. **Coyle with Crumb and Brim** is the hardest finale at 72%. The planner still always wins it.
3. The casual player has every clue Confront needs, except at the van. The tool doesn't use Call, choose moves or change traits.
