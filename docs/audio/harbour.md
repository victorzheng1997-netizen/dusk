# Greyhallow harbour audio

See the [score notes](../../music/README.md) for the twelve tracks and the [credits](../../CREDITS.md#additional-music) for the recordings and their licenses.

## Music

Wolfgang_ published [Regret](https://opengameart.org/content/regret-short-emotional-piano) in 2020. The WAV credits Ted Kerr. Both cues come from `piano_nostalgia.wav` at 44.1 kHz. Both are stereo Vorbis at quality 6.

- `bus_memory.ogg` uses 0 to 11.95 seconds with a fade beginning at 9.4. The first two taps and Wick putting her chin on Rook's knee play over the water alone. The piano enters as Rook remembers the bus. Repeating the gesture skips the memory and the music.
- `skyline.ogg` uses 31.14 to 47.9 seconds with a 400 ms fade in and a 760 ms fade out. It begins on the ending card, leaving Wick's growl line unscored.

On the title, Dusk loops over a separate copy of the quay ambience.
The score starts at -3 dB and the water at -11 dB after
a short fade in. The two voices fade together when the player starts
or continues. Gameplay begins with its own sound mix. The title honours
the Music and Ambience levels saved in Options.

Each story cue plays once. Closing the conversation early fades the music over two seconds. The exploration score fades down for the piano. The final card stays quiet when its cue ends.

## Water and effects

RandomMind recorded [Sea and river wave sounds](https://opengameart.org/content/sea-and-river-wave-sounds) on the Vistula. The 75 second stereo loop uses seconds 35 to 115 of `VistulaShort_0.mp3`. Filter at 70 Hz and 12.8 kHz, take off 5 dB and blend the last five seconds into the first five with an equal power crossfade. Encode at Vorbis quality 4. The waves get louder on the pier, recede uphill and drop 4 dB under the piano.

See [Foley](foley.md) for the individual sound sources. Rook's boots change at the deck edge. The grass has no dedicated footsteps yet. Wick's paws follow her own movement. The first two taps share a single clip with the later reassurance gesture. A short sound marks a newly recorded clue. Opening the case file turns a page.

## Adding a cue

Use `@sound cue_id` immediately before the line, narration or card that should trigger it. No extra input is needed. Keep branch-specific sounds after their flag checks. Add new effects to `HarbourFoley.CLIPS` and new piano cues to `HarbourSound`. The mix belongs to the scene. All players are freed on scene change.

## Review

The pause menu saves Master, Music, Ambience and Effects separately. A previous options file keeps its master level. New submixes default to 100 percent.

Run `tools/shoot.sh tools/shots/harbour_audio.json tools/shots/skyline_audio.json build/soundtrack`. The first shot walks through the Wick interactions and crosses the pier to get a clue. The second starts at the deduction to isolate the ending cue. Both capture scripts keep the stereo mix. Use the first shot to compare the physical taps with the later sprite animation.
