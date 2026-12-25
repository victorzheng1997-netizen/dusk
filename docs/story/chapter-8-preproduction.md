# Chapter 8 | The Last Light

20 December 2026. Draft for Vic by GPT-6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Writer spoilers through [Home](storyboard.md#epilogue--home).

[Play the dialogue rehearsal](chapter-8-rehearsal.html) in a browser from this checkout. The first reading starts the morning after the crew rescue. Choose **Change reading** for the van, a different goodbye, Kit's other decision, the clock or a scene jump. Jumps assume the required history and omit earlier optional replies. Arrows step through lines, numbers select a response and I opens and closes the private case file. Back restores the earlier choice. Reload clears the reading. No game data is read or written.

## First Godot build

The [game script](../../game/story/last_light.dlg) and [world controller](../../game/world/chapter_eight.gd) implement this reading. The rehearsal above preserves the earlier sample histories. The live version differs in these ways.

1. After Chapter 7, talk to Wick on either ending map. Decline to stay, or accept to arrive on the quay in daylight. Approach Kit at the pier head. The case file can be read before the meeting. The notebook questions offer retries during it. After a reload, approach Kit again to resume from the last accepted argument.
2. Walk east to Kit at the ferry landing after the vote. The landing completes Chapter 8 and takes Rook to the kennels. Use the books or talk to Kit. Mum and the crew can cover six nights. If Rook can cover Tuesdays, Kit reopens. Otherwise she passes the list to the pen. This is a proposed rule for Vic to try. It is independent of the rescue and separate from all three offers.
3. Leave the kennels. Meet Grace at the bench west of the pier. Go to the cups at the back left of the cottage kitchen. Rook follows through on the offer to Kit before finding the tin. The original goodbye and clock state carry through. Ask Wick for another walk after the Home card to replay just that scene.
4. On the final walk follow the quay west or release Confirm and hold it again for 0.85 seconds to cut to the bench. The short route gives Wick the lead. The long route ends at the far end of the bench. Wick comes back to Rook. Replaying the walk keeps the Home finished label. Normal interactions return after Home.

The playable pass uses existing sprites, expressions, props and sounds. The table, forms, poster and phone book reuse existing art. Grace and Rook use standing poses by the bench. A launch takes Coyle and an escort out to the ferry. The tin itself still relies on narration. Dedicated motion, a full visual and listening review on both graphics settings and Vic’s creative review remain open. The staging and save proposals below are design targets.

## What to try first

Go straight through with the crew. Before opening the notebook, see if you can explain why Kit still needs to speak after Rook has the register. On the van reading, press the weakest claim each time. Can you tell which witness can correct you, and why? After the meeting, try offering the same help to Kit under both decisions. Record the first line where you wanted to interrupt or walk away.

The [storyboard](storyboard.md#8--the-last-light) fixes the outcome. This draft proposes a public council meeting at the pier, with the crew present because their names are circulating. Silas wants to get them cleared and keep Sam out of the record. Give him a fair hearing. He can be right to defend the crew and still be wrong about the cards. The confrontation is the final playable challenge. No new battle, party level, optional job or perfect deduction score gates Home.

## The pier

Start from either Chapter 7 evening set after the last chin hold. Offer the next morning through Wick. Keep the player free to remain there until they accept. On arrival let them walk from the tide board to the mugs on the table. Kit can report on the drops at two or wait while Rook listens. The player steps forward after Silas names Pike and Coyle.

| Player action | What it establishes | If challenged |
| --- | --- | --- |
| Question the six o'clock cards | [Ferris](../../game/story/marsh.dlg) (`gate_admission`) punched the lot. He last saw everyone together at supper at 9:30 pm. | The stamp cannot put the crew inside the cannery or on the pier. Ferris wants his brother paid. Leave their whereabouts open. Retry at the notebook question without repeating Silas’s claim. |
| Give Kit the floor | The [register and statement](../../game/story/trust_morning.dlg) (`trust_statement`) do different jobs. Kit signed in at ten. She told Coyle the place and time when she asked for an hour off. | If Rook reaches for the register, Kit corrects them and speaks for herself. Keep her earlier offer of a shift swap private. |
| Ask Pike who heard the time | [Coyle told the room](../../game/story/cost.dlg) (`cost_room`). Pike can quote Silas and describe walking him downstairs. | Kit cannot supply the next link. The ticket records timber. Return to the question without replaying her disclosure. |
| Attribute the order | A [second witness](../../game/story/cost.dlg) (`cost_j7_voice`) recognised Sam's voice after both men left. Quote the order exactly. | Pike stops an overclaim. Never expose the name, window, queue, diary or hut. Neither Silas's words nor his departure settle what he intended. |
| Find the advance booking | [White 318](../../game/story/cost.dlg) (`cost_original`), staff 14, plus the clerk's memory put Sam at dispatch before midnight. | The 5:05 cart docket is delivery evidence. The 4:10 report is Pike's. Neither gives the order time. The timber corroborates planning. It cannot identify a voice. |
| Put the finding beside 318 or ask Silas directly | [Silas knew](../../game/story/cost.dlg) (`cost_early`) who ordered the boards when he signed a finding naming Pike alone as organiser. Both approaches expose the omission. | The first lets the blank page sit. The second makes Pike challenge the promise Silas made him. Silas admitting the omission aloud is proposed. |

Kit brings the meeting back to the animals with [W14 and W18](../../game/story/cost.dlg) (`cost_pair`). The council can act on the claims immediately. It suspends Coyle's contract and transfers care to the independent pen and practice. Make no ruling on criminal sentences. On the crew route Kit names the yard. Hold the poster until the last corner sticks. On the van route she names the slip and recalls the two o’clock watch. Stay with her until the ferry pulls away with Coyle and the books. Keep all six safe on either route. Neither rescue is replayed.

## Home

A week later, approach Kit at the kennel desk. The six boxes are ticked. Pip has found a use for the phone book. Kit has already decided when Rook arrives. In one reading she wants an overnight partner and keeps the washhouse free. In the other she wants a shift that ends and passes the list to the pen with each family's permission. In both, hear her make the first call. Let the player offer one concrete thing. If Kit reopens, pay the practice directly or help weigh the animals at six. If the pen takes over, cover one last checkup or help load the carriers at six. Either way, the couple on the last boat may need a room. Carry that commitment into the walk home.

At the quay, sit at the opposite end of the bench. Let the player look out or back towards the washing. [Grace](grace.html) picks the place for Nell. Leave the inscription to her. Return control with the cottage path in view.

In the kitchen, keep the clock as the player left it. The dated note underneath the tin lining comes from the day Rook left, before the [first city phone call](../../game/prologue/opening.dlg) (`d4_call`). The [goodbye](../../game/story/prologue.dlg) (`morning_goodbye`) changes what Ada meant to do before the call. No recorded answer gets a reminder to leave the line clear. Never fabricate a childhood choice. Hold on Rook smoothing the note and reading it again. Let the player advance. The biscuit wrapper wakes Wick beside Gull, away from the door. Show her open one eye and move before she speaks. Let the player share the biscuit. Waiting costs nothing. Go outside when ready. Let Wick lead or take the long way. No objective, deduction chime, hidden collectible or encounter on this walk.

## Direction for the Godot pass

The HTML uses existing busts, a harbour view and a kitchen still as stand-ins. Action lines stand in for motion. The [camera guide](../art/hd2d-style-guide.md#camera-direction) gives starting values. Test these in engine before locking them.

| Place | Frame and light | Motion, sound and release |
| --- | --- | --- |
| Pier | Overcast morning. Start at harbour pitch 32°. Keep the tide board behind the approach and the rail clear. Frame Kit and Silas at 22° pitch, 16.5° FOV, default yaw. | Mugs pin the cloth. Paper lifts on the order. Silas catches Kit's page. Let wind and enamel contact survive the music drop. Keep the camera off Joss and out of the crowd during testimony. |
| Table and landing | Try a 48° pitch, 14° FOV insert centred on both sheets. Return wide before the vote. Keep the ferry ramp clear of portraits. | Build legible 318 and finding props, hand contact, turn and hold. On each rescue route show the poster or officers before the cut. Return to Kit, never an empty table. |
| Kennels and bench | Warm window light over the desk. Lower to Pip at 18° pitch, 17° FOV. Hold both ends of the bench in one wide shot against late sun. | Stage the chin lift, book slide and settling paw in order. Let Grace close the gap herself. Test the drying line and ferry sightlines. Restore walking view facing home. |
| Kitchen and walk | Lamp over the tin, unlit doorway at frame edge. Frame the note from above, then widen to include both sleepers. Follow Wick at the usual quay angle. | Tin click, paper crease, optional clock, stretch then chin. Check the ribbon and Gull's idle pose. Let the walk finish at the steps or bench. Hold on movement before the Home card. |

Budget the mug, loose page, register, poster, bench, note and biscuit props, seated poses, handoffs and Wick's stretch. Check existing art first. Review any new key designs with Vic. At 640 by 360 protect the hands and page above the shade at y 180, feet above y 262 where possible. Check the longest menu with both portraits, muted, Low and High, normal 45 characters per second, 25 and 90, immediate advance and skip. Capture approach, decisive action and return using the project shot tools.

## Proposed save contract

* Require `chapter_seven_done`. Use `cost_escaped` or `cost_caught` for the landing. Recover from `cost_crew` or `cost_van` only when the result is missing and the route is unambiguous. Flag inconsistent fixtures for migration. Never infer the rescue from current party members.
* Rebuild notes from `punch_cards`, `trust_signed`, `cost_testimony`, `cost_timber`, `cost_finding`, `cost_pike` and `cost_manifest`. Check old saves against completed required scenes. Offer a source recap for missing entries. Never require optional `ded_shift`. Keep the private account out of public minutes.
* Proposed new state records the last accepted argument, vote, landing, Kit's decision, offer, memorial, tin and walk. Save after each accepted argument. Wrong answers return locally. Resume before any unanswered choice. Apply the suspension and handover once. Set `chapter_eight_done` after the landing and `home_done` after the walk. Keep a pre-walk checkpoint for replay.
* Read `miss_kettle`, `miss_pups`, `miss_ada` and `clock_wound`. Stage Gull independent of the active party. Verify his home placement on migrated saves. On skip, finish prop transfers once, release the camera, restore followers and suppress stale case hints. Test leaving and returning from both directions, reload after every choice, repeated interaction and a held Confirm across each cut.

## Decisions for Vic

1. Keep the second witness private throughout, or give Joss a voluntary public appearance? The draft protects them. A public appearance would need their own reason to take that risk.
2. Let Kit decide independently as rehearsed, or connect her availability to an earlier promise of help? I would keep both rescues equally viable. No permanent rule selects her ending yet.
3. Keep the spoken admission or let the missing entry speak for Silas? Try both ways of pressing him before deciding.

## Verification

The first traversal missed a retry that repeated Kit’s testimony. After review, Chrome checks exercised both wrong answers on the time cards and both on the witness question. Each returned to the relevant choices without replaying Harrow’s opening or Kit’s statement. Also checked the case file shortcut with the transcript open, Back across all three offers under both kennel decisions, the rescue locations and both landing actions.

The revised traversal reached all 133 lines and 96 combinations of rescue, memory, clock, Kit’s decision and offer. It counted 18,432 paths to Home, stopping each branch when it revisited a line. These are paths through choices, including retries, not distinct endings. No horizontal overflow at 1440 × 900 or 375 × 812. This is a silent desk rehearsal. Human pacing, native controls, sound, blocking, save migration and in-game playthroughs remain open.
