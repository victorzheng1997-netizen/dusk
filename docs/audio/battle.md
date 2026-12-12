# Battle Foley

Call `play_cue` on the battle's `BattleFoley` node with the move ID at the start of windup. The launch is about 160 ms into the gesture. Play `impact` separately at contact so that the timing can follow the animation and a miss can end with air alone. Use `miss` for a failed move and `faint` when the creature falls. Four players share the Effects bus and let the sounds overlap. Freeing the node stops them all.

## Recordings

All four OpenGameArt listings specify [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The mixes use only recorded effects. There is no music or generated audio.

- **K** denotes Kenney Vleugels (Kenney.nl), [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects). The [archive](https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip) also contains the CC0 license. Names below omit `OGG/` and `.ogg`.
- **R** denotes rubberduck, [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2). Names from the [archive](https://opengameart.org/sites/default/files/sfx_100_v2.zip) omit `sfx100v2_` and `.ogg`.
- **bonebrah**, [Dog Growl](https://opengameart.org/content/dog-growl), 2023. The author recorded their dog on a Pixel 4. [Original OGG](https://opengameart.org/sites/default/files/dog-growl.ogg).
- **Rango Mango**, [Solo Seagull Sound Effects](https://opengameart.org/content/solo-seagull-sound-effects), 2019. The uploader cut the calls from a [video](https://www.youtube.com/watch?v=Nm4gg6GBBcc&t=126s) and reports permission to share and use them commercially. The mix uses [Seagull Ambient 7.wav](https://opengameart.org/sites/default/files/Seagull%20Ambient%207.wav).

## Edits

| Cue | Length | Source layers and timing |
| --- | ---: | --- |
| `ember_flick` | 450 ms | K `cloth4` and R `stones_01` start the flick. R `air_03` at half speed carries the flare. K `bookFlip3` and sped-up R `stones_03` crackle at launch. |
| `lunge` | 372 ms | K `footstep02` pushes off, then K `cloth1` swells over R `air_02` at 48% speed. The rush ends just as the creature reaches its target. |
| `low_growl` | 658 ms | K `cloth3` leads into the first 474 ms of Dog Growl at 76% speed. A second layer from the same growl enters 54 ms later at 52% speed, rolled off above 660 Hz. |
| `hold_fast` | 425 ms | K `footstep03` and `handleSmallLeather` tighten into a planted second step. R `wood_hit_02` at 76% speed gives K `footstep04` weight. |
| `pinch` | 316 ms | R `metal_03` opens the claw. A brief gap precedes the snap of R `stones_02`, `switch_02` and `wood_hit_03`, staggered from 119 to 154 ms. |
| `brine_spray` | 472 ms | R `footstep_wet_03` gathers water. A swell from 392 to 851 ms of R `loop_water_03` carries a slower `footstep_wet_01` and a faster `footstep_wet_02` for the droplets. |
| `shell_up` | 593 ms | R `stones_03` and `metal_05` scrape together. K `bookClose` shuts the shell over a low ring from R `metal_hit_01` at 66% speed. |
| `peck` | 255 ms | K `bookFlip2` and `cloth2` frame two short knocks from R `wood_hit_03` and `wood_hit_02`. R `hit_03` sharpens the second knock at 166 ms. |
| `gust` | 550 ms | K `cloth2`, `bookFlip2` and `cloth1` make the wing beats. R `air_01` at 32% speed swells underneath, with a higher tail from R `air_03`. |
| `mourning_cry` | 825 ms | K `cloth3` under the gull call from 102 to 666 ms at 74% speed. A quieter repeat of its falling end enters at 305 ms at 60% speed. Both layers have the shrill upper frequencies rolled off. |
| `impact` | 258 ms | R `hit_01` and `hit_03` start together with K `bookPlace3` just behind. K `dropLeather` softens the landing. |
| `miss` | 316 ms | A reversed cut of R `air_03` turns into a slower forward pass across K `cloth4`. There is no knock. |
| `faint` | 762 ms | K `cloth1` gives way to slowed `dropLeather` and `bookPlace1` around 260 ms. A quieter fold of K `cloth3` settles last. |

FFmpeg and Python were used offline to cut, resample, filter, fade, layer and soft limit the recordings. The finished files in `game/audio/battle/` are mono 44.1 kHz 16-bit PCM. The loudest 50 ms of each move measures between -32.0 and -28.5 dBFS RMS before playback. Impact reaches -26.6 dBFS RMS and a miss reaches -32.3. Sample peaks across all cues range from -22.9 to -15.0 dBFS. The players add 8 dB, matching [Harbour Foley](foley.md).
