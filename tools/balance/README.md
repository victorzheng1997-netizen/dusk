# Fight balance

`tools/balance.sh` plays a chapter's fights thousands of times with the
game's real battle rules and prints how hard each one is. It never changes
the game. A full Chapter 1 run takes about a minute. The options are listed at the top of the script.

Use it when you add or change a fight, a move or a creature:

1. Run `tools/balance.sh --only=pike` to see how the fight stands.
2. Run `tools/balance.sh --why=pike` to see how hard each move hits,
   against a full guard and an open one.
3. Try a fix with `--set=battles.pike.enemies.0.level=12`. Brackets show the
   change from the game as it is. Check the fights after it too.
   `--moves=wick:lunge+ember_flick+kindle+black_flame` tries a set of moves
   instead. Anything not learned yet is filled from the usual four.
   To compare several changes, give each its own `--try=` in one command.
   They run at once, about four times as fast as a loop of `--set`.
4. Edit the file in `game/data` once Vic agrees, then run `tools/dev.sh`.

## Reading it

Judge by the **casual** player who uses every rest. The report names any
fight that player wins less than 60% of the time on the first try.

| Player | How they play |
|---|---|
| masher | The strongest hit every time. Ignores Rook and the enemies' plans. |
| casual | Usually the strongest hit, sometimes anything. Uses Rook when the need is plain. |
| planner | Tries orders ahead of time against what the enemies have shown. Slow: `--quick` leaves it out. |

The columns after **first try** describe the wins only, read before the
breather a win gives back (which also stands up anyone who fainted):

| Column | Meaning |
|---|---|
| tries | Attempts until a win, a loss healing the party each time |
| turns | Rounds the first try lasted, the middle value |
| HP | The friends' health together at the end of the fight |
| low | Their lowest at the end of any round: how close it came |
| down | How often a friend fainted along the way |

A low near the HP means the fight never swung. A big down with a high first
try means friends in reserve are carrying it.

Every player has the clue that Confront needs. If the planner also loses
often, the fight is unfair rather than tricky. These are simulated players.
Vic's playtests decide how a fight feels.

## Adding a chapter

Choose an unused name. For example, copy `chapter1.json` to a new file
called chapter9.json and run it with `--route=chapter9`.
Each path is a list of steps in story order:

| Step | Meaning |
|---|---|
| `{"fight": "pike"}` | A battle from `game/data/battles.json`. A loss heals the party and tries again. |
| `{"befriend": "wild_tinclaw"}` | Weaken a wild creature, then befriend it |
| `{"join": "gull", "level": 10}` | A companion joins through the story |
| `{"reward": "marsh_gate"}` | The peaceful way past a fight, for the same XP |
| `{"rest": "teapot"}` | An optional place to heal |
| `{"heal": "why"}` | The story heals everyone |
| `{"home": "tinclaw"}` | A friend goes to stay at Ada's. They still earn experience. |
| `{"learn": "behind_me", "by": "wick"}` | A move the story teaches |

`"xp"` beside a level sets the exact experience a friend has. Everyone is
healed after a practice bout (`"spar": true`), as in the game.
`"confront": false` beside a fight leaves out the clue Confront needs, for a
player who skipped it.

## The whole campaign

`campaign.json` carries one party from the first fight to both rescues, so
levels, health and rests come from the story. Use it to check a change to an
early fight or its experience. Chapters 3 to 7 start from the experience its
"Story fights only" paths earn, and a test fails if they drift apart.

It's slow. Name one path with `--path`, and run several at once in separate
terminals:

`tools/balance.sh --route=campaign --path="Story fights only, follow" --quick --runs=300`

A test fails if a battle isn't on any path.
