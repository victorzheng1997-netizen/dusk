# Combat research and balance evidence

[Battle bible](../battle-bible.md) · [Progression proposal](progression.md) · [Campaign calculator](matchups.html)

13 December 2026. The comparisons below inform design choices. External patch notes describe specific releases.

## What comparable games teach us

| Question | Evidence | Application to Dusk |
|---|---|---|
| Can six types support a varied roster? | The main Pokémon games [multiply defending type modifiers](https://bulbapedia.bulbagarden.net/wiki/Type_effectiveness). An attacker can earn a separate matching-type bonus. | Six singles plus 15 unordered distinct pairs give 21 defensive profiles. That leaves room for 40 species if two with the same profile have different stats, jobs and moves. Eight types give 36 profiles. Distinguish Knotter from Fenlure through their roles. |
| Should we copy an entire growth curve? | Pokémon's [Medium Fast curve](https://bulbapedia.bulbagarden.net/wiki/Exp) uses a cubic threshold. [Cassette Beasts](https://wiki.cassettebeasts.com/wiki/Experience) awards quest XP to the party regardless of participation. [Temtem patch 0.8](https://crema.gg/temtem/patch-0-8/) introduced optional squad-wide experience. | A level threshold says little about a chapter with only four story payouts. Budget the required route first. A player who solved the pulley should be as ready for tomorrow as a player who fought Drownbell. Check reserves separately from the lead. |
| What happens when a fifth move arrives? | In [Pokémon Legends: Arceus](https://www.digitaltrends.com/gaming/pokemon-legends-arceus/how-to-change-movesets/), players can put previously learned moves back in the active set. [Change Moves walkthrough](https://progameguides.com/pokemon-legends-arceus/how-to-change-a-pokemons-moves-in-pokemon-legends-arceus/) shows the menu flow. | Keep four buttons. Preserve the player's choices when levelling and permit free preparation between fights. Test an old save whose Wick has all four slots occupied. |
| How much customization is useful? | [Monster Sanctuary](https://www.team17.com/games/monster-sanctuary) gives each monster a skill tree in a three-on-three system. The [official Wyrdeer entry](https://www.pokemon.com/us/pokedex/0899) illustrates a passive that changes opposing Attack on entry. | Start with a recognizable species trait and a short trigger log. An entry effect changes the value of switching. Test repeated swaps before adding a tree, branching upgrades or stackable party auras. |
| How do paired battles create decisions? | [Temtem's Fiery Ballad example](https://crema.gg/temtem/patch-1-7/) specifies stamina, a wait, priority, target and a partner-dependent variant. | Dusk's team combat already has shared effort, telegraphed actions and combos. Try one clear partner interaction before adding an extra resource meter. A move must remain useful if the partner faints. |
| Can types do more than change damage? | [Cassette Beasts' type tables](https://wiki.cassettebeasts.com/wiki/Elemental_Types) include effects such as healing steam and type coatings. | Dusk already has Soaked weakening Fire attacks. Show that consequence in the forecast. Try one authored interaction at a time. A second hidden reaction chart would make the short tutorial harder to read. |

## Balance evidence

The single-creature tests and isolated Pike results are archived in this file at commit `9eacdb5`. Their damage and guard assumptions no longer apply. For the next comparison, record the build, party, levels, route, seed and strategy for all six live encounters. Compare first attempts, rounds, guard breaks and recovery use. Repeat with identical inputs when introducing [Ice and Electric encounters](weaknesses.md#order-of-meetings).
