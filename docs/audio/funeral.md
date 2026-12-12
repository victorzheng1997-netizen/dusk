# Arrival and funeral Foley

All four recordings are listed as [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) on the source pages below. The Freesound edits use the site's high quality MP3 previews. The growl uses the original Ogg file. Each cue comes from one recording, with no generated audio or music.

## Recordings and edits

- **Bell**. Aeonemi recorded [Creepy church bell.mp3](https://freesound.org/people/Aeonemi/sounds/180329/) in Germany in 2012. Start at 0.220 s in the [recording](https://cdn.freesound.org/previews/180/180329_3356065-hq.mp3) and play at 86% speed. The first toll rings out alone. Roll off rumble below 72 Hz and fade the last 2.35 s before the next strike.
- **Bus**. pnwheeler recorded [Diesel bus pulling away](https://freesound.org/people/pnwheeler/sounds/831721/) on a Zoom H2 in Oaxaca in July 2023. Take the old bus's first acceleration from 2.590 s in the [recording](https://cdn.freesound.org/previews/831/831721_15729518-hq.mp3) at 93% speed. Cut sub-bass below 48 Hz, lift the engine around 380 Hz and fade it into the distance before the next gear.
- **Timber**. CheatinSloth recorded [Wooden Object Snapping](https://freesound.org/people/CheatinSloth/sounds/738787/) by breaking bamboo chopsticks on a Zoom H5n in 2024. Isolate one break from 46.635 s in the [recording](https://cdn.freesound.org/previews/738/738787_13230621-hq.mp3) at 75% speed. Roll off the top above 5.4 kHz and soft limit the initial crack to keep the quieter splinter sounds audible.
- **Warning**. bonebrah recorded [Dog Growl](https://opengameart.org/content/dog-growl) on a Pixel 4. Use the [original recording](https://opengameart.org/sites/default/files/dog-growl.ogg) from the start at 53% speed. Ease in over 115 ms, lift the low register around 235 Hz, soften frequencies above 1.35 kHz and fade out over 320 ms. Wick shares her voice with the [battle growl](battle.md) but here there is no second layer or cloth sound.

## Levels

Each file in `game/audio/foley/` is mono 44.1 kHz 16-bit PCM with zero-valued endpoints. The loudest 50 ms and sample peak are measured in dBFS before [Harbour Foley](foley.md) adds 8 dB. The last column estimates the peak of each isolated cue after that gain using 4x oversampling.

| File | Duration | Loudest 50 ms RMS | Sample peak | Peak after gain |
| --- | ---: | ---: | ---: | ---: |
| `bell.wav` | 6.2 s | -27.5 | -18.65 | -10.65 |
| `bus.wav` | 3.0 s | -29.5 | -18.13 | -10.12 |
| `timber.wav` | 0.6 s | -30.8 | -16.13 | -7.66 |
| `warning.wav` | 1.1 s | -31.2 | -22.23 | -14.23 |

Checks covered waveforms, frequency content and levels offline. Listening and in-game review are pending.
