# Dialogue boxes and flow

Approved by Vic on 12 December 2026 ("sounds right, run with it and show me
A and B"). Vic then chose B,
the open look, and the framed one was removed.

**Why:** conversations should feel like scenes. The old box took a third of
the screen for lines that mostly fill one row, its menu covered Rook and
Wick, and words hopped between rows as they typed.

**Revised later the same day.** After looking at similar games Vic kept the
open look and chose big painted portraits ("go with the open look and big
portraits, painted is fine"). See [the second pass](#second-pass) for what
replaced the framed portraits, centred text and side menu described below.

## What was agreed

- The box takes no more than a quarter of the screen, with slightly smaller
  text and one readable font in conversations.
- Each portrait has its own small frame rising above the box. Rook is on
  the left. Whoever they are talking to is on the right, facing them.
- Narration is a slim, centred strip with no portrait.
- Choices sit on the side away from the characters.
- Words stay where they are as they type. Short breath at commas, longer
  at full stops. A small marker shows when the line is finished.
- The box eases in once, stays through the conversation, then eases out.
- A gesture gets a beat before the words start.
- Z always finishes the line at once. Control returns as soon as it closes.
- The script stays as it is.

## Approaches

| | What you see | Trade-off |
| --- | --- | --- |
| A, framed | The painted gold frame. Only the speaker's portrait, on their own side, with a name tab. | Closest to the menus and battle panels. Wider text. |
| B, open | No box. The picture darkens at the bottom. Both faces stay up and the listener dims. Text is centred like a subtitle. | Shows more of the world and who is listening. Narrower text, up to three rows. |
| Speech bubbles over heads | | Dropped. Long lines would cover the sprites, and the portraits would go unused. |

## Builder's calls

- Text 17 px on the 640 x 360 grid. Commas 0.12 s, sentence ends 0.28 s,
  gestures 0.3 s. Faster text speeds shorten the pauses to match.
- Portraits on the right are mirrored in code. All of the art faces right.
- Uses the existing painted frames and cursor. No new art.
- Words wait for the portraits to change sides.
- Rook's portrait appears as soon as someone else with a portrait speaks.

## Second pass

Star Ocean 2 R, Hades, Citizen Sleeper, Octopath Traveler 2, Disco Elysium,
Ace Attorney and others were compared with Dusk. The common points were
large unframed portraits, a typeface with character, text that starts at
the left, and delivery that changes with the line.

- Cut-out busts bleed off the bottom corners. The speaker is 204 units tall,
  the listener 156 and dimmed. They step forward and back as turns change.
- Literata at 15 px, left aligned in a 318 unit column beside the speaker.
  Names are small gold capitals over a fine rule. Rows are 20 units.
- Choices sit under the line they answer. `DlgRunner.choices_ahead()` lets
  the box leave room first, so the line never moves once it is read.
- A last row with one stray word pulls the column in until it looks even.
- `*word*` and `{word}` mark stress and clue words. Use both sparingly.
- A soft sound follows spoken words, pitched per speaker by `voice` in
  `game/data/speakers.json`. Narration and animals are silent. The Effects
  level controls it. `tools/audio/voice_blip.py` makes the sound.
- Busts may be smooth and painted, with soft edges and their own colours.
  This is the one exception to the pixel grid and master palette.
