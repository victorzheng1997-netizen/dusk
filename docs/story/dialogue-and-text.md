# Dusk | Master dialogue and text guide

Use this when drafting, directing or reviewing any scene, including optional encounters, choices, case notes and interface text. Vic directs. The lead writer owns the final wording and implementation. This guide combines the lead writer's direction with Opus's voice review and Neon's route and staging review.

**Write the way people talk today. Make the situation easy to follow. Give players room to work out how people feel.**

The [playable scripts](../../game/story) establish what players actually hear. Check [Rook and Wick](rook-and-wick.md) for their history. If the game and the outline disagree, flag the difference before building a new revelation on it.

## Start with the player

Before writing lines, play the approach in your head. What did the player just do? What can they see from here? Who speaks first, and why now? Fill in the short scene brief at the end.

At the bus stop, every player has picked up two tickets. Some never checked the lease or the chewed sock. Let the puppy appear, then let Rook put it together.

> **Rook**  You bought her a bus ticket?  
> **Ada**  The driver made me.

That answers the practical question and leaves the player to imagine Ada negotiating with the driver. The sock can stay a reward for exploring.

* Put essential facts on every route that needs them. A player can wonder who carried the lamp. They should understand where it was seen and why the time matters.
* Let people name things. Introduce a local through a relationship, such as “Ada's cousin. Lettie Morrow.” Give an unfamiliar form number a human meaning on first use.
* Someone Rook has never met goes by what Rook can see, such as “Night watchman”, until their name comes up. Give them a `"stranger"` description in `game/data/speakers.json` and write `@set knows_<id>` on the line where Rook learns the name. The dialogue label and the name over the Talk prompt change from that line on. Most of the town knew Rook as a child, so check the character sheet before making someone a stranger. A test fails if a line, narration, menu option or clue names them before that `@set`.
* Use the town's everyday vocabulary. Quay, kennels, shift bell and biscuit tin belong here. Test any word that a player needs to understand to act. Keep the place specific without forcing an accent, period diction or fashionable slang.
* Rook is gender-neutral. Use Rook or they/them. Wick is she/her. Keep names consistent across portraits, dialogue, objects, clues and menus. No em or en dashes in project writing.

## Give each speaker a life

Use the [four leads’ character bible](character-bible.md) for relationships, private history, acting choices and chapter spoilers. Check what the player has seen before borrowing a detail.

Start with what the person is doing, what they want from the listener and what they would rather keep private. Let their voice change with company. The examples below describe habits, never compulsory speech patterns.

| Speaker | What comes naturally | What to watch for |
| --- | --- | --- |
| Ada | Makes arrangements while other people worry. Counts potatoes to find out if Rook will be home on Sundays. | Let her answer directly when Rook really needs reassurance. |
| Young Rook | Wants to manage alone. Announces “Right here” before checking the ticket. | Give the player time to spot the butter receipt. |
| Adult Rook | Notices specifics. Can jump to a conclusion, get corrected and change approach. Softer with Wick. | A grieving relative can ask a bad question. Avoid giving Rook every clever comeback. |
| Wick | Follows scent, sound, warmth and familiar routines. Wants sausages and still thinks she fits on a lap. | Let her disagree or want something for herself. Keep her observations within her senses and experience. |
| Kit | Third lead, 22. Rook treats her like a little sister. She was 13 when they left for the city. She forgets a rehearsed condolence on seeing Wick, but knows exactly what to do with two orphaned puppies. | Give her room to tease Rook, disagree and make decisions about the animals. Save the nervous explanations for moments when she feels cornered. |
| Pip | Kit's Brindlefin. He collects small things and checks who's watching before deciding whether to give them back. | Show his intent through his paws and where he looks. He gets a silent portrait. Let Kit do the bargaining. |
| Grace | Remembers who stayed to help. Has heard every version of “wait until we're sure.” | Give her agency. She can tell Rook exactly what she wants. |
| Harrow | Knows how to hold a room. In private, remembers a chip in a dish. | Let a good story be genuinely funny without telegraphing suspicion. |
| Tobias | Proud of what he can see from the lighthouse. Careful about what he can swear to. | Let him correct his own memory when it starts to sound like evidence. |
| Bryony | Runs a busy bar. Remembers preferences, guards regulars and has strong opinions about supper. | Give her a reason to give up a name. |
| Lettie | Protects her dignity. Thinks about who can see her talking to Rook. | Her debt is hard to admit. Give her a chance to push back or change the subject. |
| The lad | Tries to sound like Coyle. Volunteers an alibi when rattled. | He works with Ferris's brother. Keep them distinct. |
| Ferris | Thinks in shifts, wages and what his younger brother stands to lose. | Work details should explain his decision to risk his job. |
| Pike | Falls back on procedure. Gets specific when a fact might protect him. Scared, not evil. Kinder to animals than to people. | Track who can hear him and whose name is on the paperwork. He begs or stalls before he threatens. |

For a new speaker, try having them get Rook out of the rain. Who fetches a towel? Who complains about the floor? Who quietly opens the door? Cover the names and see if the difference survives.

## Character sheet review

Have Opus review each character sheet before presenting it to Vic. Check the character’s voice, relationships and choices against the playable routes and approved history. Verify findings against the scripts, then update the sheet and its printable copy together. Label new ideas and sample scenes clearly. Vic decides what becomes canon.

## Write the exchange

Read the turns together, aloud. Listen for a real response to the previous line. A plain answer can be the most surprising move in a scene.

**When the rhythm starts to sound like an interview form**, let the witness take a turn directing the conversation. Rook can offer something personal, make an observation, wait, or get something wrong. Use whichever move the situation earns.

> **Lettie**  I went to Ada's to borrow some money.  
> **Rook**  So you did see her.  
> **Lettie**  No, let me finish. I never got past the gate.

Rook's mistake makes Lettie insist on telling the story herself. Check the next witness for the same trick. If three nervous people all volunteer the wrong answer, the writer becomes audible.

**For spontaneity**, let a thought change because something happened. Kit sees Wick and loses the carefully rehearsed condolence. A witness notices the notebook and qualifies a statement. Cut filler, fake interruptions and repeated names when they do no work. Contractions and fragments are welcome. Nobody owes the scene a hesitation.

**For humor**, vary who finds what funny. Ada is practical, Wick is persistent, Harrow enjoys an audience. Let a joke go unanswered. Let an awkward conversation end when someone needs to get back to work.

**For grief**, give people different memories of the same event. Rook remembers hearing Pike's pen over the phone. Wick remembers bringing both slippers. A direct “God, I wish I'd knocked” can carry more weight than another symbolic object.

## Decide what deserves a text box

| If the player needs… | Try first | Example |
| --- | --- | --- |
| To understand an action | Make it playable or visible | Let the player invite Wick up with two taps. |
| To notice a detail too small to see | One concrete narration line | “A receipt for butter.” |
| To sense something outside the picture | A sound or the person who notices it | Wick traces the smell on Harrow's sleeve. |
| To understand a decision | A response, refusal or choice | Kit says “You sound like Pike.” Rook backs off. |
| Time to feel a change | Hold the image or leave the line for the player to advance | Wick's “No.” when Rook suggests replacing the ribbon. |

Keep one readable thought together. A full stop alone is a poor reason to charge another click. Cut narration that explains an expression, repeats a visible action or announces the joke. If a line says a hand withdrew or a chair moved, check the exact frame. Stage the action, change the line or remove it.

Keep the viewpoint honest. Distinguish what Wick senses, what Rook infers and what another person can actually hear. Let bystanders react to what reaches them. Essential information must survive muted audio.

## Choices, clues and other player text

* **Spoken choices** should sound like Rook. **Action choices** should say what the player will attempt. Make the stakes legible before an irreversible commitment or fight. Avoid promising a peaceful approach that launches a battle with no warning.
* Let different approaches change a reply, a gesture, access to information or later trust. A choice can matter without splitting the plot. On convergence, read the last two lines of every path into the first shared reply. Remove repeated introductions and facts that only one path earned.
* **Evidence** records the source and observation. “Pike signed at 4:10 a.m.” **A deduction** explains the connection. “The boats were still searching when Pike signed.” **A lead** gives a next action. “Compare the report with the payment slip.” Avoid stating suspicion as fact. Use consistent names, dates and times.
* **Hints** distinguish a missing clue from two clues waiting to be paired. Check repeat inspections, late discoveries and resolved cases. A player who already found both sets of boards needs the case file, not another trip to the pier.
* **Menus, battle prompts and notices** use concrete verbs and familiar nouns. Say what changes, who is affected and whether the player can back out. Make short-lived notices recoverable in a persistent view. Check ending cards and objective text for spoilers.
* Match the [clues](../../game/data/clues.json), [deductions](../../game/data/deductions.json) and [case pages](../../game/case/case_pages.gd) to the script. Verify both orders of discovery and the moment each entry becomes visible.

## Direct for the screen

Use the [master design guide](../DESIGN.md) and [Chapter 2 camera examples](../art/hd2d-style-guide.md#camera-direction). Name the action that warrants each change of angle. Decide what the player should see when control returns.

**Build the art the story needs.** During the first blocking pass, write down the exact moment the player should notice a change. Check it with the art we have. If it reads as a stock pose, an unexplained jump or a line describing missing action, commission the missing portrait, sprite, prop, animation or combination as part of that scene. A deliberate still hold can be right. Give it a purpose.

* Use a portrait for the change in someone's face, a world pose for what they do and animation when the order or weight of the movement matters. Watch the listener too.
* For example, the second slipper only matters if we see Wick put the first down, look back and choose to go again. Plan the pickup, carry and release, the mouth contact and the empty return trip. Let Rook stay still.
* Mark stand-ins in the brief. Follow [world art rules](../art/hd2d-style-guide.md) and Vic's design sign-off. Verify the intended read in motion, muted, at gameplay scale and on skip before marking the scene finished.

Block the approach, the moment power changes hands and the exit. Sketch where Rook, Wick, the witness and the important object stand. Decide where the player looks while reading. A wider shot can establish distance. Move closer when a face, hand or hesitation becomes important. Tobias looking down at his boots earns that change.

1. Check the default view, both portrait positions and the tallest choice menu. On the 640 by 360 grid, the shade begins at y 180. Aim to keep feet above y 262 and important gestures clear of the portraits. Choices lift the text. Check the [layout](../../game/dialogue/dialogue_layout.gd) in the actual build.
2. Give a visible action enough screen time to finish. Use `@pose` for acting. Use `@beat <milliseconds>` for a skippable interval with the text hidden while something happens. When Rook speaks to someone who cannot answer, such as puppy Wick, put `@listen <actor> <mood>` before the line so their portrait faces Rook until someone else speaks. Keep the box up for ordinary hesitation. Consecutive prologue gestures can finish the previous animation early and suppress a sound.
3. On departure, remove the listener portrait with `dismiss_listener()` when appropriate. A silent beat alone retains the cast. Check camera release, actor facing, collisions and follower control on normal completion and fast advance.
4. For long scenes, identify the first moment the player would want to act. Consider letting them inspect the evidence, choose what to press or walk to the next location. Preserve momentum when a scene needs to run uninterrupted. Avoid a token task simply to break up text.
5. Use `*stress*` and `{clue}` sparingly. Keep text readable without markup. Test line wrapping in the actual font, including narrow two-portrait speech and choices under a long prompt. Check [the box](../../game/dialogue/dialogue_box.gd) and [the runner](../../game/dialogue/dlg_runner.gd) before changing timing assumptions.

## First-time player review

Every writer and reviewer takes the player's perspective before reading the outline. Give each reader a different first route. On a script read, reveal only the chosen turns in order. If you already know the answer, write down where this route actually established it.

| Route | What to try |
| --- | --- |
| Direct | Skip optional props and witnesses. Follow the most obvious objective. |
| Curious | Inspect everything. Arrive with deductions already made. Ask why a witness changes their mind. |
| Disrupted | Reverse the interviews, walk away, lose, retry, reload, revisit after learning something new. |

At each choice, reveal or scene cut, record what you believe, what you want to do next and the first word or image that made you hesitate. Keep wrong guesses even after a reveal fixes them. Separate a mystery worth pursuing from an unclear instruction. Would this person still act this way if the game needed no clue, battle or tutorial?

For a joint review, the lead writer, Opus (High) and Neon (Medium) read independently before comparing notes. Opus emphasizes voice and motivation. Neon emphasizes route knowledge, timing and state. Everyone checks the whole experience, including jargon, humor and optional text. The lead writer resolves disagreements against the playable scene and records any new story decisions for Vic.

### Verify in game

* Start at normal text speed (45 characters per second). Try slow (25), fast (90), manual advances, immediate skips and muted audio. Watch portraits, sounds and the action behind the text. Check what happens when Confirm lands on a transition.
* Record the route, choice, speed, number of advances, time to the next meaningful input and the first point attention wandered. Separate player reading time from enforced waits. The same 35-box Pike sequence took about 73 seconds with a 1.05 second hold and 51 with a 0.4 second hold in an earlier rehearsal. Those are observations, not limits.
* Preserve flags, clue grants, rewards, callbacks and saves. Test both the battle result and its follow-up. Update [shot scripts](../../tools/shots) when choices or line indices move. Use [the shot guide](../../tools/shots/README.md) and run `tools/dev.sh` for game changes. Check [text rules](../../game/tests/unit/test_text_rules.gd) and the affected integration routes.
* Label the evidence honestly. A script read, headless timing run, rendered sequence, audio check and human playtest answer different questions. A passing suite cannot tell us whether a joke landed.

## Copy into the next scene brief

```text
Scene and route
What the player just did and knows
What each person wants, fears or will refuse
What changes and why it happens now
What the player can do, see or hear
What still needs words
Choice, immediate response and later callback
Required facts, optional context and repeat visits
Walking view, shot changes and the action each reveals
Camera aim, pitch, FOV, any cutaway yaw, foreground and light source
Gesture, sound, exit, return to control, skip and reload behavior
Missing art or motion, stand-ins, design approval and in-game check
Case file, objective, save and retry effects
First-time reaction, exact snag and proposed fix
How it was verified and what remains uncertain
```

## Further reading

* [NomnomNami on writing visual novels and RPGs](https://nomnomnami.com/blog/posts/2023-04-18-tips-for-game-writers)
* [Amanda Lynn Chartier on dialogue revision](https://www.gamedeveloper.com/game-platforms/10-tips-for-writing-better-mobile-game-dialogue)
* [Scott Benson on Night in the Woods](https://cartridgelit.com/2018/05/15/interview-scott-benson/)
* [Jon Ingold on Overboard!](https://www.pcgamer.com/how-the-studio-behind-80-days-made-one-of-the-best-games-of-2021-in-just-3-months/)
* [Emily Short on interactive prose](https://emshort.blog/how-to-play/writing-if/my-articles/the-prose-medium-and-if/)
* [Inkle on Heaven's Vault](https://www.inklestudios.com/2017/05/08/heavens_vault_progress)
* [Yarn Spinner's annotated script example](https://github.com/YarnSpinnerTool/YSDocs/blob/main/docs/getting-started/writing-in-yarn/lines-nodes-and-options.md)
* [Will Rogers' account of staging Reach](https://www.willnrogers.com/post/designing-a-narrative-scene)
* [Emily Short on scene pacing](https://emshort.blog/2008/05/04/plot-scene-by-scene/)
