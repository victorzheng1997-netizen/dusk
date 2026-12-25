# Growth, moves and traits

[Battle bible](../battle-bible.md) · [Creature rules](../../game/battle/creature.gd) · [Species](../../game/data/species.json)

## Experience

Wick starts at level 12. Total experience for a level is that level cubed, up to level 100. Level 14 takes 2,744 points in all. Level 15 takes 3,375, another 631.

[BattleRules.reward](../../game/battle/battle_rules.gd) gives no points for a spar. An explicit reward overrides the normal calculation. Otherwise take the highest enemy award. Multiply its yield by its level, divide by seven and round down. Triple that result unless the encounter is wild. The [party and friends at home](../../game/core/game_state_data.gd) share the award without dividing it. In [The Paper Trail](../../game/story/paper_trail.dlg), following the van also pays the Marsh Road reward.

## Learning moves

A level can add a move to the list a friend knows. Free slots fill first. When all four are full, use Moves in the party book to swap one out. The old move stays available.

Wick learns Black Flame at 11 and Kindle at 14. [Pike's scene](../../game/story/cannery.dlg) teaches Behind Me. The [quay stall](../../game/story/quay_jobs.dlg) trades lunch tickets for lessons. Wick can learn Hold Fast and Snatch, Gull Downdraft, Moss Pry, Tug Shelter and Clover Tailwind.

## Traits

The first trait starts equipped. A friend can use one at a time. See [trait effects](../../game/data/traits.json) for the exact bonuses and [battle rules](../../game/battle/battle_rules.gd) for when they apply.

| Friend | Starts with | Other choice |
| --- | --- | --- |
| Wick | Low Light | Faithful |
| Gull | Lookout | Sea Legs |
| Crumb | Hard Shell | Salvager |
| Brim | Soft Wings | Dust |
| Clover | Skittish | First Bite |
