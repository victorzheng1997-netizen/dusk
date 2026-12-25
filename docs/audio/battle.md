# Battle Foley

Call `play_cue` on the battle's `BattleFoley` node with the move ID at the start of windup. The launch is about 160 ms into the gesture. Play `impact` separately at contact so that the timing can follow the animation. Use `faint` when the creature falls. Six players share the Effects bus and let the sounds overlap. Freeing the node stops them all.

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
| `faint` | 762 ms | K `cloth1` gives way to slowed `dropLeather` and `bookPlace1` around 260 ms. A quieter fold of K `cloth3` settles last. |

FFmpeg and Python were used offline to cut, resample, filter, fade, layer and soft limit the recordings. The finished files in `game/audio/battle/` are mono 44.1 kHz 16-bit PCM. The loudest 50 ms of each move measures between -32.0 and -28.5 dBFS RMS before playback. Impact reaches -26.6 dBFS RMS. Sample peaks across all cues range from -22.9 to -15.0 dBFS. The players add 8 dB, matching [Harbour Foley](foley.md).

## Bold moves

Mixed on 13 December 2026 from existing battle cues and the funeral [bell](funeral.md). No new recordings.

| Cue | Length | Source layers and timing |
| --- | ---: | --- |
| `black_flame` | 1.15 s | `low_growl` reversed at 72% speed draws in. `ember_flick` at 55% and `banked_coal` at 62%, both rolled off on top, leave with the flame at 300 ms. |
| `squall` | 1.05 s | Three passes of `gust` at 80%, 110% and 62% speed, with a thin layer of `brine_spray` for the rain. |
| `climb` | 500 ms | `gust` at 135% for the wing beats, then a light push from `lunge`. |
| `dive` | 500 ms | `gust` speeding up from 100% to 260% as it falls, then `slate_charge` at 360 ms. |
| `deep_breath` | 750 ms | `gust` and `undertow` reversed and darkened. |
| `toll` | 2.2 s | The funeral bell at 82% speed from 220 ms, over a low bed of `undertow` and `low_growl`. |
| `shelter` | 850 ms | `shell_up` twice, 90 ms apart and slower each time, with `hold_fast` for the weight. |
| `thick_fog` | 1.4 s | `gust` at 42% speed under a reversed copy at 50%, both dark and slow to rise. |

The loudest 50 ms of each measures between -32.6 and -29.2 dBFS RMS.

`impact_strong` (620 ms, -23.9 dBFS) replaces `impact` when a hit finds a weakness: `impact` at 82% speed, the snap from `pinch` twice, a bright scrape of `shell_up` and a low `slate_charge`. `impact_weak` (240 ms, -32.1 dBFS) is for a resisted hit: `impact` and `hold_fast` with everything above 700 Hz rolled off.

## A sound for every move

Eighteen moves borrowed another move's sound until 21 December 2026. Opus cut nine for wind, nature and dark, and Astra nine for fire, ice, rock and steam. A test keeps any two moves from sharing a clip. Every Freesound page was checked for CC0 1.0, and the edits use the high quality MP3 previews. **G** is a clip already in `game/audio`.

| Cue | Length | Recordings | Treatment |
| --- | ---: | --- | --- |
| `springheel` | 620 ms | MathewGuerrero, [LeavesRustling](https://freesound.org/people/MathewGuerrero/sounds/838833/). Emerare, [HAND-LEAF-CRUNCH](https://freesound.org/people/Emerare/sounds/447731/). DJT4NN3R, [whoosh_short_mid](https://freesound.org/people/DJT4NN3R/sounds/449996/). G `step_wood_2` | A crouch in leaves, a thump at 180 ms as it kicks off, air to contact, then feet settling |
| `thornbound` | 540 ms | lukabea, [Branch Crack](https://freesound.org/people/lukabea/sounds/660471/). giddster, [Walking on twigs](https://freesound.org/people/giddster/sounds/437362/). Leaf crunch as above | Four cracks closing up from 60 to 330 ms, over a tearing of leaves |
| `tailwind` | 1.05 s | domBanks, [Dragon Wing Flap](https://freesound.org/people/domBanks/sounds/362405/). dkaufman, [wind through trees](https://freesound.org/people/dkaufman/sounds/223640/). Leaves as above | One low wingbeat, then a long lift of wind with leaves in it |
| `behind_me` | 620 ms | G `paw_1` to `paw_3`, `step_wood_4` and `chain`. CHallSmith, [Flag Rustle 1](https://freesound.org/people/CHallSmith/sounds/870601/) | Three quick steps, Wick's name tag, and a planted foot at 370 ms |
| `swoop` | 600 ms | anebulafont, [Large bird wing flutter](https://freesound.org/people/anebulafont/sounds/651753/). Sadiquecat, [Plastic Hanger 2](https://freesound.org/people/Sadiquecat/sounds/802490/). Wind and whoosh as above | Wings fold at 90 ms, near silence, then air speeding up to 400 ms and gone before the hit |
| `downdraft` | 950 ms | The wing flap and wind above | Two slow beats at 130 and 440 ms, the second at 80% speed |
| `drowse` | 1.45 s | The bird's wing and wind above. newtad1, [brushing leaves with hand](https://freesound.org/people/newtad1/sounds/836390/) | Three wingbeats, each slower and softer, sinking into dark wind |
| `snatch` | 560 ms | Leaves, flag, leaf crunch and brushing, as above | A dart, a snap of cloth at 270 ms and a fistful of leaves at 360 ms |
| `scatterseed` | 920 ms | REACTORFACTORY, [Seed in Envelope Shake](https://freesound.org/people/REACTORFACTORY/sounds/531829/). lucasfuchs, [Pouring grain or seeds](https://freesound.org/people/lucasfuchs/sounds/556974/). Whoosh as above | A shake, a throw at 240 ms, then seeds pattering down from 420 ms |
| `cinder_scatter` | 580 ms | TheWoodlandNomad, [Fire Crackle and Flames 002](https://freesound.org/people/TheWoodlandNomad/sounds/363092/) | A handful gathers, then four spits, each quieter, from 140 to 440 ms |
| `smouldercoat` | 940 ms | The fire above. kingsrow, [Whoosh02](https://freesound.org/people/kingsrow/sounds/181578/) | Slowed crackle over a low push of air, settling from 350 ms |
| `kindle` | 560 ms | The fire and Whoosh02 above | Breath drawn in, then gas catching at 220 ms |
| `scalding_jet` | 590 ms | 15GPanskaSupsakPatrik, [01_Boiling_Water](https://freesound.org/people/15GPanskaSupsakPatrik/sounds/461213/). JustineOu, [steam](https://freesound.org/people/JustineOu/sounds/672248/) | Boiling slowed to 74% builds, and steam lets go at 130 ms |
| `echo_chamber` | 680 ms | alienistcog, [metal-bowl-long-decay](https://freesound.org/people/alienistcog/sounds/124403/) | A bowl reversed into a strike at 135 ms, with darker reflections at 270 and 410 ms |
| `pry` | 400 ms | The bowl above. ingudios, [Metal Creak 4](https://freesound.org/people/ingudios/sounds/119468/). EagleStealthTeam, [Creaking Metal Desk](https://freesound.org/people/EagleStealthTeam/sounds/172158/). j_p_higgins, [Ice Crack 1](https://freesound.org/people/j_p_higgins/sounds/262635/) | A wedge in, metal straining from 45 ms, a pop at 250 ms |
| `rime_shove` | 420 ms | northern87, [Ice cracking](https://freesound.org/people/northern87/sounds/369982/). Ice Crack 1 above | A slow, dark crack for the shoulder at 130 ms, with frost on top |
| `rime_swell` | 720 ms | The same ice | Reversed cracks draw in and crystallise at 530 ms |
| `breaker_wall` | 870 ms | The same ice. nofeedbak, [one gentle wave crash](https://freesound.org/people/nofeedbak/sounds/431851/) | A fracture at 205 ms, a wave under it, and the wall breaking at 380 ms |

The loudest 50 ms of each measures between -31.0 and -28.6 dBFS RMS, with `rime_shove` at -26.9 and `breaker_wall` at -25.0. Sample peaks stay under -15 dBFS. Levels, timing and spectra were measured. Neither model could listen.

## Missing sources

[BattleFoley](../../game/audio/battle_foley.gd) plays six cues whose original recordings have yet to be identified. Their file names are `banked_coal`, `kiln_heave`, `marsh_snare`, `undertow`, `bramble_rush` and `slate_charge`. Their source licenses are unconfirmed. Decided 24 December 2026: remake the six from recordings listed on this page, then the cues mixed from them (`black_flame`, `dive`, `deep_breath`, `toll` and `impact_strong`). Somebody needs to listen before they go in.
