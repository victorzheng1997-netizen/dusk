# Showing what Rook can examine

Approved by Vic on 12 December 2026 ("yes build the twinkle") and built in
`game/world/examine_cues.gd`. Vic asked for this on 12 December 2026: "right
now its kinda just click on random stuff until you actually get something".

**Why:** players should spend their time reading and thinking, and stop
guessing which furniture works. The only prompt today sits in the bottom
right corner and waits until Rook stands still, facing the right thing.

## Approaches

| Approach | Trade-off |
| --- | --- |
| Prompt on the object | Clear, but players still have to wander to find things. |
| Glint on the object | Shows where to go. Too strong and a room feels like a checklist. |
| Hold a button to reveal everything | Clean screen, but easy to miss or to hold all the time. |

Vic chose the prompt and the glint together, then saw two glints in Ada's
kitchen and picked "just the twinkle". The outline and the sliding light
are dropped.

## What players see

- **Across the room:** nothing. The art stays clean.
- **Within about three steps:** a small cream twinkle on each object that
  has something new to say. It fades in and out with distance.
- **Within reach:** "Z Examine" floats above the object, person or door. It
  shows while walking too, and replaces the corner prompt. The wording stays
  as it is now: Examine, Talk, Rest, Approach or the name of the place. The
  inn regulars' chatter says Listen.
- **After a look:** the twinkle stops. The prompt still works.
- **When the story changes what an object says:** the twinkle comes back.
- During conversations, menus and battles, neither shows.

## Rules

- People, creatures, stairs and doors get the prompt and no twinkle. Ada's
  grave gets none either.
- Clues look the same as everything else. The game never hints which
  object matters.
- The twinkle follows the same rules in every area, including the prologue.
- What Rook has already looked at is saved. Older saves still load, and
  everything in them twinkles until it is looked at again.

## How it works

- One new script owns both the twinkle and the prompt. It reads the same
  target the Z key uses, so the prompt can never disagree with the press.
- Each object has one hand-placed twinkle point, listed in one table. The
  maps do not need rebuilding.
- To tell if an object has something new, the game reads its scene ahead on
  a copy of the save and remembers the words. If they would differ from
  what they were after the last look, it twinkles. The check runs when a map
  opens and after each conversation, never every frame.

## Checks

- Every object that can be examined has a twinkle point on screen.
- It twinkles before a look, stops after, survives a save and returns when
  a story flag changes its words.
- The prompt stays on screen, clear of the edges, from every side.
- Reading ahead never changes flags, clues, party or experience.
- A clip of each area for Vic, and the benchmark stays at 60 fps.

## Left for later

Wick sniffing out a missed object when a player is stuck. A setting to turn
the twinkle off, if playtests ask for one.
