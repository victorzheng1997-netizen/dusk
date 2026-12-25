# Harbour Foley

The first 15 of the 36 sounds under `game/audio/foley/` use three [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) packs. All edits were made offline with FFmpeg and Python. The WAV files are the finished assets. No source archives or runtime processing tools are needed.

## Recordings

- **Fantozzi**, [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), sliced and submitted by qubodup. [Archive](https://opengameart.org/sites/default/files/Fantozzi-footsteps.7z) on OpenGameArt. The four FLACs used are `Fantozzi-StoneL2`, `Fantozzi-StoneR2`, `Fantozzi-StoneL1` and `Fantozzi-StoneR1`, in playback order.
- **rubberduck**, [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2). [Archive](https://opengameart.org/sites/default/files/sfx_100_v2.zip) on OpenGameArt. Files below omit the `sfx100v2_` prefix and `.ogg` extension.
- **Kenney Vleugels (Kenney.nl)**, [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects). [Archive](https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip) on OpenGameArt. Files below are from `OGG/`, with the `.ogg` extension omitted.

## Edits

| Cue | Material and treatment |
| --- | --- |
| `step_stone` | Kenney's `footstep05`, `footstep06`, `footstep09` and `footstep04` give the shoe its weight. Each is paired with the corresponding Fantozzi stone scuff, rolled off above 3.9 kHz. |
| `step_wood` | The same shoes, with much less stone texture. rubberduck's `footstep_wood_01` through `footstep_wood_04` supply the board resonance. |
| `paw` | Three short sections of Kenney's `cloth3` over a sped-up, softened `hit_02` from rubberduck. |
| `two_taps` | Two separate folds of Kenney's `cloth2` over rubberduck's low-pass filtered `hit_02`. The second tap falls slightly softer and lower. Both are in one clip, about 211 ms apart. |
| `chain` | rubberduck's `metal_hit_01` pitched down for the main knock, `metal_06` for the first clink, then two progressively quieter pieces of Kenney's `metalClick`. |
| `paper` | Kenney's `bookFlip3` slowed down and layered with `bookOpen` for the page settling. |
| `confirm` | A short, filtered `bookOpen` and the second click of `metalClick`, both by Kenney. |

Each mix was trimmed, filtered, faded at the edges, balanced by the loudest 50 ms and soft limited before conversion to mono 44.1 kHz 16-bit PCM. Sample peaks range from -29.52 to -15.81 dBFS. Playback rotates takes independently per cue. One call to `play_cue("two_taps")` plays the complete gesture.

## Ada's clock

Both Freesound pages list CC0 1.0. The edits use the high quality MP3 previews.

- **Winding.** `foley/clock_wind.wav` is two turns of the key from Gerent's [clockKey-cranking-winding](https://freesound.org/people/Gerent/sounds/558732/), at 2.9 to 3.53 s and 6.05 to 6.68 s, with 120 ms between them. Filtered below 160 Hz and above 9 kHz, 12 dB quieter.
- **Ticking.** `clock.ogg` is four full swings from janacp's [Pendulum clock](https://freesound.org/people/janacp/sounds/253997/), at 0.2445 to 4.875 s, folded to mono and raised 10 dB. It loops in the cottage kitchen once Rook winds the clock (`clock_wound`).

Levels were measured in a recorded playthrough. The balance still needs a listening check.

## The driver's whistle

SpliceSound's [Short call whistles.wav](https://freesound.org/people/SpliceSound/sounds/188221/) is listed as CC0 1.0 and described as whistles for calling a dog. The edit uses the high quality MP3 [preview](https://cdn.freesound.org/previews/188/188221_1480854-hq.mp3).

- `foley/whistle.wav` joins two of the whistles, 0.17 to 0.53 s and 7.31 to 7.64 s (the second 2 dB quieter), with 110 ms between them. Each has a 10 ms fade in and an 80 ms fade out. Filtered below 350 Hz and above 7.5 kHz, then set to a peak of -15.2 dBFS, mono 44.1 kHz 16-bit PCM.
- It plays when the driver whistles before the Marsh Road fight, each time he whistles during it, and when the fight ends with him still whistling (`helper.sound` in `battles.json`).

## Chapter 6 contact Foley

All three WAV files below are built offline from CC0 recordings already credited in `CREDITS.md` (ValentinPetiteau's glass contact, Kenney's cloth/click/book flips, Sandwichbill's door creak and Écrivain's coastal wind), rendered as mono 44.1 kHz 16-bit PCM with zero-valued endpoints.

| File | Material and treatment | Duration | Loudest 50 ms RMS | Sample peak | Peak after +8 dB (4x) |
| --- | --- | ---: | ---: | ---: | ---: |
| `glasses.wav` | `glass.wav` sped up to 165% (420 Hz to 6.2 kHz, trimmed to 0.19 s) layered with a soft cloth touch from `paw_1.wav` (+14 ms) for spectacles set gently on wood. | 0.22 s | -34.9 | -20.20 | -12.20 |
| `door_wind.wav` | Soft latch click from `confirm.wav`, a quiet wood start from `creak.wav` (0.78 to 1.18 s) and a 1.16 s coastal wind gust cut from `wind.ogg` (1.00 to 2.18 s, 120 Hz to 4.5 kHz) with a smooth swell and exhale. | 1.25 s | -29.4 | -22.00 | -13.91 |
| `paper_soft.wav` | `paper.wav` slowed to 82%, band-limited 140 Hz to 4.2 kHz, eased in over 35 ms and out over 115 ms for the final map fold. | 0.30 s | -39.3 | -22.60 | -14.55 |

Three short procedural cues in `game/prologue/call_sounds.gd` complete the Chapter 6 set (`ward_bell`, 0.94 s five-strike wire-pulled call bell; `drip`, three seeded puddle-drop variants; `pencil_mark`, 0.24 s single graphite stroke).

## Chapters 7 and 8

Six more files, built offline on 21 December 2026 from CC0 clips already in the game and credited in `CREDITS.md`. All are mono 44.1 kHz 16-bit PCM.

| File | Material and treatment | Duration | Loudest 50 ms RMS | Sample peak |
| --- | --- | ---: | ---: | ---: |
| `stamp.wav` | Two heavy front feet: `impact_weak`, `step_wood_4` and `step_stone_2`. The fight's warning uses it too, in place of the borrowed `kiln_heave`. | 0.95 s | -25.0 | -16.3 |
| `car_away.wav` | `bus.wav` sped up to 122% and low-passed for a car leaving up the hill. | 2.46 s | -31.5 | -21.0 |
| `bus_outside.wav` | `bus.wav` heard through a wall. | 3.00 s | -34.0 | -24.5 |
| `launch_away.wav` | `bus.wav` slowed to 86% with a putter, over water from `quay.ogg`. | 4.20 s | -31.5 | -20.3 |
| `mugs.wav` | Two contacts from `glass.wav` softened with the cloth from `paw`. | 0.62 s | -32.5 | -19.1 |
| `letterbox.wav` | A van door from the impact and timber clips, then the flap from `chain` and the drop from `paper_soft`. | 1.50 s | -29.5 | -19.5 |

The music for each part of the last chapter is chosen in `_quay` in `game/audio/score.gd`.
