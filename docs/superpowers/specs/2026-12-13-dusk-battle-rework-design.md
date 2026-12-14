# Dusk battle rework | design

13 December 2026. By Claude, reviewed by Neon, whose findings are built in. **Approved by Vic on 13 December and built the same day.** Vic's playtest is still to come.

**What this covers.** This document owns how a fight plays: rounds, effort, guard, Rook, conditions, the six fights and the screen. The [battle bible](../../battle-bible.md), by Astra and Claude, owns everything around it: weaknesses, levels, learning moves and traits. Where the bible's rehearsal notes describe an earlier draft of this one (stopping an enemy, Step in with Braced, Pike's Confront), this document is the newer.

## What Vic has already decided

- Turn-based, and no longer one against one.
- Enemies show what they plan to do. The fun is in planning around it.
- Rook is a full-time support character: buffs, debuffs, healing.
- The open battle screen, layout A, with levels, move types and the flat type icons.

## The idea in one paragraph

Every enemy shows its next move, who it will hit and how hard. Rook and up to two creatures each act once, in any order, to stop it, soften it or race it. Plain moves build effort and big moves spend it, so each round asks where to spend. Hitting a weakness wears down an enemy's guard. Break the guard and it loses its move. Nothing misses and no damage is rolled, so the number on screen is the number you get. The only luck is which plan an enemy picks.

## A round

1. Enemies show their plans.
2. Rook and each creature act once, in any order the player likes.
3. Enemies carry out whatever was not stopped.
4. Burns tick, conditions wear off, the team gains 1 effort.

The fight is won when every enemy is down and lost when every creature in the party is. Rook can't be hit.

## Who is in the fight

- Rook and **two creatures** on the field. The first two able to fight in party order step up. The rest wait in reserve.
- With one creature, Rook and that creature fight alone. That is the first fight in the game.
- **Switching** is a creature's action for the round. The newcomer arrives in time to take the hit but can't act until next round. Encouraged and any conditions stay with the creature that left. Whoever is stepping in can't switch out.
- When a creature faints, a reserve steps in free at the start of the next round and the player picks which. Patch up can still reach the one that fainted, which then waits in reserve.
- Friends who didn't fight still share the reward, and a fight pays once however many enemies are in it. The amounts are in the [progression proposal](../../battle/progression.md).

## Effort

One pool, shared by the whole team. Starts at 1, holds 5, gains 1 a round.

| | Effort |
|---|---|
| Plain attack | Builds 1 |
| Light support move | Free |
| Strong move | Costs 2 |
| A creature's best move | Costs 3 |

Enemies don't use effort. Their heavy moves take two rounds instead, with the wind-up in plain view: a half-filled ring around the move's icon.

## Guard

Guard is the row of blue diamonds over an enemy.

- A **damaging** hit it is weak to wears down 1.
- Guard doesn't reduce damage. It did at first, and Vic found the fights dragged.
- At zero it loses its next move and is **open**: it takes half again as much damage until the end of the next round. It still acts in that next round. Then its guard is full again. Guard can't be worn down while it's open.
- The weaknesses are hidden until Rook reads the enemy or a hit reveals one.

### Nothing can be stopped two rounds running

Breaking guard and putting an enemy to sleep both **stop** it: it loses its next move, including one it was winding up. An enemy stopped this round is **Alert** next round. While Alert it can still be opened up or sent to sleep, but it keeps its moves.

Without this rule, Mourning Cry every round would mean a lone enemy never acts at all. Neon's numbers had Ferris and Drownbell both beaten without taking a turn.

## Rook

| Action | Effort | What it does |
|---|---|---|
| Study | Free | Shows an enemy's weaknesses. The next damaging hit on it wears down 1 extra guard, whatever its type. |
| Encourage | 1 | A creature's next attack is 50% stronger. Clears Weakened. |
| Cover | 1 | One creature takes every hit meant for the other this round, and takes a third less from those hits. Doesn't stop moves that hit everyone. |
| Call | 2 | Rook whistles Ada's three notes. A friend who is staying at Ada's runs in, makes their one move and goes home. Once each per fight. Only listed when somebody is there. |
| Patch up | 2 | Heals just under half. Clears Burned and Soaked. Gets a fainted creature up with less. Twice a fight. |
| Confront | Free | Uses something Rook has found out against whoever is behind the fight. Once a fight. |

- **Rook has no level and no health.** Getting better at the case is how Rook gets stronger: something found out is a Confront earned.
- Cover appears once there are two creatures.
- Confront is always listed. Without the right clue it is greyed out and says "Rook has nothing that would rattle him." That tells the player there is something to find.
- In a wild fight, Confront is replaced by **Befriend**.

### Confront and Befriend

Confront needs one thing found out earlier, set in the fight's data and always optional in the story. It plays two lines, takes 1 guard from each enemy and ends whatever the owner was doing to help.

Befriend keeps the three actions the game has now: offer food, sit still, show Wick. Two changes:

- It works once the creature is at half health **or its guard is broken**, so a careful player can befriend without beating it down.
- Studying a wild creature also gives a hint about which action it would like, such as "It keeps looking at Rook's pockets."

The wrong action costs Rook's turn and nothing else.

## Conditions

| | Effect | Lasts |
|---|---|---|
| Burned | Loses a little health each round | 3 rounds |
| Soaked | Its Fire moves do half, and everyone counts as faster than it | 3 rounds |
| Weakened | Its hits do 35% less | 2 rounds |
| Asleep | Stopped, as above. Being hit wakes it **and gives its move back**. | 1 round |
| Braced | Takes half damage | Until its next turn |
| Exposed | Takes a quarter more damage | 2 rounds |

Braced and Exposed replace the hidden plus and minus stages on Attack, Defence and the rest, which the player could never see. A creature has one of the first four at a time and a new one replaces the old. The menu says so before you confirm. Braced and Cover don't add up: the better one counts.

**Combinations.** A Wind hit on a Burned enemy flares and puts the fire out. A Nature hit on a sleeping one pounces and wakes it, so it is a real choice: the damage, or the quiet. Both do 80% more damage and wear down 1 extra guard. Two is enough for Chapter 1.

## Moves

Every move shows its type, its cost and one plain sentence. Accuracy goes. Side effects that happened "10% of the time" now happen always or not at all.

| Creature | Moves |
|---|---|
| Wick | Lunge (builds 1), Ember Flick (builds 1, burns), Low Growl (free, shakes all enemies), **Black Flame** (3, wears down 1 extra guard if they're weak to it) |
| Greywing | Peck (builds 1), Gust (builds 1), Mourning Cry (2, sleep), **Squall** (2, hits all) |
| Tinclaw | Pinch (builds 1), Brine Spray (builds 1, soaks), Shell Up (free, Braced; an enemy also gets back 1 guard) |
| Haarmoth | Gust (builds 1), Hold Fast (free, Braced), Low Growl (free, shakes all) |
| Drownbell | Lunge, Brine Spray, Low Growl, **Toll** (enemy only, two rounds, hits everyone) |

Bold moves are new. Wick has Black Flame from the start in place of Hold Fast, so the first fight shows what effort is for. Gull has Squall on joining. Tinclaw and Haarmoth have nothing to spend effort on, on purpose: they protect the team and feed the others. Learning more than four moves is covered by the progression proposal: nothing is forgotten and the player equips any four between fights.

The nine later creatures aren't in Chapter 1. Their full move lists will come from the battle bible. Until then their existing moves use these costs, so the game keeps working:

| Move | Effort | Also |
|---|---|---|
| Banked Coal, Scalding Jet | 2 | Burns |
| Marsh Snare, Echo Chamber, Thornbound | 2 | Exposed |
| Cinder Scatter | 2 | Weakened |
| Springheel | 2 | The user is Braced |
| Bramble Rush | 2 | |
| Undertow | 3 | Soaks |
| Kiln Heave, Slate Charge | 3 | |
| Smouldercoat | Free | The user is Braced |

**Speed** no longer decides who goes first, so it needs a job: a creature takes 15% less damage from anything slower than it. The plan over the enemy already includes it.

### The numbers to start from

| | |
|---|---|
| Weak to a hit | 1.5 times |
| Resists a hit | 0.6 times |
| Move matches the user's type | 1.25 times |
| Guard broken | 1.5 times |
| Encouraged, Weakened | 1.5 times, 0.65 times |
| Flare, Pounce | 1.8 times |

Everything else in the damage sum stays as it is today. These come from the rough fight and stage 1 tunes them.

## The six fights in Chapter 1

| Fight | Enemies | Guard | What it's about |
|---|---|---|---|
| Coyle's lad | Tinclaw | 3 | The lesson. Wick and Rook only. |
| Wild Tinclaw | Tinclaw | 3 | Break its guard, then offer food. |
| Wild Haarmoth | Haarmoth | 3 | It keeps you Weakened. Sit still to befriend it. |
| Ferris | Haarmoth, two moves a round | 5 | Surviving two moves from one enemy. |
| Pike | Bellfry and Tinclaw | 3 each | The fight Vic has played. Pike shouts an order every other round. |
| Drownbell | Drownbell, two moves a round | 5 | The bell rings every other round and it hits harder. Rook can grab the rope. |

**Names.** Friends go by their own names and strangers by their kind, so Crumb can face Pike's Tinclaw. Story fights never use a kind everyone travels with, which is why Pike has a Bellfry.

**A full team.** Story fights are built for two. Each friend in reserve who can fight gives the enemies 5% more health and makes them hit 25% harder. Wild fights and the lesson don't change.

A lone enemy that matters gets **two moves a round**, otherwise three actions against one is no contest. Stopping it costs it one of the two, so it always does something. Enemies have more health than a befriended one of the same level: about 1.5 times in pairs, up to 2.5 times alone, and the numbers are in `battles.json`.

**Confront, fight by fight**

| Fight | Needs | Rook's move |
|---|---|---|
| Coyle's lad | Nothing yet | Greyed out |
| Ferris | "Working late", the kid's alibi | The kid says the whole crew was here all night. Were they? |
| Pike | Something Pike let slip just before: that he interviewed nobody, or that he gave Coyle the page | Offers to say it louder. Coyle is next door. |
| Drownbell | Having looked at the pulley | Holds the bell rope. It stops ringing until the fight ends. |

None of these repeats a scene or contradicts what follows it. The ways round Ferris and Drownbell without fighting stay as they are. Pike's scene needs one new line for his Tinclaw.

### Teaching it

Coyle's lad teaches one thing a round, only while it is true on screen:

1. "It's going for Wick." The plan, and that it has a number.
2. Study it, then hit the weakness. Guard.
3. There is enough effort for Black Flame. This fight starts at 0 effort so that lands in round 3.

Encourage and Patch up unlock in this fight, Cover with Gull, Confront at the first clue that fits.

## The screen

As in the rough fight: a large painting of whoever is acting, moves in a list, plans over the enemies, keys always visible. New pieces:

- **Switch** is the last row of a creature's list, under its moves.
- **Leave** sits beside End turn in wild fights.
- Each enemy's next move is a badge over its head: an icon, the damage and the face of whoever it hits. Vic picked this over words, damage shown on your own side and lines across the stage (14 December). A hit uses its type's icon. Guarding is a shield, sleep a closed eye, weakening a snapped fang. A half-filled ring means it is getting ready, a full one that it lands this round. Red means it takes 40% of somebody's health or knocks them out. Aiming at the enemy puts it in words in the panel ("Next: Pinch, 9 damage to Wick").
- Nothing over a fighter is said twice, and the badges only show while the player is choosing (Vic, 14 December: "way too cluttered"). During a move an enemy has its name, level, health, guard and condition, and nothing else.
- Enemies with two moves show both in one row, the second smaller. A move that hits both friends shows one number, the bigger, and both faces. A stopped move leaves the row. If nothing else is coming, its icon stays, crossed out.
- What an enemy is weak to and resists is in the panel, beside its name, for whoever is being aimed at.
- When Pike is about to shout or the bell is about to ring, Confront gets a "!" and its description says so.
- Every condition is a word, never only a colour.
- Names run in the order everyone is standing. End turn and Leave sit apart from them.
- A hit shows its damage and the guard it leaves on their own lines.
- K goes back, from a target to the moves and from the moves to whoever came before. A move plays the moment it's chosen, so it can't be taken back.
- The people behind a fight say a few things in passing, over their heads, once each. These never hold the fight up. See `remarks` in `battles.json`.

After a win everyone gets 30% of their health back, and a fainted friend gets up. A win has a short piece of music, Pike's is longer, and a new friend gets Wick's waltz. Drownbell's ends on its bell.

In the code, Study is still `read`, Encourage `steady`, Cover `call`, Call `whistle` and Weakened `Shaken`. A creature's one move when called is `favour` in `species.json`, or else its strongest.
- The enemies' half of a round takes six seconds at most, and J skips ahead.

The flat icons replace the old ones everywhere in the game.

## How hard it should be

Checked with `tools/balance.sh`, taught the new rules. First try, rested, required companions only:

| Player | Coyle's lad | Ferris, Pike, Drownbell |
|---|---|---|
| Always picks the strongest hit, ignores Rook and the plans | 70% or better | About 40 to 50% against Pike and Drownbell. Under 70% against Ferris. |
| Casual | 95% | About 80% |
| Plans ahead | 100% | 95% or better |

Three to five rounds each. A loss still heals the party and lets Rook try again at once. Vic's playtest outranks the numbers.

## How it gets built

The rough fight is thrown away. The real one replaces the old battle system in one go, so there are never two sets of rules.

| Piece | Job |
|---|---|
| `battle_rules.gd` | The rules, with no knowledge of the screen. Replaces `battle_engine.gd`. |
| `battle_plans.gd` | Picks enemy plans. Replaces `battle_ai.gd`. |
| `battle_hud.gd` | The screen. Split out of `battle_scene.gd`. |
| `battle_scene.gd` | Runs a fight: asks the player, asks the rules, plays the result. |
| `battle_stage.gd` | Grows from two fighters to four. |
| `moves.json`, `battles.json` | Costs, conditions, lists of enemies, health, guard, what Confront needs. |

Old saves keep working. Creatures keep their level and health. On loading, Wick gets Black Flame in place of Hold Fast and Gull learns Squall.

Four stages, each playable or testable at the end:

1. Rules, data and the balance tool. No screen. Win rates for all six fights.
2. The screen and the stage. Pike's fight for real.
3. The other five fights, the lesson, switching, befriending. Shared rewards.
4. Balance, full test run, Vic plays Chapter 1.

### What gets tested

- Every rule in this document has a test on the rules alone.
- A fight can never reach a point where no button does anything: thousands of random games.
- The number in the preview equals the number that lands.
- No enemy ever goes two rounds in a row without acting, whatever the player does.
- No single action repeated every round wins a fight.
- Old saves load. Every clue, creature and move a fight names exists.

## Left out on purpose

Items, equipment, Rook levelling up, three creatures on the field, choosing between clues in Confront, more combinations. Each can be added later without changing the rules above.
