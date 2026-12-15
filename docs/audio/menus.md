# Menu sounds

Four short clicks under `game/audio/ui/` answer presses in every menu: the title, the pause menu and its pages, dialogue choices, the case file and the fight menu. `Controls.click(kind)` plays them on the Effects level, over a paused world and over fights at any speed. Page turns in the case file and the Field Guide keep their paper rustle instead.

They come from two [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) packs already used for the [harbour Foley](foley.md): Kenney Vleugels' [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) (files from `OGG/`) and rubberduck's [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) (names omit `sfx100v2_`). All edits were made offline with FFmpeg. The WAV files are the finished assets.

| Kind | When | Material and treatment | Peak |
| --- | --- | --- | --- |
| `move` | The cursor moves, a tab or a setting changes | The first click of Kenney's `metalClick` (75 to 135 ms), high-passed at 900 Hz. 60 ms. | -25.5 dBFS |
| `choose` | Something is picked, or the pause menu opens | The first 200 ms of Kenney's `bookPlace3`, band-limited to 150 Hz to 4.5 kHz, with the `move` click at half level on top. | -18 dBFS |
| `back` | Back, or a menu closes | Kenney's `bookFlip3` from 20 to 200 ms, band-limited to 400 Hz to 7 kHz. | -19 dBFS |
| `refuse` | A press that can't be done, next to the words that say why | rubberduck's `wood_04`, first 160 ms, slowed to 0.78 for a duller knock and low-passed at 2.2 kHz. | -19 dBFS |

All are mono 44.1 kHz 16-bit PCM and play at 0 dB, below the dialogue voice (about -16 dBFS) and the footsteps (about -12 dBFS). For a new menu, call `Controls.click` right where it reads the press, never from code that also runs without one.
