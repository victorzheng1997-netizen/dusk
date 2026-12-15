# Battle speed

Vic approved this on 2026-12-14.

## Why

Sparring and rematches show the same moves again and again. Fights should be quicker to watch, while every choice stays at the normal pace.

## What the player gets

- **Battle speed** in Options, under Gameplay: Normal or Fast. Fast plays everything in a round 1.5 times as fast.
- **Hold to speed up** in Options, on by default. While it's on, holding Run (Shift, R2 or Square) plays the round 3 times as fast. Letting go returns to the chosen speed. Vic asked for it to be something players can turn off.
- Choosing moves, aiming and picking who comes in next always run at normal speed.
- The tutorial lines that wait to be read keep their normal time.
- Walking around, scenes and the prologue are never sped up. Speed goes back to normal when a fight ends.

## Approaches

1. **Speed up the game clock during rounds (chosen).** Godot's `Engine.time_scale` drives every tween, timer, animation and text hold in a fight, so all of it speeds up together and the timing between them stays the same. Music and sounds keep their pitch.
2. Shorten only the text holds. Moves and camera would still play at full length, so this saves little.
3. Skip animations outright. This loses the hits that make fights read, and the timing would come out uneven.

## Builder notes

- `BattleScene` sets `Engine.time_scale` every frame while a fight is on. It uses 1.0 while the HUD is choosing or replacing, or during a lesson. It puts the scale back to 1.0 when the fight ends and when the scene leaves the tree.
- New options are `battle_speed` ("normal", "fast") and `hold_speed` (bool), saved under `[battle]`.
- The speeds 1.5 and 3 are my picks, to tune in a clip.
