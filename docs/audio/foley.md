# Harbour Foley

The 15 one-shots under `game/audio/foley/` use three [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) packs. All edits were made offline with FFmpeg and Python. The WAV files are the finished assets. No source archives or runtime processing tools are needed.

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
