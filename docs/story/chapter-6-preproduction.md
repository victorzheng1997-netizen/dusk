# Chapter 6 | What Ada Knew

19 December 2026. Writers only. Spoilers through the ending. First pass for Vic. The [storyboard](storyboard.md#6--what-ada-knew) supplies the events. The route, lines, staging and save points below are rehearsal proposals.

[Play the six-scene dialogue rehearsal](chapter-6-rehearsal.html). Opus drafted the letter and Grace scenes, Neon drafted the records and ward interview, and Astra wrote the connecting scenes and integrated both reviews. The rehearsal tries the washhouse opening, a possible route through the gate and the map ending. Croft sees Coyle turn towards the marsh path. Where he went after that remains outside the witness account. Check the sightline and access to the ward before production.

The history menu samples the first family, the second call and the optional photograph. Other histories share the same reading. The rehearsal uses no game saves. Puzzle sounds stop after the records comparison. Keep the later map correction quiet. The rehearsal still needs Vic's read.

## First playable in Godot

The [game script](../../game/story/knew.dlg) and [route controller](../../game/world/chapter_six.gd) now cover all six scenes. From a finished Chapter 5 save, check the books or talk to Wick at the kennels. Kit still offers the old follow-up call. Choose Start Chapter 6, go to the washhouse door and use the desk afterwards. The photograph has an inspectable front and reverse. The game describes the towel in the garden to match the existing picture.

At County Records use the counter. At the weigh office examine the ledger. Either can come first. Both lead to Croft at the cannery gate. The conversation takes Rook to Grace's front room. If you leave before telling her, talk to Croft at the gate to return. After telling her, use the front door and approach Croft again. The final map choice sets `chapter_six_done`. The kennel desk keeps the second family available.

The [staging](../../game/world/knew_stage.gd) uses existing props, the approved Croft A sprite and the current cannery yard. Grace has a dedicated generated room. Both visits now cut from the cannery steps to the [lower ward](../../game/world/lower_ward.gd). The camera follows the party inside, then looks down past the stairs to the pen. Grace stops outside the gate on the return visit. The player stays at the cannery interaction point during both sequences. Check the gestures and audio at normal pace, on skip and muted. Vic chose [Croft A](../../art/reference/portraits/croft_ab.png) on 19 December. The teal jacket and silver forelock carry through to the dialogue bust and case file.

## The walk Grace asked for

Ten years ago Rook drew Grace a search map. In Chapter 3 she [kept the pencil](../../game/story/missing.dlg) (`missing_pencil`). Let her bring it back. She gets to decide where the walk stops.

Build the chapter around two visits to the same gate. The first time, the player needs to understand the distance from the stairs to the yard. The second time, they know the way and have to let Grace set the pace. Keep the geography identical. Change who leads, where the camera waits and which sounds carry.

## 1. From the kennel desk to the washhouse

Start at [the end of the first family call](../../game/story/trust_investigations.dlg) (`trust_close_hang`). Offer the chapter at the desk and through Wick. Keep the other family on the phone menu before and after starting. If the player stays in Chapter 5, leave Kit with the lead and the phone. A chapter start should be a deliberate choice.

**Try Opus's washhouse opening first.** Cut to the following morning. Walk across the yard with Kit to the doorway where [she made K72 a bed](../../game/story/paper_trail.dlg) (`paper_friday`). Keep the desk as a second staging option if the new location loses the privacy of the scene. Kit admits she expected instructions for running the kennels. Let Rook choose how to give her room.

* “Want me to go?” Kit says, “Stay. Just don't watch me read it.” Rook turns to face the yard with Wick.
* “I'll put the kettle on.” Kit says, “Two sugars. I'll be a minute.” Let her call Rook back before they get far.

Kit reads in silence. Keep the page facing her. Use the boiler man's number to bring them back together, then “Can I read you a bit?” Give Ada's words to Kit. Try the [original Thursday wording](../../game/story/paper_trail.dlg) (`paper_remember`) against the storyboard apology.

> **Kit, reading** I said, “He's signed it, Kit.” He hadn't. I went over on the ferry and asked him.
>
> **Kit, reading** I'm sorry I made you feel daft. I should have waited with you till Monday.

Keep the line about Ada starting to explain herself again. Let Kit stop when she reaches the photograph. She has already apologised to the other family on the phone. Cut the repeat about the torn ear, especially with K72 still on screen. Ada wrote before the buy-back. Leave Barney, Nell and the gingham out of her letter.

Kit hands over the photograph. Let the player turn it over. “Somebody’s given him a towel.” Let Kit smile. Leave the player to remember what Ada put back on Saturday. Give the photograph back to Kit. She puts it inside the envelope. No copy of her letter in the journal.

| What the player recognises | What it adds |
| --- | --- |
| K72, Friday 12 April, no fish | Ada followed up with his family. The towel photograph is recent evidence of one placement. |
| The Christmas sofa picture from Chapter 5 | A different family surrendered their dog with his ear intact. Kit has already made that call. Keep the pictures visually distinct. |
| K03, Barney | Ada bought him back while tracing returns. Finding gingham came later. The apology predates that discovery. |

Give the player the phone back. [Grace asked for a name](../../game/story/missing.dlg) (`missing_solve`). Let Rook give her both workers and their posts before asking for an account. Kit can contact Croft through work without telling a colleague what Rook suspects. Until someone introduces the person at the gate, use a visible description for the speaker. Knowing a signature gives Rook no face to recognise.

> **Rook** Lane was on the steps. M. Croft had the ward.
>
> **Grace** How do you spell that?
>
> **Rook** C, R, O, F, T.
>
> **Grace** I've got it. Are you going to see them?
>
> **Rook** If they'll see me.
>
> **Grace** Come round afterwards. I'll be in.

## 2. Two people on nights

Give the player a question they can answer before meeting Croft. Who was meant to cover the ward while someone went upstairs?

* **County Records.** Find the old yard gate repair claim filed under the works. Sam signed for a replacement latch. Let Rook check the location against the search sketch so the player knows which gate to look for. Approval alone says nothing about installation.
* **Weigh office.** Check the ward staffing provision for that period against the 14 August sheet already copied in [Chapter 5](../../game/story/trust_investigations.dlg) (`trust_nell_sheet_right`). Sam approved payment for two ward staff each night. Lane was outside on the steps, Croft in the ward. Shaw came on at six the following morning. Let the player place the names beside their posts. Leave the second ward line empty.

Either order. Keep the first find when the player walks away. Once both are in hand, make the comparison available on the spot. If the player puts Lane inside, let Wick ask who was out by the steps. Show the copied sheet beside the provision. Never send them back for paper they already have.

The file can now ask who covered the second post. Only Croft can say what actually happened. Keep the signed claim, the staffing provision and the duty sheet separately readable. No conclusion about where money went or what Sam knew that night.

## 3. Down from the works

Kit meets Rook at the cannery steps. Arrange access with Croft in advance. Establish who can let them in before scripting. Avoid assuming Kit still holds keys. Establish a safe, quiet route away from occupied pens. Keep the visit narrow enough that nobody can count animals against current claims. Save the manifest for Chapter 7.

Walk from the bend Lane marked to the yard gate, then to the foot of the stairs. Turn the camera back along the path at the landing. The player should be able to point to the gate, the pen entrance and the stretch hidden from the steps. Check the actual sightlines in both directions before locking this layout. Today's fittings cannot establish the condition of the gate ten years ago.

Croft starts with an ordinary job. Give Rook the choice of asking about the latch or the bell first. Each answer leaves the other question available. Let the player ask about the second person themselves.

> **Rook** What did you use to shut it?
>
> **Croft** Bit of washing line. You had to pull the gate towards you to get it round the post.
>
> **Rook** Could you hear the bell from here?
>
> **Croft** Oh, yes. I used to take the stairs two at a time.
>
> **Rook** Who stayed down here?
>
> **Croft** Nobody. I did both floors.

Hold the view from the stairs. Let Rook put the notebook away and ask what Croft saw coming down. Apply the lesson of [the hearing](../../game/story/fire_flat.dlg). Get the account before offering the name, the collar photograph or Rook's theory. Establish how Croft recognises K03 and exactly where they stood. Check the signed treatment entry against their account afterwards.

The first firm sighting in this draft is Nell at the open pen. Croft finds the yard gate open afterwards. Let the player trace a possible route on Rook’s copy of the map. Label that route as an inference. Only use the storyboard’s direct sighting at the gate if the stair view supports it. Barney was frightened. He attacked her and she died. Give that fact a plain sentence and room to land. No playable reconstruction, attack image, timed rescue or battle. Keep Wick with Rook. Return control at the foot of the stairs with a clear way out.

**Before scripting:** settle the limit of Croft's sight as Coyle carried Nell into the marsh. Check the timing against [Lane’s lock rounds and the search lamps](../../game/story/trust_investigations.dlg) (`trust_nell_walk_round`). Block a credible vantage for the part they witnessed. If the view ends at the gate, find support for the rest or leave it open in the file. Croft cannot supply Ada's motives or the later pier orders.

## 4. Grace's room

Go to Grace in private. Kit comes too. Leave the notebook closed. If Rook starts with “I don’t know all of it,” Grace can cut in with “Then tell me the bit you do.” Rook tells Grace directly that Nell died, where, and how they know. Let Grace ask about the dog herself. Keep the storyboard exchange about fourteen and four. Kit knows how old Barney is. Grace takes her glasses off and does the subtraction.

Give Grace the time to get her coat. The player can offer an arm or go ahead to open the door. If offered, Grace hands Rook her glasses to hold while she does the buttons. If Rook goes ahead, she calls them back for the glasses. Carry the choice into the walk. No decision about whether Grace should meet Barney. His care continues.

## 5. The gate again

Croft meets Grace and Rook at the works. Grace leads. Let her stop at Lane's bend, look back towards the tide gauge and ask to be shown where Nell came in. Move only when she asks. A player who reaches the gate early finds a place to wait.

> **Grace** That's the back of the wall I could see.
>
> **Rook** From the gauge?
>
> **Grace** Yes. Can I have my glasses?

Rook hands them back. Grace takes out her original map. The player can hold down the corner while she marks the gate. Reverse the [Chapter 3 handoff](../../game/story/missing.dlg) (`missing_solve`). Rook was the one who needed a copy then. End on Grace folding her map. Leave a visit, a photograph or neither for Grace to decide later.

## Production questions for the rehearsal

* Try the full walk twice. If the second trip drags, cut travel to the steps and keep the last stretch playable. Preserve a direct way to start the next chapter without repeating testimony.
* Keep battles on the existing quay circuit. Test whether the investigation carries a chapter without a new compulsory encounter. No recruitment reward for hearing what happened.
* Prototype with the [scene library letter](../art/scene-library.md) and stand-ins. Use Croft A for production. Budget Kit's private reading pose, the towel photo and reverse, Croft's hand on the post, Grace's glasses and coat, two people holding the map, and Wick choosing where to settle. Check the wet stone, stair shadow and yard sightline against Chapter 2 camera practice.
* Let a real bell upstairs interrupt an ordinary task before the account. Show Croft turning to it for muted play. Test the link between floors, rain under the roof, the return to outdoor sound and loop seams. Keep paper, glasses and gate sounds attached to contact. No discovery sting.
* Rehearse both doorway choices, records orders, first questions and door choices. Check the late family call, walking away at each inspection, repeats, skip and Continue after the letter, either record, the account, telling Grace and the return walk. Restore who leads, who has the glasses and which map is in hand. Keep chapter titles and objectives free of the outcome.


## Carryover checks from Neon's route review

| Starting state | Rehearsal check |
| --- | --- |
| `chapter_five_done` | [Wick and the books](../../game/world/chapter_six.gd) (`destination`) offer Chapter 6. Separate the chapter offer from the phone. Green means school first, blue means bakery first. Hide the second number only after `trust_other_family_rang`. |
| [Grace's three routes](../../game/story/missing.dlg) (`missing_ribbon`) | Start with the shared request at the gauge. Only mention an earlier phone call if earned. Grace recognised her stitching and could not date the last wearing. The ribbon alone never places Nell in the ward. |
| `trust_counter` or `trust_returned` | The register for the night Ada died is back at work either way. The [copied shift sheet](../../game/story/trust_investigations.dlg) (`trust_nell_sheet_right`) concerns Nell's disappearance ten years earlier. Both notebook questions converge on that copy. |
| `fire_photo` or no detour | The [puppy picture](../../game/story/fire.dlg) (`fire_photo`) stays on the carer's fridge. Rook cannot hand it to Grace. If Grace later asks for a picture, ask the carer for one. |
| `trust_lad_card` or no fight | The [intake card](../../game/story/trust_works.dlg) went back to the lad. Only the wording survives. Neither a battle win nor Tug joining unlocks the ward. |

Refresh Kit, Grace and Sam's case notes when the player learns each fact. Keep K03's treatment entry distinct from Croft's testimony. The former driver denied signing the reports. Nobody here saw who wrote his name. Keep the cause of the other dogs' injuries open. Reserve the rescue count, the crew choice and the pier witnesses for later chapters.

## Decisions for Vic before locking dialogue

1. Rehearse the washhouse doorway first or keep the storyboard desk? The doorway pays off Kit's bed for K72. The desk gives her a place to lay the letter flat.
2. Test the gate as a deduction first. The alternative needs an unobstructed view from the stairs. In either version, Croft sees what happens at the pen.
3. End with Grace marking the map, or let her say “Not today” when Rook offers to ask the carer about a visit? Try the map alone first. It gives Grace the last action without asking her to consider another meeting yet.

## Pacing decisions, 19 December 2026

Vic asked Opus to settle these after the pacing and balance pass.

1. **Leave Grace's house straight away.** Once Rook opens the door or offers an arm, the scene cuts to the works, the same way Croft's account cuts to Grace's house. The front door still works for a save made inside her room.
2. **Turn the latch claim over.** At County Records the player turns the sheet themselves and finds the back blank, echoing K72's photograph. The blank back is the finding: approval, but no fitter and no date.
3. **No new fights in Chapter 6.** The three quay stall matches stay open through the chapter for players who want experience. Chapters 3 and 4 also award none on the required route. Tune Chapter 7's story opponents to Chapter 5's exit levels, with the quay matches as optional headroom. When the planned 100 point curve goes live, move Chapter 6's 400 point budget into Chapters 5 and 7 instead of earning it here.

Astra assembled the route and scene plan. Opus proposed the washhouse, Ada's callback and the limits of Croft's view. Neon checked carryover, clue access and the later rescue boundary. These were independent proposals. The rehearsal is a draft for Vic's direction.
