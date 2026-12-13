# Fight balance

`tools/balance.sh` plays a chapter's fights thousands of times with the
game's real battle rules and prints how hard each one is. It never changes
the game. The options are listed at the top of the script.

Use it when you add or change a fight, a move or a creature:

1. Run `tools/balance.sh --only=pike` to see how the fight stands.
2. Run `tools/balance.sh --why=pike` to see who moves first and how hard
   each move hits.
3. Try a fix with `--set=battles.pike.enemy.level=11`. Brackets show the
   change from the game as it is. Check the fights after it too.
4. Edit the file in `game/data` once Vic agrees, then run `tools/dev.sh`.

## Reading it

Judge by the **casual** player who uses every rest. The report names any
fight that player wins less than 60% of the time on the first try.

| Player | How they play |
|---|---|
| masher | The first move every time |
| casual | Usually the strongest hit, sometimes anything, never switches |
| careful | Switches to good matchups and opens with status moves |
| expert | Tries every option ahead of time (`--expert`, slow) |

Careful can score below casual, because switching and status moves cost
turns. If expert also loses often, the fight is unfair rather than tricky.
These are simulated players. Vic's playtests decide how a fight feels.

## Adding a chapter

Copy `chapter1.json` to `chapter2.json` and run it with `--route=chapter2`.
Each path is a list of steps in story order:

| Step | Meaning |
|---|---|
| `{"fight": "pike"}` | A battle from `game/data/battles.json`. A loss heals the party and tries again. |
| `{"befriend": "wild_tinclaw"}` | Weaken a wild creature, then befriend it |
| `{"join": "gull", "level": 10}` | A companion joins through the story |
| `{"reward": "marsh_gate"}` | The peaceful way past a fight, for the same XP |
| `{"rest": "teapot"}` | An optional place to heal |
| `{"heal": "why"}` | The story heals everyone |

A test fails if a battle isn't on any path.
