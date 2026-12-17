# The Paper Trail | Chapter 2 preproduction

**16 December 2026 · Working draft · Spoilers through Chapter 8**

Before reading further, finish the [Chapter 1 playtest](#before-the-next-build). The [desk rehearsal](chapter-2-rehearsal.html) is a standalone exercise with temporary dates, numbers and lines. It covers the middle of the chapter. No game save is needed or changed.

See the [full chapter review](chapter-2-review.md) for route checks and questions for the first playthrough.

**What would you write down about someone you love?** Rook checks the mayor’s signature. If Kit tells Rook privately what she said to Coyle, the player decides how to record it. At the kennel desk the same standard applies to Ada. By the end, the player has used the records to get an animal out of immediate danger. Kit gets to see what Rook does when the truth hurts them personally.

## Before the next build

At the latch, before offering any theories, record Vic’s first suspect, strongest supporting detail, what could change that view, what Kit seemed afraid of and what Vic expected to do next. Ask about the brother only afterwards. Record any trouble getting from the pier to the ledger separately from doubts about guilt. Keep this playtest ahead of changes to Chapter 1.

| Story choice | Working recommendation | Latest practical decision point |
| --- | --- | --- |
| Who gave the order | Approved [D](chapter-2-options.md#d-the-brothers). Pike hears Silas. A second witness hears Sam after Silas leaves. | Test the early introduction and evidence before final staging. |
| How much Kit says | Approved D. Trust shapes timing through Chapter 3. | Test every route through the Chapter 5 register handover. |
| Inheritance | Approved D. Rook inherits the cottage. Kit inherits the kennels and grounds. | Test the private reveal after the rescue, apart from the call. |

All three story choices are settled. [Alternatives and approved history](chapter-2-options.md) stay in effect. The four supporting character drafts are optional rehearsal material. No route requires a new backstory for Mum, Nell, Gull or Drownbell.

## First playable section

**Walkable chapter, 16 December.** After the latch, examine the ledger and choose The Paper Trail. Walk back through the yard and marsh to the cottage. Morning opens three routes. Head west past the inn for County Records, take the gate beside Ada’s cottage for the kennels, and take the north boardwalk in the marsh for Marsh Road. The path beyond the lay-by leads to the pen and feed room. Kit’s home is on the upper terrace. Continue restores the saved map. The [controller](../../game/world/chapter_two.gd) also translates the older office checkpoints into locations.

The [playable script](../../game/story/paper_trail.dlg) and [map conversations](../../game/story/paper_places.dlg) own the live wording. The HTML files remain independent rehearsals. The [notebook](../../game/ui/paper_trail.gd) stages comparisons. The [map builder](../../game/tools/build_paper.gd) places people, solid surfaces and interaction points. The [scenery](../../game/world/paper_scenery.gd) supplies light, water, buildings and furniture. The road fight takes place in the lay-by. Close-ups follow the van, W42’s rescue and the ward light.

The [quay jobs](../../game/story/quay_jobs.dlg) pay one ticket each for the lost key, the towel delivery and the three wildlife observations. Tickets buy lunch or a lesson in Hold Fast. Tobias and Lettie offer practice bouts. All are optional. So are the [three roadside encounters](../../game/story/road_wildlife.dlg). The case never requires a catch or a practice win.

Vic chose [Sam B and driver A](../../art/reference/paper-trail/portraits.png) and [W42 A](../../art/reference/paper-trail/world.png). Sam uses the same face under both speaker names. W42 tugs the blanket, steps forward and curls up inside the carrier. [Kit’s acting sheet](../../art/reference/paper-trail/acting.png) includes the key, feed room phone and wave, plus her mum and the dock worker. The worker hands over the blue carbon before the ticket comparison. Dispatch and the vet remain voices on the phone.

| Checkpoint | What survives |
| --- | --- |
| Morning | First document, signature response and access request |
| Counter | Kit’s account, any promise, whether she heard about 906 |
| Litter index | The matched bill, Sam’s name and Kit on hold to dispatch. Kit waits by the telephone. |
| Kit’s call | Ada’s two older cards, the receipt and any comparison with Sam |
| Kennel office | Ward cards, dispatch copy, timber request and any comparison with Sam |
| Marsh Road | Both returns, Friday finding and live pickup. Earlier preview saves resume here. |
| Cottage return | Road choice, battle outcome if any and signed transfer |
| Will | Disclosure of 906, K03 treatment card and collar request |
| Closing card | Inheritance, help offered, council message and ending choices |

For the next pass, watch the shift from free movement to the notebook. Check whether a first player can describe the Friday sale, separate W42 from the two returns and explain the deadline. Check Kit’s delayed warning after the rescue on every route without `told_kit_books`. Check the camera handoff on victory, withdrawal and loss. Keep a second opportunity to ask Sam about A17 if the player left without comparing.

### Original rehearsal brief

Start at the latch and stop when Kit opens Ada’s book and the player records the Friday sale. Use the existing office, yard and cottage, one temporary records counter and a tabletop view. Follow Kit into the kennel office. The rehearsal uses the desk there. Delay the van encounter, new recruit, will and final phone call until players can explain the sale in their own words.

[Play The Paper Trail](latch-and-breakfast.html) after the blind playtest. Start at the office or jump to any morning route. Back one line restores the previous choices and notes. The rehearsal compresses travel. Open the book from the counter summary to carry the conversation forward. The desk exercise has its own reset and keeps no dialogue choices.

### 1. The latch | Weigh office, same night

Pike’s report is beside the glued slip. A17 is visible on both. Wick has turned to the door. Hold on Rook’s hand keeping the book open as Harrow comes into view. He recognises Pike’s form. He wants to know how much Rook has seen. Rook wants a record someone outside the office can produce tomorrow.

**First input.** Choose which document to turn towards him. Both remain on the desk.

| Show | Rehearsal response | Carry forward |
| --- | --- | --- |
| The report | **Harrow** “He’s put the time on it, then.” **Rook** “4:10. I was on the phone to him. The boats were still looking for her.” | At the counter Rook asks when payment was authorised. The file supplies a date only. |
| The payment | **Harrow** “That’s the rescue fund. You’ve got your thumb over the number.” **Rook** “A17. Same as the report he signed two hours before they brought Ada in.” | Rook checks Pike against other payments from the same account. Keep the separate treatment bills in that account accessible. |

**Direction.** Keep the desk and door together. Pick up after the single latch creak in Chapter 1. Hold on Rook covering the glued slip beside the report. Wick stays between Silas and the desk. She smells tobacco on his coat. Silas wants Coyle’s book left in the office. Rook needs an independent record. Show the thumb lifting off A17, the pad balanced on Silas’s palm and the full signature beside S.H. Let the footsteps stop outside before Wick says he’s gone.

**What survives.** Rook copies the entry and keeps Pike’s copy of the report. Save the signed request once with either `report_first` or `payment_first`. If pressed, Silas denies writing the initials. Store `denied_initials` as his account. The signature cannot settle it. Save the clerk’s name, job and handwriting for the counter. Keep both lines of enquiry available there.

**Return and skip.** In Godot, resume a completed Chapter 1 save at the open door. Restore movement after the request. Revisiting the ledger shows the entry without another visit from Silas. Use the existing Drownbell return pose only with `wick_helped_seal`. End the night at the cottage. On skip, stop for choices and preserve the request and copied entry before the morning transition.

### 2. Morning | Ada’s kitchen or the records queue

| Incoming state, in priority order | First beat | What changes |
| --- | --- | --- |
| `kit_tomorrow` | Kit lifts the handle. Mum is home from work. Kit chooses the seats. | Full account before the case file opens. |
| `kit_confided` without the midnight question | Start warmly over the tag. | Let Rook ask privately for the full account. No invented appointment. |
| `asked_kit` only | Rook apologises for asking outside. | Kit names the meeting and shift. Let her stop there. |
| Neither | Kit recognises the ward number. | Start with the animal. Let her explain her work in her own time. |

**Breakfast.** Let the handle rattle before Kit lifts it. Frame Ada’s empty chair across the table until Kit chooses another seat. Pip reaches for Kit’s knee. Rook takes her toast and forgets to put it down. Keep the missing bite visible when Wick says “You lowered it.” Give Kit’s answer room before the joke, especially if Rook says it hurt.

**The queue.** Show all three chairs and Kit on the sill. For the apology, move down the corridor before she answers. The warm route takes the conversation outside and only asks if Kit heard from Ada. It works without Ada’s note. The distant route starts with Kit’s smudged four. Her scrap stays with her. Nobody has seen dispatch yet.

**Private note.** Let Kit finish before offering a wording. If Rook reverses the invitation, Kit corrects them. If Rook assigns her foreknowledge, they catch themselves. Read back only that Kit told Coyle when and where Ada would be. Save `kit_private_note` separately from a formal statement. Remember the offer to sit with her when she tells Mum. On the partial route let Rook drop the question immediately or agree to wait when Kit asks. Save `kit_limit_kept` for those two responses.

**Bill 906.** Rook tells Kit privately in the morning or at the cottage after the rescue. Two ledger entries marked paid could be a copying error. Neither identifies a patient. Keep this bill separate from W42’s dressing bill, Pike’s A17 payment and works ticket 318. The vet explains the replacement copy in Chapter 3. The two reimbursements surface in Chapter 5.

**Every route.** Kit stayed with the pups until Mum got home, then went in for the early feed. Yesterday’s collection entry conflicts with seeing W42 in bed six this morning. The bill for his dressings gives her a reason to visit records. Kit signs a separate night register. Rook has yet to see it. At the counter put her number beside the signed request. On reload retain the disclosure and the lead without repeating breakfast.

**Staging check.** The rehearsal uses existing portraits and props. Test the hand, pad, handle, chair, toast and smudged tag at game speed with text visible and on skip. Try each cottage history without optional clues. Check that a player can say what Silas actually confirmed and what Kit agreed to have written down.

**Later chapters.** Track disclosure separately from the initial conversation. At the Chapter 3 kennels let Kit reopen the subject privately if Rook respected her limit. In Chapter 4 Rook can name the risk of working for Coyle only to the extent they know it. Kit stays for the animals. In Chapter 5 one has gone missing. Earlier disclosure leads to Kit bringing the register and going on record. On a partial route she finishes her account and cooperates. On a distant route Rook recovers the book and Kit comes forward herself. Always find the handler’s signature. Let Kit talk about declining the swap before Ada asked. Never repeat an earlier confession.

### 3. County records | First comparison

[Start at County Records](latch-and-breakfast.html#records) for a quick read. For the payment-first question or Silas’s denial, play from the latch. The shortcut assumes the report came first and the warm routes took the private conversation.

**At the glass.** Give the clerk one voice and one prop until [Sam](sam.html) gives Kit his name. Let Wick accept the sandwich only with Rook’s permission. Keep the result for Sam’s next lunch. The signed request opens the drawer. Report first gets a date without an hour. Payment first gets the other bills in Pike’s account. Both get the county carbon of A17 and this month’s paid bills. Rook looks for 906 and makes a private note to ask the practice for its date. On the delayed route Kit has yet to hear about it.

**Before the counter.** After Kit finishes her account and explains the ward register, offer the ledger conversation only in the kitchen, courtyard or private corridor. The public queue goes straight to the counter. Keep this choice independent of the pier promise.

**Kit’s search.** Leave W42 visible beside all three bills. A wrong bed or dressing match gets a specific correction and another try. When Kit looks past Sam at the clock, he moves so she can read it. She tells him about the driver. Give her the phone. Dispatch puts her on hold while Sam traces M8 to Ada’s kennels. Stay on Rook’s hand keeping the index open. Kit asks for the older cards under Ada’s name. Give Rook time to see the buy-back payment to Coyle in the billing index, processed by the town clerk before Ada died. No clinical details appear there. W08 and W11 belong to different animals.

**Who approved A17?** Compare Sam’s receipt against the county carbon. Rook copied the words at the cannery by hand. The shape of the H is a reason to ask. Only Sam’s answer establishes his approval. Allow the comparison immediately, after the call or on a return visit. Keep the signed request, receipt and access to the carbon. If the player asks for a written reply, Silas gets Rook’s name and the cottage address. Keep Kit out of it. Leave “What did Pike do for the money?” open.

**The call.** Wick recognises smoke. Only a direct question establishes who owns the pipe. Give dispatch a distinct voice and text. Kit asks for both days, checks the driver’s copy herself and keeps it folded until the kennel book. Sam made the duplicate booking. Dispatch ticked off the whole run without a signature for W42. The ward copied the list and closed his care sheet. This is one error repeated across two books. He thinks correcting it at a licensed pen will settle things. He confirms the pen can feed W42 but nobody there does dressings. On the private route, let Kit explain why giving Rook’s name offers little protection. Keep a promise to wait on the partial route.

**The next window.** Use a separate works register. Ticket 318 is a rehearsal number for Wednesday night’s pier repairs. Rook can request the white original and the worker’s blue carbon now. Preserve the request and the refusal. The worker keeps the carbon for pay. Hold the contents, staff number, exact issue time and testimony for the later investigation. The hearing can remind players who left it alone.

**Handoff.** At game speed, check the sandwich, telephone, index, receipt, carbon and the change of window with text up, muted and on skip. Sam stands behind the counter. Keep dispatch offscreen and let the worker offer the blue slip before opening the ledger. A return for A17 must leave Kit’s call, the wage dispute and the driver’s copy intact. Open Ada’s book at the breeder column for M8 before matching the two older cards.

### 4. Kennel book | Second comparison

[Open Ada’s kennel book](latch-and-breakfast.html#kennels) for the private account route. For other histories, use Change route. Enter from County Records to retain the exact conversation. The shortcut assumes Kit has both older cards and the driver’s copy.

**The breeder column.** Kit finds M8 while Rook is still explaining. The litter index names the kennels where the litter stayed. W42 left at eight weeks. The breeder column settles it. Keep W42 separate from the older returns and from the animal Ada bought back. The vet supplies that card after the rescue.

**Before the cards.** Kit remembers Friday deposits from families and Ada checking her own pups for free. The county tracks changes of keeper. A private sale can appear in the index without a charge to the rescue fund.

**Two returns.** Rook hands over the cards from the notebook. Let the player choose either injury first. Read the book against the front of each card, then turn it over to confirm the mark. Keep a confirmed pair visible on a wrong attempt. Test the shoulder first so the tea joke can fall away just before Kit points to Friday. Preserve both calls about appetite and the measured wound. On Thursday Coyle shows Ada two reports naming the same driver and offers a visit on Monday.

**Friday.** Reveal K72 directly below K61 only once both matches are in. Give the player time to read the weight and feeding instructions before Kit recalls asking Ada to wait and ring the old driver. Hold on Saturday’s folded towels. The player can ask about the driver or sit beside Kit. Both routes reach Monday’s visit to the front pens and the May sale. The Saturday collection matters to Ada. Only Kit identifies the front pens. Keep K72’s fate open. Kit will ask Mum how to reach the former driver on the island. The man on Marsh Road is a later hire. Save the signature check for Chapter 5 and the apology for Chapter 6.

**What Rook writes.** Keep both returns and Friday on screen. Challenge claims about knowledge of the fraud or the cause of the injuries. The finding records the sequence. The case file can also record the name appearing twice and Monday’s visit. If Kit gave a private account, she asks for the same readback Rook gave her. Stop here for the first playtest question. Give Wick a moment before Kit unfolds the driver’s copy. Check the live pickup against the morning transfer and leave for the marsh pen.

**Staging and rehearsal details.** Use the book prop and existing portraits as stand-ins. For the game, frame Kit’s finger on the line, the card backs, the chair she nudges out and Wick’s chin on Rook’s knee. Check the rows with the longest choice menu visible, muted and on skip. Dates, weights, diet, margin line and the wording of the pen visit are provisional. A missed clue or a wrong choice never consumes a record.

## Evidence for the rehearsal

| Reference | Purpose | Evidence limit |
| --- | --- | --- |
| A17 | Connects the report and payment | Sam can confirm approval. The shared number alone identifies neither the writer nor the order. |
| W42, litter M8 | A current ward animal, marked collected yesterday and due again today | Leads to the pen. Dispatch lists the transfer. Check the pen in person. |
| W08 / K16 and W11 / K61 | Two historic records indexed under Ada’s kennels | Establish the returns. These are different animals from W42. |
| K72 | Friday’s sale after K61 came back | Does not establish Ada’s private reasoning. |
| Separate buy-back card | Ada bought back a former kennel animal last week and asked the vet to keep its collar | Hold his placement for Chapter 3 and the handler’s identification for Chapter 6. |

The desk rehearsal compresses page turns, travel and clerk dialogue. It tests whether the player can distinguish ward numbers from kennel marks. Test with no hints first. If players succeed by copying digits but cannot explain why the sale matters, change the presentation before adding more records.

## Second half to rehearse

### 5. Marsh Road

[Start at the lay-by](latch-and-breakfast.html#road) or take the road from the kennel book summary. The shortcut uses the selected cottage history. Play through breakfast for individual promises. Kit needs a named person to take over W42’s dressings. His file already says he went home. The morning transfer and the afternoon pickup use the same number. Only the pickup is still pending. Reading, stepping away and losing a battle never expire it.

**Block the fork.** Kit hands Rook the driver’s copy and heads down the footpath with her key to the pen. The licensed rescue pen is independently run. Kit has staff access here without entering Coyle’s works. Keep the van on the road and the driver’s companion across the path. Frame the unsigned receipt against the wheel. The driver has more stops. His signature would make him responsible for an animal already marked collected.

| Approach | What changes |
| --- | --- |
| Show both dates | The driver puts the pen down and goes to check. Kit unlocks the staff gate. |
| Challenge explicitly | The rehearsal lets the reader select a result. A win clears the path. Losing or withdrawing keeps the copy and offers both peaceful routes. In game, restore Wick’s ability to travel and let withdrawal happen during battle. |
| Follow the van | Let Wick pick the track by the rattle at the second fork. Show her ear lift and turn with sound muted. The driver parks at the loading gate. Kit opens the staff gate. |

### 6. Holding pen

**W42.** Kit reads the tag before anyone signs. Give her the copy back. On every approach the driver names the foster coordinator at East Quay as his next handoff. Kit knows her through the placement photos. Show both sides of the receipt. It carries no dressing instructions. The coordinator is legitimate and the final home unknown. If the driver missed the dates on the road, he checks them here. Let Rook hear the practice confirm the bed over the phone or stay by the bars and hear Kit confirm it on her return. The driver cancels the original pickup, countersigns the transfer for observation and gives Kit the carbon. In this draft the practice always has room. Any future refusal needs a confirmed alternative before moving W42.

**Leave the opening clear.** Frame the bay, enclosed run and carrier together. W42 pulls the blanket through the bars a little at a time. Keep it in sight as the gate opens. Let the player step back with Kit or give Wick room by the fence. W42 can work the corner free himself or Rook can lift it and move away. Both routes need only Wick, with any party size. He travels with Kit to the practice. No recruitment decision here.

**Home.** Kit returns with the carbon and confirms admission. If Rook has yet to tell Kit about the ledger, tell her here before discussing cover. Otherwise Kit has had all day to think about the bills. Kit acknowledges that Coyle gets a copy. Only the private route has Rook ask directly about her name. Remember the offer to sit with Mum separately from the walk to the ward gate. If Rook kept Kit’s limit, acknowledge it here without reopening the pier conversation. Hold that for Chapter 3.

**The second card.** The vet calls after filing the transfer. The practice sends Rook a private copy on afternoon rounds. The vet reports the earlier buy-back. Rook asks where the dog went. Show K03 on the old dog’s card. Rook distinguishes him from K72. The practice checks the placement and calls back early in Chapter 3. Rook and Kit learn together where he lives. Keep his kennel number legible for the later comparison. Ada’s handwritten request to keep the collar becomes visible only after the call ends. Keep the seller, the dog’s fate and the collar’s significance out of the clinical note. Sam has the billing index alone. Save the outgoing call and competing collection request for after the will.

**Production checks.** The driver, companion, van, bay, W42, carrier, carbon and card need staging. The rehearsal uses existing props and text. Test Kit turning the key, visible tag, blanket, Wick’s turn and loaded van at gameplay speed, muted and on skip. Keep the signature, admission and private card distinct on reload. Once the van reaches the pen it stays there until the transfer.

### 7. Ada’s will | Cottage kitchen

[Start with the will](latch-and-breakfast.html#will) or return to Kit after the treatment card. The shortcut assumes the rescue is complete and Grace asked for a call. Use Change route for the other chapel history. To carry a specific promise to Kit’s mum, play from breakfast.

**Keep the papers separate.** Leave the card by the hall phone. The solicitor’s packet is in the kitchen, addressed to both. Let Kit open it or have them open it together. Show the cottage first. Hold on Rook before Kit turns the page. The next page gives Kit the kennels, grounds, enclosures, office, washhouse, equipment and supplies. Both can use the drive. Neither has to stay or breed. Kit keeps her existing access. Leave both personal letters sealed. Lettie’s challenge concerns the cottage. Never assume Rook asked her about the will.

**What Rook can promise.** Let Rook admit they wanted Ada to ask them home, or listen to Kit’s pitch for Pip. Rook offers help on every route. Keep one agreement in the chapter summary.

| Offer | Kit’s terms | Later check |
| --- | --- | --- |
| Feed money | Half the first order. Kit shows Rook the bill first. | No standing commitment to pay for winter feed. |
| Morning rota and repairs | Kit has fixed the latch. Feed the pups at her mum’s at four while Kit is on shift. | Mum takes over after the feed. Meet Kit after her shift at the kennels before the practice opens. |
| Space | Two lower shelves in the cottage for clean bedding. | Leave the washhouse available for recovery. |

**Return control.** Kit stays in the kitchen. Wick follows Rook to the hall. Let the player hear the difference between the two cups or sit with Wick under the stairs, in either order. Revisits get short responses. Nobody starts the phone call for Rook.

### 8. The collar | Hall phone

**Who knows what.** The player dials from the practice card. Ask to see the collar or ask why Ada kept it. Both reach the message left after Kit’s visit. Someone from the council arranged to collect Ada’s personal effects. The note names no caller and never mentions a collar. The vet still has it. Rook arranges to visit at opening. Keep the name behind the request for the later practice record. No clue here identifies a ribbon or establishes a connection to Nell.

**Grace.** Only `spoke_grace` unlocks the choice. Calling tells Grace what the vet confirmed and what Rook has yet to see. She’ll meet Rook outside. Deferring leaves a visible reminder. Without the chapel request, skip both. In Chapter 3 account for the meeting or the pending call before Grace sees the evidence.

**Tonight.** Hold on Ada’s name beside the word “Council”. If Rook offered to sit with Kit and her mum, show them together before the shift. Honour the private route’s promise at the works gate. Let Wick wait for the light. The other route ends on their walk. Carry the visit to the practice forward on every route.

**Staging.** Rehearsal props stand in for the packet, letters, cups, card and notebook. Check the page turn, wet fingertip, stair pause, phone hang-up and lit ward window with text visible, muted and on skip. The estate explanation, appointment, feed time and Grace’s meeting are draft choices. Confirm them before scripting the next morning.

## Implementation and playtest checks

* [Ending](../../game/story/cannery.dlg) currently sets `chapter1_complete` after the title card. [Game state](../../game/core/game_state_data.gd) already counts that as Chapter 2. Keep the flag for compatibility. Add distinct visitor-seen and request-received milestones. A prior clear away from the desk needs a return objective. Resume the encounter once at the office, including after loading. Avoid re-entering the old `office_done` loop.
* [Case pages](../../game/case/case_pages.gd) currently name Harrow on completion and replace the office text when `found_watch_page` is true. Gate visitor text on the encounter, keep Ferris’s lead separate and preserve the current objective. Check [save labels](../../game/core/save_slots.gd) during each transition.
* Test direct, curious and disrupted runs. Include a clear without Lettie’s debt, a clear with the watch page, both seal outcomes and a battle win without Wick’s chin gesture. Check `wick_helped_seal` separately from `ring_spared`. Never require the torn page, the loan, the star or a statement from Grace.
* Preserve both selected cards and confirmed pairs when leaving or reloading. Offer corrections without consuming evidence. Check keyboard, controller, text wrap, muted audio, skip and rapid confirm. A reload after the first match must permit the second in either order.
* Reuse Harrow, Kit, Pip, Rook and Wick. Keep Sam clear of the open ledger and leave the blue slip visible before the comparison. Test the pen sightline, space for Wick to lie down, gate access and the van exit in greybox.
* Stop the first test at the book. Ask what A17 proves, why Kit knew the number, what Ada did next and which animal needs help today. Then reveal the dispatch copy and ask where to go. Record the first hesitation and whether the player needed Kit’s hint. These are proposed tests, not playtest results.
