# The Missing | Chapter 3 preproduction

**Working draft for Vic · Spoilers through Chapter 8.** [Play the full dialogue rehearsal](chapter-3-rehearsal.html) or [try the search alone](chapter-3-search.html) before reading the solution below. The browser rehearsal runs independently of Godot.

**Playable chapter in Godot.** After Chapter 2, talk to Wick and choose Start Chapter 3. The cottage phone also offers the start. If Kit rings at 3:30, visit Mum or the basket at Kit’s house on the top terrace, then return to the cottage. The other promises play out at home. After the letter, talk to Kit or check the books in the kennel office beside the cottage. Take the signpost by the water at the west end of the quay to West Road. At the practice, use the desk for the collar and bill, then the phone for the county request. Either check can come first. Step outside to show the photograph, then go back to Kit at the kennel office. After the address call, talk to Kit again. You can postpone the visit and return to Kit when ready. Barney’s home is outside Greyhallow, so it has no town map pin. Read the list on the fridge and use the front door to return. Back at the kennels, show Grace the stitching. Stop at Sam’s window at County Records and meet Grace at the tide gauge in the salt marsh. The sketch saves each traced route and leaves the town map pin alone. After the deduction, revisit the gauge to read Rook’s copy. On the way back, a Cairnram waits on the bank by the marsh gate. Approach for a friendly spar or walk past. Winning unlocks an invitation that stays available on a later visit. Going home to Ada’s cottage ends Chapter 3, even if you skip the spar.

The practice and home visit use Vet A and Carer B for both portraits and field sprites. Barney walks ahead of the unfolding rug, waits for the turn, then lowers himself onto the frayed corner. Skipping either movement leaves him in the same position as watching it through.

**What did Rook leave off the map?** Ten years ago Rook helped Grace find a gap beyond the footbridge. They fixed it. Walking those same lines today, Rook notices what a perfectly accurate map of the search can hide.

Start with a promise kept at home, give the player a reason to be glad Ada found the old dog a home, then ask them to look again at a piece of their own work. End the day with a question Rook can take into the city hearing. How much did they add to what a witness actually said?

## Continuity after the cottage

The playable script records what Rook offered at the hearing notice. `missing_invited_wick` means Rook asked Wick to come. `missing_offered_wick_stay` means Rook offered her the choice to stay home. Wick has yet to decide. Older completed saves can have neither flag, so use a neutral opening for those saves.

Wick reminds Rook about the letter only on the folded route. On the collection route, `missing_feed_collected` records the return with the feed. The island ferry office keeps the message for Coyle's driver and Kit keeps the list of homes. Both leads remain in the case file after the search. Neither place adds a Greyhallow map pin.

## Reading the full draft

Use Continue or Right for the next line, Left to go back, and the number keys for choices. The opening menu sets the promises and conversations Rook remembers. Notes follow the reading, including a private conversation only if Kit has had it. Scene jumps assume the first choice in earlier scenes. Sparring results are rehearsal controls.

**Names in the records.** Barney is a working name. The player uses K03 to match the old dog’s treatment card to Ada’s entry. Her handwritten instructions about the blanket let Kit recognise him, and the rug at his new home shows why the detail matters. Keep the number beside his name when comparing documents. Use his name when people talk about him. K72 is the Friday pup. W42 belongs to the ward’s separate numbering system.

**Review.** Opus reviewed the dialogue against the prior scripts. The revised reading distinguishes a name on a report from a verified signature, leaves the caller unnamed, and lets Grace identify her own stitching without placing Nell inside the works. The hearing notice, Barney’s name and memory, poster details and Moss encounter remain draft staging.

## Production references | 17 December

Vic approved [Barney B](../../art/reference/creatures/barney_ab.png), [Vet A and Carer B](../../art/reference/portraits/practice_carer_ab.png). These paintings guide production. Keep the working name separate from the design approval.

* Barney is the tawny Briarhound with a broad pale beard, dark ears and two rose hips. Keep the old identification collar at the practice. Use the [rug study](../../art/reference/creatures/barney_rug.png) for weight and posture. In the scene, show the carer turning the rug before his elbows drop. Keep his nose and the frayed corner clear of the text box.
* Vet A wears reading glasses low on the nose, green scrubs and a pale coat. Let the vet look over the lenses at the mention of a duplicate bill.
* Carer B has short silver curls, a russet cardigan and blue check shirt. Use the half smile when Barney waits for the rug to turn. Keep the blue checks distinct from the yellow evidence.
* The [two interior studies](../../art/reference/interiors/practice_carer.png) are proposals. At the practice leave room for Rook beside the lamp. At home pull the camera back far enough to keep the turned corner of the rug above the dialogue box.
* See the [encounter proposal](../battle/chapter-3-encounters.md) for the west road and Moss. Both are optional.
* The [progress helper](../../game/core/missing_progress.gd) reads Chapter 2 history and tracks the opening through departure from the practice. Its [unit tests](../../game/tests/unit/test_missing_progress.gd) exercise saved flags. The game still needs scene integration. Check the separate start flag before taking control from Chapter 2.

## What carries over

The [storyboard](storyboard.md#3--the-missing), [approved histories](chapter-2-options.md) and [town sheet](../greyhallow.html) set the boundaries. Scene order, sample lines, interactions and encounter design below are proposals. The [live ending](../../game/story/paper_trail.dlg) takes precedence over old rehearsals.

| Read on entry | Pay it off |
| --- | --- |
| `chapter_two_done` and the saved map | Offer the next morning from the cottage notebook or after the staff gate walk. At the gate, let Wick see the light before cutting home. A completed save elsewhere can use the notebook on returning home. Leave free walking available. |
| `early_feed` | This **is** the rota. Kit rings from work at 3:30. At four Mum lets Rook in. Feed the pups, hand back to Mum and return to the dresser. Kit already fixed the latch. |
| `first_order` or `linen_space` | Give Rook the half order to check with Kit or let them clear the bottom two shelves. Keep the upper shelf occupied. No predawn call. If an older save lacks all three, go straight to the letter. |
| `mum_visit`, `walked_kit` | Mum can acknowledge last night’s visit. Wick can look up at the window again. Neither means Kit told Mum everything. |
| `kit_private_note`, else `kit_limit_kept`, else neither | Acknowledge what Rook knows. If Rook waited, Kit can reopen the pier conversation in private. On a distant route offer privacy and accept a refusal. A new private account gets one readback and the same downstream meaning as the old one. No formal statement yet. |
| `grace_called`, `grace_pending`, neither | Only the agreed meeting puts Grace outside at opening. Honour the reminder before leaving home. Allow a later meeting on both remaining routes. Never assume a funeral conversation. |
| `marsh_star`, `stayed_at_star` | Recognise the cut in the wood or discover it now. Wick can remember the crab only if Rook told her. A short opening or older save still gets all three written routes. |

## Walk the chapter

### 1. The bottom drawer

Let the player finish the morning job and open Rook’s envelope. Put Ada’s letter beside the kitchen door. On the line about the heights, give control back to Rook. Inspect the marks or leave. Wick noses the lowest one if Rook stops. Keep the date legible, two weeks before Ada died and before she bought K03 back. The will has already been read. Kit’s envelope stays with her until Chapter 6.

At the kennels after shift, Kit tries the retired driver’s old number from Mum and leaves a message with the island ferry office. Save the reply for Chapter 5. Do not send the player to the island. Walk west past the quay to the practice. No running clock can cost the player the appointment.

### 2. Opening time

One new west road frontage with a sheltered waiting spot, plus one consultation room. Keep the door, desk and phone in the first shot. Give the vet a job to finish before conversation. If Grace came, ask her where she wants to wait. Let Rook speak to the vet privately.

* **Envelope.** Compare Ada’s request on K03’s card with the unnamed collection message. The vet keeps the original request and holds the collar while they verify a name. Let the player ask for a closer look. Turn the worn leather over and lift the split lining. The protected thread is yellow gingham. Keep the vet’s records and the physical evidence distinct.
* **Bill.** Before leaving, ask for 906. Put the receipt date beside the month Sam showed Rook. One bill, one payment to the practice and a replacement copy. Have Rook request that quarter’s transfers from the county treasurer. Keep the request pending until Chapter 5. Leave W42’s dressing, A17 and ticket 318 out of the comparison.
* **Exit.** Both checks can be done in either order. If Rook steps outside early, the notebook shows only the unfinished task. Allow reentry. Both checks precede departure for the kennels. The vet can call the kennels when the placement is checked. Preserve the return call to the council for later verification. Nobody can name the collector from that message.

### 3. The cupboard

Return to the kennels for a different job. Kit takes Wick to find Ada’s old coat. Wick sits at the treat cupboard before Kit gets there. Kit already has a biscuit in her pocket. Let the player inspect the inside hem, where Ada sewed in the loose scrap. Keep the coat and collar in separate close views. The player can compare them without inventing a chain of custody.

In the older breeding book match K03 to the card already delivered in Chapter 2. K72 belongs to the Friday sale. W42 was the pen rescue. The practice rings back with the carer’s permission to visit. Kit learns alongside Rook that Ada arranged care outside Greyhallow. Leave space for Kit to wonder why Ada went elsewhere before asking about the pier. A disputed animal return and Kit’s disclosure to Coyle need separate notebook entries.

### 4. The house outside town

Cut from an agreed visit to the doorway. Keep the door in view so the trip needs one room and a clear return. The carer hooks a foot under a folded rug. Before it unfurls, the old dog gets up and waits at the right end. The carer turns it round for him. Let Kit watch through the whole action. Rook can ask how long they’ve been doing that.

Only then invite inspection of the fridge. Ada’s handwriting, two names crossed off, “full” beside both. Both beds were taken before K03 arrived. Kit asks before copying numbers. Keep this list for the Chapter 7 calls. A number on paper guarantees no bed. K03 stays here permanently. No battle, recruitment, reward or forced contact. Grace’s decision about a later visit or photograph belongs to her in Chapter 6.

### 5. Grace and the map

Meet privately at the kennel table after the offsite visit. Grace stays out of the visit. If she came to the practice, Rook can ask to ring her when there is more to show. For a deferred call, let her hear from Rook before the appointment and agree on a later call. If they missed each other at the funeral, Kit recognises the pattern from ribbons Grace used to make and offers to ring. Give Grace time to fetch the map on every route.

Turn the coat towards the light. Grace recognises her own small stitches finishing the edge of the scrap from Nell’s ribbon. Ada’s longer stitches fasten it into the coat. Let the player examine both rows. The thread alone cannot identify a maker. This is a proposed way to stage the recognition. She was unsure about a clip at the funeral. Nobody has placed the ribbon in Nell’s hair that night. Let Grace tell Rook she asked Sam whether the old search records mentioned Nell’s hair and explained why Ada’s question bothered her. Sam had reason to wonder. He had no view of the collar through Grace.

Give Sam a short working scene on the west road or at Records. Have him help locate the surviving search material. Let him remember whether Wick shared his lunch (`shared_lunch`). Keep Grace’s copy in her hands. The ink ran, and a clerk cannot restore names from a drawing.

Reuse the [prologue sketch](../../game/prologue/search_map.gd). It joins the lane and steps in a single mark. Read the lane name aloud. At the tide gauge, align the star with the spot where Grace stood. Walk back west to the gate and look east towards the works. Let the player trace the paths on the paper against the shore. Keep the mill and bridge on the historical sheet until their geography is agreed. No new traversal across them is required. Keep this evidence sheet separate from the journal’s navigation map.

### 6. What to write down

The [opening](../../game/prologue/opening.dlg) gives us three legible assignments. Two finish at the footbridge and one goes west to the mill. Grace sent the next two past the bridge. Let the player correct the old gap, then consider the direction of the routes. Two start at the cannery. None of these three sends a team inside. The sheet was full by dusk. Before claiming every team Silas sent went away from the works, establish who assigned the later lines and where each went. Otherwise keep the conclusion to the three the player can verify.

End on Rook looking from the paper to the actual door. Offer to write down who could say what happened inside. Keep the answer open. In Chapter 4 a witness recognised a coat and Rook supplied its owner. The city fire has no causal connection to Greyhallow.

### How the player knows

Vic could not tell which answers were right in the first rehearsal without knowing the surrounding scene. Give the search a one sentence introduction. Label the two coat questions as conversation, with no grading. Show a check and “Correct” for the star and the gap. Count the three routes as the player traces them in any order. On a mistake, show “Try again” alongside the chosen answer and a reason, then let the player retry the same question with their lines intact. End with “Puzzle solved” and Rook’s entry. Keep feedback visible until input. Back restores the earlier state silently.

Pair these messages with a short rising sound, a softer falling sound for a retry, a single tick per route and a distinct finish. The rehearsal starts muted. In Godot use the existing effects volume. Check that a first reader can tell how they did with sound off and colour removed.

## First production pass

| Work | Direction and acceptance check |
| --- | --- |
| Entry and state | Start from a real [cottage and cannery save](../../game/tests/integration/test_paper_trail.gd). Preserve `chapter_two_done` as history. Give the new chapter priority over [Chapter Two](../../game/world/chapter_two.gd) for lighting, people, triggers, phone and objectives. Check a reload at each origin, after the letter and halfway through the practice checks. |
| First playable section | Build through the practice exit. Require both observations and the outgoing request once. Return to the quay with the next task clear. Test leaving between checks, holding Confirm through a transition and reloading with the envelope open. |
| Later section | Kennels, offsite home, Grace, gauge and optional encounter. Make the search repeatable without awarding another clue. Never overwrite the player’s journal pin. Carry the final wording and pending requests into the city. |
| Creatures | Offer Moss, the [approved Cairnram design B](../creature-roster.md), on a side path during the search. Prototype a voluntary spar after Grace finishes speaking. Telegraph Slate Charge and let the player brace or switch. Win opens a join choice. Loss or withdrawal permits a retry. Passing leaves every clue available. Check full party handling at Ada’s. Use existing species data. No new compulsory boss proposed. |
| Art and sound | Audit existing assets first. Priorities are the height marks, letter, pups and bottles, vet and frontage, open collar seam, hem, rug routine, fridge list and readable paper paths. Reuse the tide gauge and kennel cupboard. Check costume and portrait needs for the carer and vet. Offer A/B for new key designs. Keep paper, phone and kettle cues distinct, with visible equivalents when muted. |
| Camera | Start from [Chapter 2 direction](../art/hd2d-style-guide.md#camera-direction). Frame hands above the dialogue box at the desk. At the house lower to the rug, hold both participants, then move to the fridge only on input. At the gauge hold the works in frame when the paper drops. Record pitch, aim and FOV after blocking. Test Low and High, normal and skip, including return to movement. |

## Review before locking dialogue

1. Try rota with the staff gate save, prior disclosure and Grace waiting. Then try bedding from home with no funeral talk. Finally try feed money, a deferred call and a kept boundary. Cross the other histories independently. Check that neither letter, the vet appointment nor the private readback repeats.
2. Ask a first reader which dog they visited and whether they thought they were taking him away. Ask what the replacement copy explains. Keep the double reimbursement and the signed emergency record for Chapter 5. Only the handler can establish what happened to Nell in Chapter 6.
3. Ask who sent searchers beyond the bridge, what the star meant and what the map actually establishes. Record the first mistaken inference before offering hints. Check that a player who missed the prologue can still solve it.
4. Decide after rehearsal whether to expand the historical sheet beyond the three named lines and whether to keep the optional Moss spar. These remain design choices. The earlier chapters still need Vic’s playtests.

**Evidence so far.** Script and design review plus 72 automated paths through the [search exercise](chapter-3-search.html). Three introductions, two coat questions and six tracing orders on both direct and retry paths reached the final entry, including backtracking and correction prompts. The exercise compresses the visit and the calls. It cannot establish whether a first reader finds the deduction fair. Camera, performances, timing, difficulty, saves and controller behaviour still need a playable build.
