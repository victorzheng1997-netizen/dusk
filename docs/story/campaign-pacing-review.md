# Campaign dialogue and pacing review | 20 December 2026

**Spoilers through Home.** Opus reviewed the dialogue and route logic. Astra checked the findings below against the playable scripts, the controllers and [Sam’s approved history](sam.html). The review below describes the earlier script. The December 20 revision implements the recommendations. Sam stays optional, Grace asks for a photograph, the crew misses Coyle and Kit asks Rook to come in on Monday. The timing estimates come from reading branches. A player listening to the scenes may want a different rhythm.

## What needs attention first

1. **Give the player a chance to explain Sam’s motive.** In [Chapter 3](../../game/story/missing.dlg) (`missing_pencil`), Grace recognises her sewing, says she cannot date the ribbon and admits telling Sam about Ada’s question. [Croft identifies K03](../../game/story/knew.dlg) (`knew_croft_pen`). [Joss heard the order](../../game/story/cost.dlg) (`cost_j7_diary`). All three pieces are present, but Rook never joins them. Let the player connect the hair question to Sam after speaking to Pike. The deduction is that Sam feared what Ada might have found. He had never seen the vet’s note. The thread cannot establish when Nell wore the ribbon. Keep those limits clear.
2. **Fix Rook’s recollection at the vote.** [Silas’s eulogy](../../game/story/funeral.dlg) (`eulogy`) and [Sam’s Wednesday story](../../game/story/paper_trail.dlg) (`paper_old_cards`) establish that Ada employed and fed Sam. [Rook’s line](../../game/story/last_light.dlg) (`light_admit`) sounds as if they never met. Keep the question about feeding W42. Let Rook remember the dinner Ada gave both brothers. The two acts of care already carry the scene.
3. **Close the cottage search and collar leads.** Sam searched the cottage with Pike. Silas tried to collect the collar. Their histories establish these facts, but the player cannot read the histories. [Pike’s interview](../../game/story/cost.dlg) (`cost_room`) can answer the earlier question about the second searcher. Ask Silas about the collection separately. Avoid giving Pike knowledge of Sam’s private motive or resolving what Silas meant by keeping Ada from the meeting.
4. **Let Joss decide whether the words can be used.** Both versions of [the promise](../../game/story/cost.dlg) (`cost_j7_end`) protect the name. Rook keeps that promise [on the pier](../../game/story/last_light.dlg) (`light_order`). The risk is that the only person at the open window could be identified anyway. Give Joss the chance to authorise the quotation where the two branches meet. Preserve the mayor’s demand for evidence.

## Pacing and character

| Scene | Recommendation |
| --- | --- |
| Prologue and funeral | Keep the postponed conversation and Wick’s response to the whistle. Naming what Rook meant to say would take weight away from the missed visit. |
| Chapter 2, return to the cottage | Time the longest trust route. The [phone call](../../game/story/paper_trail.dlg) (`paper_callback`) is a natural pause. Try a short ring and a change of shot before adding another required button press. |
| Chapter 3, practice | Give Kit a brief update on W42. Her signature is the risk. Seeing the dog cared for makes that risk tangible. Check both orders of the practice visit. |
| Chapter 4, hearing | Remove the quiz language around [the correction](../../game/story/fire_hearing.dlg) (`hearing_solve`). Preserve the actual words in the recording, the marked discrepancy and useful retry feedback. Let the pause at the stop key land. |
| Chapter 5, Friday morning | If Rook deferred talking about the hearing, acknowledge that choice. On the late disclosure route, shorten the immediate repetition before Rook reads Kit’s statement back to her. Keep the separate shift swap and public testimony. They have different consequences. |
| Chapter 6, lower ward | Let Kit register Barney’s name before the conversation moves on. Use Croft’s name in Grace’s [direct branch](../../game/story/knew.dlg) (`knew_grace_direct`) to avoid the ambiguous pronoun. Preserve the quiet after Grace learns the dog’s age. |
| Chapter 7, both rescues | Give Wick and Rook a moment after Joss’s account on both routes. At [the van](../../game/story/cost.dlg) (`cost_slip`), Rook can address what Coyle knew about Ada’s appointment without exposing Joss. Avoid a confession that only one route hears. |
| Chapter 8, pier | Trim the clerk’s repeated coat and shift details first. Keep the evidence choice until a blind playtest establishes whether players can distinguish ordering the boards from dispatching the cart. Keep the question about who was still in the room. It separates Silas’s words from Sam’s order. |
| Home | Keep the three tin notes and Wick asleep away from the door. Give Kit a chance to pass along Grace’s invitation before Rook mentions the bench. |

## Decisions for Vic

* **Sam’s final exchange.** Keep it optional, with a hint pointing west after the vote. [The Records window](../../game/world/chapter_eight.gd) (`scene_for`) is easy to miss. The explanation for the killing has to be available before this detour.
* **Grace and Barney.** Decide whether Grace wants a visit, a photograph or neither. Give her that choice without making her responsible for what Sam did after hearing her question.
* **The crew route.** I would leave Coyle out of reach on this route. Showing him at the window could imply the crew could still have stopped him. Preserve the different cost of each rescue.
* **Calendar and loose ends.** Saturday is explicit in Chapter 6. First light in Chapter 7 does not specify the day. Confirm the intended schedule before labelling it Monday. The written A17 request sets a flag with no later payoff. A reply should appear only if the player asked for it.

## How to verify the revision

Play once with early trust and the crew rescue, then with late trust and the van. Reverse the pairings for regression checks. Include the deferred phone answer, a wrong hearing answer, and a run that skips the optional Records window. At the vote, ask a fresh player what Ada found, what Sam thought she knew, and what Joss actually heard. Record which clue led to each answer. If players can already explain the motive, keep the added dialogue short.

## Cold read after the revision | 20 December 2026

Opus read every line two bot players were shown from New Game to Home. One had early trust and the crew rescue, the other late trust and the van. This was a script read by a model that had already seen the outline. It says nothing about rhythm, sound or whether a joke lands.

**At the vote.** What Ada found and what Joss heard are clear on both routes. What Sam feared was half there. Rook said he was scared about Nell and nobody asked why her death would matter to him.

**Fixed**

* Kit remembers Coyle telling Croft there wasn't the money. Rook says Sam approved it and would have to explain where it went. The case file keeps the evidence through the vote.
* Rook rang a family as “Ada’s friend”. Now it’s “Rook, from Ada’s”.
* Kit fed the pups at home “on Tuesday”, before Ada died. Now it’s Friday.

**Settled with Astra and approved by Vic**

* **Joss and Ada.** Rook asks. Joss never saw Ada, didn't know about the appointment and rang nobody out of fear. This is canon.
* **Calendar.** Ada dies overnight from Wednesday to Thursday. Rook returns for the funeral on Sunday. Records is Monday, the practice Tuesday and the hearing Thursday. Chapters 5 to 8 keep their days.
* **Ada's note.** It now reads “I need to tell you what I found.” The old wording promised an object that never appeared.

**Waiting for Vic's playtest**

* After “Show Pike the saw marks”, the [gate scene](../../game/story/cannery.dlg) (`pike_saw`) now takes 19 boxes on the direct route (was 27) and 27 with all the evidence (was 39). Both counts include Wick learning Behind Me. Try the full route first. Does the change in Pike’s face between “I am” and “I'm supposed to be” have time to register before the chair scrapes?
* Kit's [call to dispatch](../../game/story/paper_trail.dlg) (`paper_dispatch`) at Records now runs 22 boxes without a choice (was 29). Sam still asks if W42 got his breakfast, which Rook remembers at the vote.
* Kit's [return to the cottage](../../game/story/paper_trail.dlg) (`paper_cottage_return`) and the practice's call now run 24 boxes on the usual route (was 29). A player who confided in Kit and kept bill 906 back until now gets 31 (was 38). If that still drags, let the player answer the hall phone.

## Cold read of the optional scenes | 21 December 2026

The hasty and thorough bots reach 885 of the campaign's 1,467 scenes between them. Opus read the other 582 and checked each line that claims somebody said or did something earlier. Bots then answered at random, four times on the direct route and seven on the long one. All eleven reached the end of Home.

* **Kit's morning call.** Kit offers to ring from work, but opened with “You said to ring from work.” Now “I said I'd ring.”
* **Grace outside the practice.** Grace asked Rook to tell her what they saw, then said “you said you'd show me”. Now “I did ask.”
* **Friends at Ada's.** Moss, Tug and the three from Marsh Road shared one line. Four of the older lines put a friend on a windowsill, a lampshade, in a corner or at the armchair while the friend stood on the open floor. All nine now have a line that is true wherever they stand.

When a scene sets or answers a promise, check every route to the second half. Both slips sat on routes the bots skip.
