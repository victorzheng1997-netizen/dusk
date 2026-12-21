# Chapter 5 | The People We Trust

Production started 19 December 2026. Writers only. Spoilers through Chapter 6. The chapter is playable in Godot from start to finish. The dialogue is also available as a browser rehearsal.

[Play the interactive rehearsal](chapter-5-rehearsal.html)

For a first reading, start with the phone call. Use the right arrow for a single action, number keys for choices and the left arrow to undo. Notes shows what Rook has recorded so far. For a second reading, change the notebook question and when Kit spoke about the pier. Scene jumps use sample progress. The rehearsal never opens a game save.

The rehearsal tests the phone version, including the driver’s handwritten explanation of where he left the dog. Kit corrects her statement before signing. The harbour crew’s practice bout is represented by dialogue choices. Transfer numbers, the county inspector, Mrs Vale and the two families are draft details. So are Lane, Croft, the 14 August shift and the wording of the emergency entry. Leave the precise time and how the practice recorded the call open for Chapter 6. The porter handles ice deliveries on the quay, separate from the ward staff. The section below preserves the staging alternatives for review.

[Story outline](storyboard.md#5--the-people-we-trust) · [Kit](character-bible.md) · [Chapter 4 ending](../../game/story/fire_flat.dlg) · [Direction](../DESIGN.md)

**What would make Kit put her name to a statement when it could cost her the keys to the ward?** Last week she took a night off and three beds emptied. Tonight she stayed, helped a dog into the van herself and still lost track of him. Let the player help her find him. Then give her the first move.

## Playing the chapter

Moved here from the handoff on 21 December. The chapter ends with `chapter_five_done`. The [controller](../../game/world/chapter_five.gd) places each scene.

1. **[Thursday night](../../game/story/trust_flat.dlg).** After Chapter 4, talk to Wick or use the notebook at the flat.
2. **[Friday morning](../../game/story/trust_morning.dlg).** The foster dog's reunion on the ramp, then Kit signs her statement.
3. **[The quay](../../game/story/trust_quay.dlg).** Meet Tug, with an optional practice spar (`spar_tug`), and ask Tug along. Until the chapter ends, Coyle's lad waits in the east cannery yard. Beating his level 17 Rivetusk adds the ward card to the case file.
4. **[Three investigations](../../game/story/trust_investigations.dlg), in any order.**
   - Who got paid: bill 906 at County Records, Mrs Vale's arrivals book in `vale_home`, and blue ticket 318.
   - Who took them home: the May ledger, the Christmas sofa photo, the former driver's April ferry log, and Ada's order book at the cottage.
   - Nell's night: what Lane could not see from the cannery steps, the 14 August shift sheet at the weigh office, and the K03 entry in the practice daybook.
5. **The kennels.** Kit owns up to the shift swap, then rings the family chosen for the green blanket.

The west quay stall gains an optional match in each of Chapters 3, 4 and 6. See the [encounter notes](../battle/chapter-5-encounters.md).

## First playable scene

After Chapter 4, talk to Wick or inspect the notebook at number 6. Staying in the flat keeps the offer available. Starting Chapter 5 plays the callback. The scene ends at bedtime with `trust_callback` and exactly one of `trust_gate_slip` or `trust_wash_key`. Continue resumes in the flat and keeps the original notebook question. The case file records that the dog is safe. The dish uses the existing two knocks as a sound stand-in. The scrape and radio are described in text.

The morning ramp scene reads those flags. The works wash bay is separate from Ada’s washhouse. Mrs Vale is the carer with the arrivals book, distinct from the woman with the ramp. See [Tug’s encounter plan](../battle/chapter-5-encounters.md) before implementing the slip. The later staging notes remain proposals.

## Design review

[Tug A and B](../../art/reference/creatures/tug_ab.png) · [Foster dog A and B](../../art/reference/creatures/longleg_ab.png)

Vic approved [Lane B and Mrs Vale A](../../art/reference/portraits/lane_vale_ab.png), Tug B and foster dog A on 19 December. Keep Lane’s green work jacket and pencil, Mrs Vale’s plum cardigan and pinned hair, Tug’s umber coat and curling whitecaps, and the fawn lurcher’s teal collar. These paintings are references for production. Check Tug’s shoulder under the skiff and the rope between his tusks. Keep the frost wind-up distinct from the resting ice. For the dog, block three careful steps down the ramp, a turn and a wait for the woman. Her lead stays attached while she returns Kit’s rolled lead. Keep both hands and the dog visible above the text box. Test the turn muted.

## Thursday night | Stay by the phone

Start from `chapter_four_done` at number 6. Offer the chapter from Wick or the notebook. Wait keeps the flat explorable. On acceptance restore Rook and Wick on the floor by the bedroom door, cord taut. Keep the crossed out question visible. The phone rings before either of them gets up.

> **Rook** Did you get through?
>
> **Kit** I rang her back first. She's brought the torch in. She's going to wait by the gate.
>
> **Rook** What did the gatehouse say?
>
> **Kit** The van went out at eight. It was back in at ten past.
>
> **Rook** With the dog?
>
> **Kit** I asked him that. He went out to have a look and now I've got his radio in my ear.

Let the player ask one question while they wait.

* **How far is it to hers?** Kit says it takes twenty minutes each way. Rook writes the two times side by side. Tomorrow Kit has kept the gate slip for them.
* **Where would they put him?** Kit says the wash bay if the ward's shut. Rook asks who has the key. Tomorrow Kit has the wash bay key on her ring and opens it for an optional look.

> A voice comes over the radio. Kit puts the receiver down. Through the open line, two quick knocks and a long scrape.
>
> **Kit** Can you hear that?
>
> **Rook** A bit. What is it?
>
> **Kit** His dish. He stands on the edge to get the last bit out.
>
> **Rook** Have you got him in front of you?
>
> **Kit** Yeah. Hang on, love. Let me get your foot out of it.

If the bowl is out, Wick puts a paw on its edge. Otherwise she lifts her head at the scrape. Give the player the line **“I'll ring her. You stay with him.”** If `fire_helped`, the woman recognises Rook's voice. Otherwise Rook introduces themself and learns about the tall gate here.

> **Woman** Can I come and get him?
>
> **Rook** Can you give him a hand up into the car? It's his back legs.
>
> **Woman** I've got a bit of a ramp from my old girl. I'll put it in.
>
> **Wick** Are we going to bed?
>
> **Rook** In a minute.
>
> **Wick** I'll warm your bit up.

Cut on Wick stretching out on Rook’s side of the bed. Morning on West Road, the woman has come to the kennels to return Kit's lead. Let the player see the dog walk down the ramp, double back and wait for her. She brought him home last night. The gate slip records a van. The driver left him in the wash bay without telling Kit. Establish that last fact through the driver's own account before putting it in the case file. Leave the reason open.

**Rehearsal question.** Does finding him on the phone give enough relief? Try a second version where Kit hears the dish, then the player takes Kit the last few steps to open the wash bay. Prefer the phone version if hearing the dog and meeting him in daylight carry the moment. A playable switch to Kit would be new for this sequence.

## Friday morning | Kit goes on record

Walk up from the bus stop. Give the dog room to turn on the ramp. Once the woman leaves, Kit asks Rook to walk with her to the works. Rook remains on leave. Kit chooses who hears her account and checks the words herself.

* Use [MissingProgress.pier_known](../../game/core/missing_progress.gd#L263). Either `kit_private_note` or `missing_private_account` means Rook knows. Kit brings the register. She starts a fresh statement in her own words. Rook keeps the private page closed.
* With only `kit_partial`, Kit picks up after Ada’s invitation and explains what she told Coyle. With neither disclosure she gives the full account here. She told Coyle where and when Ada would meet her while asking for leave. He refused. She couldn't reach Ada. Rook obtains the register at the works counter while Kit goes to put her name to the statement. Give her the same decision without making her wait for Rook's permission.
* On both routes the register proves she signed in. It cannot account for her whole shift. Keep Ferris's dock cards separate. Later, hanging the lead back up, she tells Rook she turned down a swap that morning, before Ada asked to meet.

> **Kit** Do you remember my first night with the keys?
>
> **Rook** You sent me a picture of them.
>
> **Kit** I sent it to everybody. I could've had that night off. I said no before Ada even rang.

Test the proposed photograph against how often Rook and Kit were in touch. If it feels too close, start with Kit trying to fit the wash bay key back on the hook and saying “Someone offered to do that shift for me.”

## Two ways into Nell's night

Open the notebook at the line the player actually wrote. Grace saw the steps. Nobody has established that Nell went inside. Keep the working map of that search separate from last night's gate slip and the pier repairs on the night Ada died.

| First question | First playable task | What changes on the second visit |
| --- | --- | --- |
| `fire_route` · Where were you working that night? | At the cannery steps, ask a former night porter to mark their post on Grace's sketch. Walk up to the bridge and turn back. Mark where the steps disappear behind the wall. | At the counter the porter recognises the post on the sketch and helps find the shift sheet. The player adds the attendant's name beside the post. |
| `fire_rota` · Who else was on with you? | At the works counter the porter remembers who worked in the ward that night. Find the two overlapping shifts and take a copy of the shift sheet. | Walk the two posts with the porter. They stop Rook at the bend and point out where they lost sight of the steps. The player draws the gap beside the names. |

Both places stay open. If visited out of order, bank the inspection and change the porter's next line. Never make the player repeat the walk. If neither flag survives, offer both questions at the notebook. The porter, shift sheet and blind spot need approval and a sightline test against the actual map. Avoid adding another eyewitness to Nell.

**Payoff.** The shift sheet tells the player where the night attendant filed emergency treatments. At the practice, choose the date of Nell's disappearance and turn the page. Compare the handler's signed entry with the breeding book and buy-back card. Let the player recognise K03 before showing Barney's name. An incorrect K72 match leaves both numbers in view. The finding puts Barney in the handler's care. Nothing on that page mentions Nell.

> Wick slips her nose under Rook's wrist.
>
> **Rook** Sorry. Am I leaning on you?
>
> **Wick** No. You've read that bit three times.

Rook closes the book. Give control back outside with Wick still beside them. No deduction chime. Save the handler's account for Chapter 6.

## Friday on the quay | Give the player a stretch outside

On the first trip across the quay after Kit signs, let the player follow a fish barrow down to the water. If the player takes another path, show the barrow again on the walk back to the kennels. The crew still feed **Tug**, the retired Breakwater, on Fridays. Show Tug freeing a grounded skiff with a shoulder under the bow. A deckhand waits with a fish. Tug swims past the fish to fetch the loose towline first.

Proposed story recruitment per the [roster](../creature-roster.md#chapter-5--the-people-we-trust). Let the player take the line and walk it to a bollard. Tug follows them back up the slip. Try an optional practice bout with the crew before Tug joins. Declining or losing still lets the player help and recruit Tug. Keep the ferry records reachable without winning.

Show the frost forming on Tug's shoulders before the heavy hit. Study introduces Ice. Test Fire and Water with the guaranteed party, no reliance on Moss or Hob. Check actual levels from Chapter 4 saves before using the [planned curve](../battle/progression.md). No new stats approved. Decide how the crew covers Tug's Friday routine when the party is full.

## The two investigations | Let the player choose the order

After Kit signs, pin two destinations alongside the notebook lead. Keep each result on its own case page. Let the player walk away mid-comparison and return with the same papers turned over.

### Who got paid? | County Records and a foster home

1. Collect the treasurer's reply to Rook's Chapter 3 request. Set the practice receipt for bill 906 beside the original claim and replacement copy. Ask **“How many times did the council pay out?”** Two sheets alone are insufficient. Let the player turn each claim over, inspect Coyle's signed declarations that the expense was unclaimed and match the two different settled transfers. Sam cleared both. One practice payment, two full reimbursements to Coyle.
2. Walk with Kit to a foster carer. Let the carer find the week by turning back from the next arrival. Compare the empty arrival page with the full week claimed. Keep this separate from the woman who collected the long-legged dog. W42's missing signature was a dispatch error. His destination remains unknown.
3. On the way out, the worker from the wages queue lets Kit copy blue ticket 318. If `ticket_request`, acknowledge the earlier request for the white original. Otherwise recall the disputed night rate. The worker checks who is within earshot and refuses to talk here. Hold the testimony for Chapter 7.

### Who took them home? | Kennels, quay and kitchen

1. Lay the May ledger beside later ward cards. Let the player follow one year forward. Ada stopped receiving injured animals after the Monday visit to the front pens. The ward continued admitting them. Kit spots the torn-ear patient's number and fetches the Christmas photograph. Give her the [family call](storyboard.md#5--the-people-we-trust) intact. Hold on Kit when the woman asks what happened to his ear. The family surrendered him healthy to Coyle. They dispute Friday because they returned their keys on Tuesday. They contacted Ada a few weeks before she died.
2. The island office forwards the former driver's number. Kit asks whether he signed either report. He denies both. Compare 3 April (W08, K16) and 11 April (W11, K61) with his run sheets and the ferry log for each day. His van stayed on the island. Let an attempted accusation reopen the signatures with **“Whose name can we read? Who saw him write it?”** The Marsh Road driver took over years later.
3. Ada's return ticket dates her visit three weeks before her death. Turn the ferry times over. Match waiting families' numbers to the next day's cancellations and Coyle's refunds. Kit recognises two numbers from her copy of the list on the fridge at Barney’s. Confirm the calls, then let the player choose one family to ring about taking a surrendered animal directly. Neither the trip nor the cancellations establish how the injuries happened.

## Close | The bedding

After the three findings and the Friday visit to Tug, bring the player back to the kennel phone for the chosen family's story. If they reached the fridge early, let them book the call then. No repeat puzzle. Keep the other family available on revisit.

> **Rook** Did Ada say when she'd bring him round?
>
> **Man** After breakfast. I said we'd have to get him something to sleep on.
>
> **Rook** Did you?
>
> **Man** I got as far as the front door. There she was with an armful of blankets.
>
> **Kit** Ask him if she wanted them back.
>
> **Man** Is that Kit? Tell her I've still got the green one.
>
> Kit turns towards the empty hook behind the door.
>
> **Kit** We looked everywhere for that.

Let the player hang up. Kit takes the spare lead off the desk and puts it on the hook. End here. Keep the sealed letter and K72's photograph for Chapter 6. Save at the kennels with all three findings readable and the chosen family remembered.

## First rehearsal and production checks

* **First slice.** Play the callback, ramp reunion and Kit's statement, then walk both notebook routes to the treatment book. Ask a first-time player where the dog slept, why Kit spoke now and what K03 proves. If they think Barney was seen with Nell, revise the evidence interaction before adding more dialogue.
* **Camera.** Start the yard at 31° pitch, 25° FOV, 24 m, ahead −1.6 m. Frame dog, woman and ramp together. Try 22° and 16.5° between Kit and Rook for the keys. Hold the bridge view at walking height until the player marks the gap. Keep yaw neutral until the sightline works in both directions. Aim the book insert above the dialogue box. Return to the door and Wick before releasing control.
* **Art and sound.** Reuse the flat, phone, pencil, map and kennels. Rehearsal needs dish scrape, receiver contact, ramp footfalls, key hook, Wick's wrist nudge and the paper reverses. Scope the wash bay, counter, bridge angle, slip and foster visit against existing maps. Bring A/B designs for Tug, the long-legged dog and any new recurring faces before production. Check the phone room tone cuts on hang-up, quay loops survive the bout and the last call leaves room for Kit.
* **Checks.** Cross both questions with all four disclosure histories and both foster callers. Try all six investigation orders. Save after each handoff, on either side of the bout and midway through bill 906. Confirm fast advance, skip, repeat visits, full party and Continue preserve the same people, evidence and objectives. Review Low and High with the longest choice visible. These checks are planned.
