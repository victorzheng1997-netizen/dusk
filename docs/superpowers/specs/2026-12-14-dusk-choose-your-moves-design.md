# Choosing moves | design

14 December 2026. By Claude, from Astra's [progression proposal](../../battle/progression.md). Vic chose page A and approved the four moves and the rules around them on 14 December. **Approved and built the same day.** Vic's playtest is still to come.

## Why

Fights reward planning, but there is nothing to plan between them. Friends should remember every move they learn, and the player should pick which four to bring.

**Not in this piece:** levels and experience, traits, moves taught by people, moves for Crumb and Brim. Those two know three each, so they have nothing to swap until they get theirs.

## The four moves

| Who | Move | Type | Effort | Power | Learned | What it does |
|---|---|---|---|---|---|---|
| Gull | Tailwind | Wind | Builds 2 | none | 11 | No attack. Adds 2 to the team's effort, up to the usual 5. |
| Wick | Behind Me | Nature | Costs 1 | none | 13 | Wick takes the hits meant for her partner this round and is Braced, so they do half damage. |
| Gull | Swoop | Wind | Costs 2 | 65 | 13 | One enemy. Ends Braced before it lands. |
| Wick | Kindle | Fire | Costs 2 | 42 | 14 | 1.8 times the damage to anything Burned, then the burn ends. |

- **Behind Me** follows the rules for Rook's Cover. It can't be used alone or when somebody is already covering, and it doesn't stop moves that hit everyone. Braced and Cover don't add up, as now.
- **Swoop** ends Braced even when the enemy resists Wind. The damage shown beforehand already counts that.
- **Kindle** on a burn is not one of the combinations, so it wears down no extra guard.
- Gull reaches 11 and Wick 13 after Ferris, fought or talked round. Gull reaches 13 after Drownbell. Wick reaches 14 after Drownbell, or after Pike if both wild creatures were fought.

## Rules

- A friend knows every move up to their level and forgets nothing. One to four go into a fight.
- A new move takes an empty slot if there is one. Otherwise it waits under "Also knows" with a gold marker until the player has looked at it.
- The win screen says "Wick learns Behind Me." The first time a move has no free slot, it adds "Choose moves on the Party page."
- Moves can be changed anywhere outside a fight, for free.
- At least one move must be an attack that builds effort. A swap that would remove the last one is refused: "Wick needs one attack that builds effort."
- Friends at Ada's keep learning. To change their moves, bring them along first.

## The page

Page A from the mockups, in the pause menu's style.

1. The Party page always has a cursor. Cross opens that friend's moves. Where friends can be traded, Triangle trades. Keys are J and I. Nothing changes when a newcomer asks who goes home.
2. The moves page lists the four "In fights" on the left and "Also knows" on the right. Pick one to leave out, then one to bring in. The panel beside them shows both: type, effort and what they do.
3. Circle goes back a step. The right list scrolls past six.
4. With nothing to swap in, the right list says "Nothing else yet."

## How it's built

**Approaches.** A, swapping one for another, was picked because it works like trading friends, shows both moves together and always leaves four. B, ticking four from one list, passes through three moves on the way and can't compare two.

| Piece | Change |
|---|---|
| `creature.gd` | `known` and `unseen` beside `moves`. Learning adds to `known`. One function makes a swap or says why not. |
| `battle_rules.gd` | Tailwind aims at its user, Behind Me sets the cover, Swoop ends Braced, Kindle spends a burn. The preview uses the same sums. |
| `moves.json`, `species.json` | The four moves and their levels |
| `pause_menu.gd`, a new `moves_view.gd` | The page |
| `game_state_data.gd` | What the win screen says |

**Saves.** The two new fields are optional, so the save version stays at 2 and Rook keeps their place. An old save gets every move its level has earned. The four in use stay as they were.

**Look and sound.** Start from pieces the game has: Swoop from Dive, Tailwind from Squall's leaves, Behind Me from Cover's step forward, Kindle from Ember Flick, with the same fireball stood on end where it lands. Filmed at gameplay speed, all four read without new art. Their sounds are borrowed too.

## Win rates

Tried in a throwaway copy, 600 playthroughs a row, resting, first try. New moves never equip themselves over an old one, so a player who ignores the page has today's numbers.

| Casual player | Pike | Drownbell |
|---|---|---|
| Wick and Gull, today | 99% | 92% |
| Tailwind for Peck | 98% | 86% |
| Behind Me for Low Growl | 99% | 86% |
| Both, with Tailwind for Mourning Cry | 99% | 83% |
| Swoop for Mourning Cry, given early | 98% | 94% |
| Kindle for Low Growl, given early | 98% | 90% |

A player who plans ahead wins both fights with every set tried. Casual players use support moves partly at random, which is why those rows dip. All stay above the 80% Vic accepted, so no enemy changes. The whole set of four at once, given early, drops casual to 72% at Drownbell. It can't happen on the required route in Chapter 1.

One case is worth watching: with all four friends, no rests and both Chapter 1 swaps, casual first tries at Pike go from 72% to 56%. Run it again with `tools/balance.sh --quick --moves=wick:lunge+ember_flick+behind_me+black_flame,gull:peck+gust+tailwind+squall`.

## Checks

- Every rule above has a test, including a swap that would remove the last builder.
- The damage shown equals the damage dealt for Swoop on a braced enemy and Kindle on a burn.
- Old saves load with the same four moves, position and facing.
- The page works on keyboard and controller, with one friend, four friends and somebody at Ada's.
- Thousands of random fights with random sets never get stuck.
- `tools/balance.sh` can try a set of moves, so these numbers can be run again.
