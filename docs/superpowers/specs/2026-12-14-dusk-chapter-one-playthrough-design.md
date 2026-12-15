# Chapter 1 playthrough bot

Vic approved this on 2026-12-14 ("go with both players and build it").

## Why

Chapter 1 is tested in sections: the funeral, the homecoming, the inn, the marsh and the cannery. Each section starts from a save set up by hand. Nothing plays from New Game to the cannery reveal in one go, so a break between sections can go unnoticed. Examples are a missing flag, a door that never opens or a save that won't continue. The bot should find that kind of break before Vic's playtest and keep finding it as Chapter 2 grows.

## What it does

- `tools/playthrough.sh` starts New Game at the title and plays to `chapter1_complete`.
- It walks with the movement keys and presses confirm at people, things and doors. It never teleports or sets a flag by hand. Talking and fights go through ShotDirector, as in the slice bot.
- **Two players:**
  - **Hasty** takes the shortest path to the ending.
  - **Thorough** takes the optional talks, befriends Tinclaw and Brim, rests at the inn and loses one fight. It also quits and continues at every autosave.
- **Report:** pass or fail for each player, where it got stuck if it did, and the time each section took.
- `--film` records the run as a clip through the existing capture path.

## Goals and non-goals

- Goal: one unbroken run per player, from the title to the end of the chapter, that fails loudly when a real player would be stuck.
- Non-goal: checking how scenes look or read. The section tests and shot lists already do that.
- Anti-goal: a bot that passes because it took a shortcut a player can't take, such as a teleport, a flag set by hand or a scene started by calling it directly.

## Approaches

1. **One long bot test, outside the normal suite (chosen).** It reuses the slice bot's walking and harbour_nav's routes on every map, plus ShotDirector for talking. `tools/playthrough.sh` runs it through the test runner with a filter, so `dev.sh` stays fast.
2. Chain the existing section tests. They start from saves set up by hand, which is the gap this is meant to close.
3. A shot list that drives the whole chapter. Shot lists use teleports and flag steps, and they report "stuck" but don't fail on wrong story state.

## Builder notes

- Prologue parts and the funeral are cutscene-driven. The bot presses through them the way the funeral tests do, choosing a goodbye.
- Fights use ShotDirector's battle step with the pilot. Pike and Drownbell can be avoided peacefully, and the thorough player tries the peaceful route for Drownbell.
- The test runs from `tools/playthrough.sh`, kept out of `dev.sh` by a name prefix that the default run skips.
