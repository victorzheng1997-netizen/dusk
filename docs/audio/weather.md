# Weather and city sound

Rain on Laundry Row, the city street at dawn, and wind and gulls on the coast.
See the [design](../superpowers/specs/2026-12-15-dusk-rain-dawn-sound-design.md).
All three recordings are [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
Every loop is Vorbis quality 4 at 44.1 kHz, normalised to about -20 LUFS like `quay.ogg`.

- **Rain on the window** (`rain_window.ogg`). alxl, [rain on window loop](https://opengameart.org/content/rain-on-window-loop). The 10.9 s file already loops. Filter at 90 Hz and 11 kHz, take off 3.5 dB.
- **City street** (`city_street.ogg`). Pfannkuchn, [Early Summer Morning Ambience with Birds, Berlin](https://freesound.org/people/Pfannkuchn/sounds/457616/), about 4 am between old residential blocks. Use 30 to 94 s of the [preview](https://cdn.freesound.org/previews/457/457616_627541-hq.mp3). Filter at 70 Hz and 9 kHz, light FFT denoise (10 dB), add 35 dB, limit, and blend the last 4 s into the first with an equal power crossfade.
- **Wind** (`wind.ogg`). Écrivain, the `wind.ogg` layer of [Icy Heights](https://opengameart.org/content/icy-heights). Filter at 60 Hz, add 2.7 dB, and blend the last 3 s into the first.
- **Distant gull** (`gull_far.ogg`). Rango Mango's [Seagull Ambient 7.wav](https://opengameart.org/content/solo-seagull-sound-effects), already credited for Mourning Cry. Band-limit to 450 Hz to 3.8 kHz, add two soft echoes at 180 and 340 ms, fade the tail. Played at random pitch (0.88 to 1.06) and -30 to -22 dB, 9 to 25 s apart, never while Rook talks.

## The mix

`HarbourSound.dress_streams()` picks the bed and the weather from the flags each place sets in `tune()`. The city street replaces the sea on the city walk. Laundry Row hears the rain instead of the sea: about -9 dB in the quiet beats, 5 dB lower under dialogue. The quay and the churchyard hill add wind under the sea (-16 dB on the quay, -13 on the hill, 5 dB lower under dialogue) and the odd distant gull.
