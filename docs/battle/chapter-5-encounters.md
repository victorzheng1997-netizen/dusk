# Chapter 5 | The People We Trust

## Optional encounters

Tobias offers Roseshore and Tinclaw from Chapter 3, Lettie offers Maplebur and Reedveil from Chapter 4, and Tobias brings Steamussel and Bellfry once Chapter 6 starts (moved from Chapter 5 on 21 December). Open matches come first on the stall's menu, and the case file names who is waiting. Each win awards experience and a lunch ticket once. Practice remains available.

Coyle's lad waits east of the cannery gate from Kit's signature until the chapter ends. His level 17 Rock type, Rivetusk, can use Lunge, Pry, Low Growl and Stamp Twice into Slate Charge. The player can withdraw or lose and return. Only victory reveals the ward card. The card is optional on every route.

## Tug on the slip

Taking Tug for a walk and trying his [practice fight](../../game/data/battles.json) both lead to him joining. The fight uses the spar arena. Once the walk is over, [tug_done](../../game/world/chapter_five.gd) sends the player to `trust_after_tug`.

Tug matches Wick's level. Rime Swell gives a round's warning before Breaker Wall. Unlike Moss, Tug has no `charges_the_weaker` habit. He's testing his footing. Even if both attacks land on one healthy friend, there's time to respond. These are unbraced hits from level 15 Tug against a pair, with no other effects.

| Friend | Health | Breaker Wall | Rime Shove | Health left |
| --- | ---: | ---: | ---: | ---: |
| Wick, level 15 | 41 | 15 | 11 | 15 |
| Gull, level 14 | 38 | 19 | 13 | 6 |
| Moss, level 14 | 45 | 18 | 12 | 15 |

[The survival tests](../../game/tests/unit/test_tug.gd) cover Wick at levels 14 to 16 with Gull one level behind, plus Moss's Ice weakness.
