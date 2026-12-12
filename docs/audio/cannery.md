# Cannery exterior and office

All six source pages list [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The mix uses the original OpenGameArt MP3 and high quality Freesound previews. All layers come from recordings. No dialogue or music was added.

## Exterior

Play `game/audio/cannery.ogg` from zero on repeat. The full loop is 46 seconds of stereo 44.1 kHz Vorbis at quality 5.

- **Machinery.** XiiiSamples recorded [Factory.wav](https://freesound.org/people/XiiiSamples/sounds/382269/) at night from a distance with a Zoom H1. Take 26 to 68.64 s of the [preview](https://cdn.freesound.org/previews/382/382269_7109435-hq.mp3) at 82% speed. High-pass at 65 Hz, lift the bass by 4 dB at 220 Hz and low-pass at 3.9 kHz.
- **Water.** RandomMind recorded [Sea and river wave sounds](https://opengameart.org/content/sea-and-river-wave-sounds) on the Vistula. Take 68 to 120 s of [VistulaShort_0.mp3](https://opengameart.org/sites/default/files/VistulaShort_0.mp3), also used at the [quay](harbour.md). High-pass at 115 Hz and soften the waves with low-pass filters at 3.35 and 4.3 kHz.
- **Chain.** SecureSubset's [Metal Chain Moving](https://freesound.org/people/SecureSubset/sounds/797655/) is already pitched down an octave. Take the quieter clinks at 1.43 to 2.32 s and 4.94 to 6.04 s of the [preview](https://cdn.freesound.org/previews/797/797655_16752880-hq.mp3). Play at 96% and 86% speed, filtered between 165 Hz and 4.7 kHz, slightly left at 10.21 and 31.86 s.
- **Ironwork.** alan3809 recorded a steel hammer on a blacksmith's anvil in [Anvil Strikes_5.wav](https://freesound.org/people/alan3809/sounds/103071/). Take 1.1 s from 3.12, 5.90 and 15.55 s of the [preview](https://cdn.freesound.org/previews/103/103071_1703470-hq.mp3) at 69% speed. High-pass at 130 Hz and low-pass at 2.3 and 3.15 kHz. Place the strikes slightly right at 17.86, 19.18 and 39.86 s.

For the machinery and water, blend the last six seconds into the first six with equal power crossfades. Balance the channels of each layer and set the water 4.1 dB below the machinery by RMS. Soft limit the metal accents separately. The file begins 42,163 frames before the crossfades start.

The decoded loop measures **-24.04 dBFS RMS** with a sample peak of -7.18 dBFS across 2,028,600 stereo frames. The sample changes at the join are -59.70 dBFS left and -62.08 right. Changes in the surrounding 100 ms measure -44.40 and -44.02 dBFS RMS.

## Office Foley

- **Door.** Sandwichbill recorded an old wooden door opening slowly in [Wooden Creaking Door](https://freesound.org/people/Sandwichbill/sounds/842232/). Use 0.07 to 2.63 s of the [preview](https://cdn.freesound.org/previews/842/842232_18288215-hq.mp3) at the original speed. Filter between 82 Hz and 5.9 kHz, lift 320 Hz by 2 dB and fade in over 65 ms and out over 260 ms.
- **Ledger.** Use 0.02 to 1.34 s of the [preview](https://cdn.freesound.org/previews/151/151221_140737-hq.mp3) of OwlStorm's [Page Turn (2)](https://freesound.org/people/OwlStorm/sounds/151221/). Slow the leaf to 88% speed and lift 275 Hz by 3 dB to give it weight. Filter between 94 Hz and 7.6 kHz. Fade in over 18 ms and out over 180 ms.

Both files in `game/audio/foley/` are mono 44.1 kHz 16-bit PCM with zero endpoints. Levels are in dBFS. The last column estimates the isolated peak at 4x oversampling after the Foley player's +8 dB gain.

| File | Duration | Loudest 50 ms RMS | Sample peak | Peak after gain |
| --- | ---: | ---: | ---: | ---: |
| `creak.wav` | 2.56 s | -29.4 | -20.69 | -12.68 |
| `page.wav` | 1.50 s | -30.6 | -17.64 | -9.60 |

Offline checks covered spectrograms, decoded levels, loop continuity and WAV endpoints. Listening and in-game review remain pending.
