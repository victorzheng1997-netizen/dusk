# Dusk | Battle bible

[Companions](creature-roster.md#companions) · [Weaknesses](battle/weaknesses.md) · [Growth, moves and traits](battle/progression.md)

Use [battle rules](../game/battle/battle_rules.gd), [enemy plans](../game/battle/battle_plans.gd) and [encounters](../game/data/battles.json) for current tuning.

## Who fights

Wick and up to three other friends travel with Rook. Up to two fight beside Rook at once. Everyone gains experience together, even friends at Ada's. Friends remember every move and bring up to four. Five companions can each choose one of two traits.

Some fights have another way through. When balancing the story, check that a player who solves the pulley is ready for the next chapter, too. Test with Wick and Gull before adding optional friends.

## Weaknesses

Study shows Electric from Chapter 4 and Ice from Chapter 5. Damage always uses the full list. Tug, a Breakwater, uses Ice on the slip in Chapter 5.

Each creature's weaknesses are picked by hand and shown on its health bar once found. A weakness does 1.5 times the damage, a resisted hit 0.6 times and anything else is ordinary. A move of the attacker's own type earns 1.25 times once. Status moves skip damage. [Why each was picked, and how to add one](battle/weaknesses.md).

**Worked example.** Drownbell is weak to Nature, Wind and Electric and resists Water. Wick's Lunge is Nature, so it does 1.5 times the damage and takes one guard. Ember Flick does ordinary damage with Wick's 1.25 times for Fire and takes no guard.

## Team battles

Enemies show plans. Rook and up to two companions act in any order before the surviving plans resolve. Shared effort normally starts at one and caps at five. See [moves](../game/data/moves.json) for costs and gains.

- **Study** reveals weaknesses and marks the next hit for one extra guard. **Encourage** strengthens the next attack and clears Weakened. **Cover** redirects hits meant for a partner. Braced takes precedence over Cover's reduction and ends with the round. Patch up can revive. Confront uses evidence. **Two Taps** is Rook and Wick's own: from round two, once a fight and free, it ends Wick's condition and lets her act again this round.
- **Wick's voice.** She says at most two short lines a fight over her own head, from `data/wick_lines.json` or a fight's own remarks, so she notices wind-ups and weaknesses the way a partner would.
- **Guard** depends on the encounter. Intact guard does not reduce damage. A weakness takes one guard, plus any effective move bonus. Mark and combo each add one. Breaking guard clears Braced and opens the enemy to 1.5× damage on subsequent hits through the following round.
- **Control** costs an enemy one planned action per successful break or sleep. A damaging hit wakes a sleeper and restores the sleep-cancelled action. A stopped enemy gets Alert next round, preventing another stop.
- **Conditions** share one slot for Burned, Soaked, Weakened or Asleep. Exposed and Braced are separate. Wind into Burned triggers Flare and Nature into Asleep triggers Pounce. Both deal 1.8× and consume the setup.

### Damage

Use [creature stats](../game/battle/creature.gd). Physical moves compare Attack to Defence. Elemental moves (`"category": "focus"` in `moves.json`) compare Elemental attack to Elemental defence (`foc` and `res`). Players see these names on the Party page card and in move notes. Each level raises every stat by the species formula, and the line after "reaches level" says what went up. Growth is fixed (Vic, 15 December). Speed affects damage, not action order. A slower attacker deals 0.85×. Soaked makes the user slower than a dry opponent and halves outgoing Fire damage. Two soaked creatures skip the speed penalty.

```text
maxHP = floor(2 × baseHP × level / 100) + level + 10
other = floor(2 × baseStat × level / 100) + 5
base = floor(floor(2 × level / 5 + 2) × power × attack / max(1, defence) / 50) + 2
damage = max(1, round(base × type band × affinity × other applicable modifiers))
```
