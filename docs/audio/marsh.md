# Marsh at dusk

All five recordists list their work under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) on Freesound. The mix uses excerpts from the site's high quality MP3 previews. Dusk is a composite of several locations and times of day. No music, dialogue or synthesized layers were added.

## Ambience

Play `game/audio/marsh.ogg` in full on repeat from zero. The loop is 48 seconds of 44.1 kHz stereo Vorbis at quality 5.

- **Reeds.** Garuda1982 recorded [wind in reeds near Leipzig, Germany](https://freesound.org/people/Garuda1982/sounds/613960/) with a Sony PCM-D100 and a spaced pair of Clippy microphones. Use 35 to 89 s of the [preview](https://cdn.freesound.org/previews/613/613960_2061858-hq.mp3) for the lull and returning breeze. High-pass at 148 and 85 Hz to ease the gusts, lift the rustle 2.5 dB at 3.6 kHz and low-pass at 11.2 kHz.
- **Water.** jackmichaelking recorded [waves, birdsong and gulls at Walton-on-the-Naze, Essex](https://freesound.org/people/jackmichaelking/sounds/518637/) with a Zoom H6 and MSH-6 microphone. Use 19 to 73 s of the [preview](https://cdn.freesound.org/previews/518/518637_6089496-hq.mp3). Filter below 110 Hz and above 4.35 kHz. Keep the shore 10.5 dB below the reeds by RMS.
- **Calls.** bruno.auzet recorded [nightingale and frog in Terval, France](https://freesound.org/people/bruno.auzet/sounds/852683/) with two Clippy EM272 microphones and a Zoom F3. Cut 60 to 69 s, 18 to 25.6 s and 94 to 105 s of the [preview](https://cdn.freesound.org/previews/852/852683_11519060-hq.mp3). Place these at 5, 18.5 and 30 s in the finished loop. Filter below 440 Hz and above 4.8 kHz. Fade in over 1.65 s and out over 1.4 s. Set the loudest 200 ms of each excerpt to -34, -33 and -34.5 dBFS RMS respectively before the final level adjustment.

Balance the left and right channels of the reeds and water separately. Blend each layer's last six seconds into its first six with an equal power crossfade. Place the file boundary one second before the blend starts, away from the calls.

The decoded file measures **-24.04 dBFS RMS** with a sample peak of -7.16 dBFS. Each channel contains 2,116,800 frames. The sample change across the join measures -42.11 dBFS left and -44.18 right. Typical changes in the surrounding 100 ms measure -30.49 and -29.00 dBFS RMS.

## Damp grass steps

Both steps in `game/audio/foley/` combine two recordings at their original speed, folded to mono.

- **Grass.** serøutōnin//deprivəd recorded [isolated footsteps on wet grass](https://freesound.org/people/ser%C3%B8ut%C5%8Dnin--depriv%C9%99d/sounds/854489/). Take the rustles at 2.28 and 2.81 s of the [preview](https://cdn.freesound.org/previews/854/854489_7157894-hq.mp3). High-pass at 125 Hz and low-pass at 4.9 kHz.
- **Ground contact.** stomachache recorded [footstepswetgrass.WAV](https://freesound.org/people/stomachache/sounds/48248/). Use the weight of the steps at 2.47 and 2.85 s of the [preview](https://cdn.freesound.org/previews/48/48248_177850-hq.mp3). High-pass at 85 Hz and low-pass at 370 and 510 Hz.

Fade each take in over 12 ms and out over 88 ms. Set the loudest 50 ms of ground contact 1 dB above the grass before balancing each mix. Both files are mono 44.1 kHz 16-bit PCM with zero endpoints. Levels are in dBFS. The final column estimates each isolated peak at 4x oversampling with the Foley player's +8 dB gain.

| File | Duration | Loudest 50 ms RMS | Sample peak | Peak after gain |
| --- | ---: | ---: | ---: | ---: |
| `marsh_a.wav` | 300 ms | -33.6 | -21.71 | -13.69 |
| `marsh_b.wav` | 285 ms | -34.1 | -22.47 | -14.47 |

Offline checks covered spectrograms, decoded levels, loop continuity and WAV endpoints. Listening and in-game review remain pending.
