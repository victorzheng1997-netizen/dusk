# Inn ambience and Foley

All four Freesound pages below list [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The edits use the recordists' high quality MP3 previews. They supply the inn effects. The [score](../../game/audio/score.gd) plays The Bard's Tale in the taproom.

## Room and hearth

- **Voices.** richwise recorded [Very Busy Bar](https://freesound.org/people/richwise/sounds/497421/) in Southampton in 2019 and reports no music and no easily followed conversation. Use 8.25 to 40.25 s and 46.5 to 58.5 s of the [preview](https://cdn.freesound.org/previews/497/497421_1481531-hq.mp3) with a two-second equal power crossfade to skip a louder group of voices. Filter below 145 Hz, roll off the top with low-pass filters at 780, 880 and 1020 Hz, then play at 87.5% speed. Smooth the volume over one-second intervals to keep the voices in the background.
- **Fire.** Davor recorded [Fire crackling in fireplace](https://freesound.org/people/Davor/sounds/382616/) on a Zoom H1. Use 3 to 51 s of the [preview](https://cdn.freesound.org/previews/382/382616_7094269-hq.mp3). Cut rumble with high-pass filters at 105 and 75 Hz, lift the treble by 3.5 dB at 1.55 kHz and roll off above 10 kHz. Raise the level by 14 dB and limit the sharpest pops to -10.46 dBFS before mixing.

For each 48 s layer, blend the last four seconds into the first four with an equal power crossfade. Balance the stereo channels and place the file boundary at a quiet point in the continuous mix. Play the entire file on repeat from zero.

`game/audio/inn.ogg` is 44 s of stereo 44.1 kHz Vorbis at quality 4. The decoded mix measures **-23.07 dBFS RMS** before game attenuation, with a sample peak of -6.49 dBFS. At the loop boundary the step between samples measures -50.7 dBFS left and -71.6 dBFS right, below the typical sample change in the surrounding 100 ms.

## One-shots

- **Glass.** ValentinPetiteau recorded [Glass on wood table](https://freesound.org/people/ValentinPetiteau/sounds/610391/) on a Zoom H5. Take the first contact from 0.345 s in the [preview](https://cdn.freesound.org/previews/610/610391_10443988-hq.mp3) at 94% speed. Filter below 80 Hz and above 9.2 kHz, lift the clink by 2.5 dB at 2.7 kHz and fade the last 150 ms.
- **Bedding.** Ashe Kirk (OwlStorm) recorded a down duvet in [Blanket Movement 5](https://freesound.org/people/OwlStorm/sounds/320143/) on a Zoom H4n. Take the rustle and softer settling sound from 3.65 s in the [preview](https://cdn.freesound.org/previews/320/320143_140737-hq.mp3). Fold to mono, cut rumble at 125 and 95 Hz, roll off above 7.9 kHz and play at 92% speed. Fade in over 79 ms and out over 240 ms.

Both files in `game/audio/foley/` are mono 44.1 kHz 16-bit PCM with zero-valued endpoints. RMS and sample peaks are in dBFS before the Foley player's +8 dB gain. The final column estimates each isolated peak after gain with 4x oversampling.

| File | Duration | Loudest 50 ms RMS | Sample peak | Peak after gain |
| --- | ---: | ---: | ---: | ---: |
| `glass.wav` | 0.44 s | -30.8 | -15.97 | -7.96 |
| `bedding.wav` | 0.92 s | -32.5 | -19.72 | -11.72 |

Offline checks covered decoded levels, frequency content and loop continuity. Speech intelligibility and the in-game balance still need a listening check.
