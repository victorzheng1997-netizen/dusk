# Chapter 3 | The Missing

**Playable version.** All three Chapter 3 encounters are built. The optional West Road dry-stone wall skirmish (`west_road_wall`, Lv 15 Bellfry and Lv 15 Cindermoor) stands on the cobbles east of the practice frontage from `#4 The kennel office` onward, allows withdraw and retry, and pays experience once on the first win. Moss (`spar_moss`) uses the marsh gate arena after Grace leaves the gauge, with two stamps warning of Slate Charge; winning unlocks a permanent invitation on the bank, while stopping, losing and walking past leave the route home open. Once `sparred_cairnram` is set, Ada's bowl offers a zero-stakes Cairnram practice spar (`spar_cairnram`) so a player who befriended Moss can test it before Chapter 4. Run `tools/balance.sh --route=chapter3` and `tools/balance.sh --route=sparring` to check every setup.

**Decided by Vic, 19 December:** the West Road wall stays open in later chapters until it is won. The Cairnram keeps its carrot at Ada's bowl. The reed in front of Wick at the start of the West Road fight is cleared.

## Moss at the marsh gate

The encounter at the marsh gate is optional. Moss matches Wick's level. Health stays at 1.55 times base health, with the usual spar bonus against two friends. Guard stays at four. Moss now has two actions per round at 0.56 might each. The weights are four for Lunge, two for Bramble Rush, four for Stamp Twice and one for Hold Fast.

Stamp Twice spends one action without dealing damage. Slate Charge takes the first action next round, so a guard break or sleep can cancel it unless Moss is alert. The second action can still land. Moss charges the weaker friend: Slate Charge goes at whoever has the smaller share of their health left, and the other action that round follows it (the `charges_the_weaker` habit in `battles.json`, from 18 December). Both arrows point at that friend before the player acts. Wick can cover Gull with Behind Me, or the player can use Low Growl to weaken both attacks.

At level 15 against Wick and a level 14 Gull, Moss has 106 HP. With no other effects, Slate Charge and Bramble Rush together deal 26 of Wick's 41 HP or 35 of Gull's 38 HP. A healthy pair can survive both hits on the same target. Check this at Wick levels 14 through 16 in [the spar tests](../../game/tests/unit/test_moss_spar.gd).

Stopping or losing heals the party and offers a rematch. Winning sets `spar_moss_won`. Saying goodbye keeps the invitation available on the bank, including after the ending. Only accepting sets `cairnram_befriended` and brings Moss along at level 14. With four active friends, Moss waits at Ada's while the player chooses who rests. Wick stays in the party.

## West Road wall

Bellfry's Climb warns of Dive. Like Moss, Bellfry aims at the weaker friend. Cindermoor can burn a friend with Ember Flick, then Bellfry can turn Gust into a Flare. This gives players a reason to try Behind Me or break guard before Moss's spar.

See [the three encounters](../../game/data/battles.json) for plans, levels and rewards. Following the van in [Chapter 2](../../game/story/paper_trail.dlg) also awards experience. The wall is an extra fight on every route.
