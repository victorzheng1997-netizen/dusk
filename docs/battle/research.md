# Combat research and balance evidence

[Battle bible](../battle-bible.md) · [Progression proposal](progression.md) · [Campaign calculator](matchups.html)

13 December 2026. The comparisons below inform design choices. The tests below use Dusk's own rules. External patch notes describe specific releases.

## What comparable games teach us

| Question | Evidence | Application to Dusk |
|---|---|---|
| Can six types support a varied roster? | The main Pokémon games [multiply defending type modifiers](https://bulbapedia.bulbagarden.net/wiki/Type_effectiveness). An attacker can earn a separate matching-type bonus. | Six singles plus 15 unordered distinct pairs give 21 defensive profiles. That leaves room for 40 species if two with the same profile have different stats, jobs and moves. Compare the quick Knotter proposal with Fenlure before adding a seventh type. |
| Should we copy an entire growth curve? | Pokémon's [Medium Fast curve](https://bulbapedia.bulbagarden.net/wiki/Exp) uses a cubic threshold. [Cassette Beasts](https://wiki.cassettebeasts.com/wiki/Experience) awards quest XP to the party regardless of participation. [Temtem patch 0.8](https://crema.gg/temtem/patch-0-8/) introduced optional squad-wide experience. | A level threshold says little about a chapter with only four story payouts. Budget the required route first. A player who solved the pulley should be as ready for tomorrow as a player who fought Drownbell. Check reserves separately from the lead. |
| What happens when a fifth move arrives? | In [Pokémon Legends: Arceus](https://www.digitaltrends.com/gaming/pokemon-legends-arceus/how-to-change-movesets/), players can put previously learned moves back in the active set. [Change Moves walkthrough](https://progameguides.com/pokemon-legends-arceus/how-to-change-a-pokemons-moves-in-pokemon-legends-arceus/) shows the menu flow. | Keep four buttons. Preserve the player's choices when levelling and permit free preparation between fights. Test an old save whose Wick has all four slots occupied. |
| How much customization is useful? | [Monster Sanctuary](https://www.team17.com/games/monster-sanctuary) gives each monster a skill tree in a three-on-three system. The [official Wyrdeer entry](https://www.pokemon.com/us/pokedex/0899) illustrates a passive that changes opposing Attack on entry. | Start with a recognizable species trait and a short trigger log. An entry effect changes the value of switching. Test repeated swaps before adding a tree, branching upgrades or stackable party auras. |
| How do paired battles create decisions? | [Temtem's Fiery Ballad example](https://crema.gg/temtem/patch-1-7/) specifies stamina, a wait, priority, target and a partner-dependent variant. | Dusk's Pike rehearsal already has shared effort, telegraphed actions and combos. Try one clear partner interaction before adding an extra resource meter. A move must remain useful if the partner faints. |
| Can types do more than change damage? | [Cassette Beasts' type tables](https://wiki.cassettebeasts.com/wiki/Elemental_Types) include effects such as healing steam and type coatings. | Dusk already has Soaked weakening Ember attacks. Show that consequence in the forecast. Try one authored interaction at a time. A second hidden reaction chart would make the short tutorial harder to read. |

## A controlled question about Pike

**Does the party need a weaker opponent, or a reliable chance to recover?** The following runs change only access to healing. They use the working tree based on 370cb6d, the [Chapter 1 routes](../../tools/balance/chapter1.json) and the [Godot simulator](../../game/tools/balance_sim.gd). Each row uses 1,000 simulated playthroughs per strategy, seed 2026, rounded first-attempt wins. Wick and Gull fight Ferris on all rows.

| Before Pike | First move only | Casual | Careful |
|---|---:|---:|---:|
| Both optional rests used | 77% | 82% | 51% |
| Both skipped | 14% | 17% | 5% |
| Inn skipped, teapot guaranteed | 75% | 81% | 48% |

The casual strategy usually picks a strong attack and chooses randomly 30% of the time. It only replaces a fainted ally. The careful strategy can voluntarily switch or open with status. These are scripted policies. Their names say nothing about human ability. A loss can heal a party before a later fight, and taking a rest can change later random draws. Treat 81% and 82% as comparable. The large change from 17% is the useful signal.

**Recommendation.** Let Rook check the party before committing to Pike. Put a free, clearly offered recovery within reach and allow players to return without losing evidence. Test how often people actually use it. The experiment measures guaranteed recovery, so an optional prompt could have a smaller effect. Keep Pike at level 11 until that test. Also log turns spent switching, using status and losing actions for the careful strategy.

### Other baseline results

| Route with every rest | Quay | Ferris | Pike | Drownbell |
|---|---:|---:|---:|---:|
| Casual, Wick and Gull route | 98% | 96% | 82% | 86% |
| Casual, attempt both wild friendships | 98% | 100% | 99% | 99% |

Gull joins after the quay. The second route attempts recruitment and can proceed without success. Never require optional recruits to clear a story gate. The existing [balance guide](../../tools/balance/README.md) flags less than 60% first-attempt success for the rested casual strategy. Check missed rests as well. These runs do not exercise the two-on-two rehearsal, future chapters or any proposed changes to progression.

### Reproduce from the repo root

Run the baseline first. The second run copies the route to a temporary folder and makes the teapot a full heal even on the skipped-rest path. It leaves game content untouched.

```sh
tools/balance.sh --runs=1000 --seed=2026
python3 - <<'PY'
import json, pathlib, subprocess, tempfile
with tempfile.TemporaryDirectory() as folder:
    route = pathlib.Path("tools/balance/chapter1.json")
    data = json.loads(route.read_text())
    for path in data["paths"].values():
        for step in path:
            if step.get("rest") == "teapot":
                step["heal"] = step.pop("rest")
    (pathlib.Path(folder) / route.name).write_text(json.dumps(data))
    subprocess.run(["godot", "--headless", "--no-header", "--path", "game",
                    "--script", "res://tools/balance_sim.gd", "--",
                    "--routes=" + folder, "--runs=1000", "--seed=2026",
                    "--only=pike"], check=True)
PY
```
