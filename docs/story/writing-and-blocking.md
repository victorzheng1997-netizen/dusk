# Writing and blocking Dusk

> Historical drafts and research. For current scene work, use the [master dialogue and text guide](dialogue-and-text.md).

Research notes for Chapter 1, 12 December 2026. The examples below are rehearsal drafts from before the writing pass. The [playable scripts](../../game/story) include revisions made during integration, including keeping the kennels in the school coat conversation.

## Start with the slippers

On the [quay](../../game/story/harbour.dlg#L15), Rook remembers the phone call about Ada. Wick remembers bringing both slippers. That's the standard I'd use for Dusk. Two people can be in the same room, love each other, and remember completely different parts of the worst morning of their lives.

The stiffness tends to creep in when a character briefly takes on the writer's job of briefing the player, or when the narrator describes a gesture the player is already watching. Keep the narrator for things a sprite can't give us. A thumb still fits through the hole in a school coat. We know how long Rook has had it, and we can feel what their hand is doing.

## What working writers do

* [NomnomNami on writing visual novels and RPGs](https://nomnomnami.com/blog/posts/2023-04-18-tips-for-game-writers) decides what a character would refuse to say and reads the lines in that voice. Try this before adding hesitations. What can Ada say easily while she's busy upstairs that she couldn't say looking at Rook?
* [Amanda Lynn Chartier on dialogue revision](https://www.gamedeveloper.com/game-platforms/10-tips-for-writing-better-mobile-game-dialogue) gives different characters the same message and compares the results. Try getting Rook inside out of the rain. Ada might say “I've just put the kettle on.” Wick might say “You're getting my side wet.” If the lines swap easily, look again at what each speaker wants.
* [Scott Benson on Night in the Woods](https://cartridgelit.com/2018/05/15/interview-scott-benson/) describes using the player's clicks to control rhythm. [Jon Ingold on Overboard!](https://www.pcgamer.com/how-the-studio-behind-80-days-made-one-of-the-best-games-of-2021-in-just-3-months/) wrote to a working prototype and gave players ways to pursue longer ideas. Decide where a player gets to sit with a thought. In the [bedroom](../../game/story/cottage.dlg#L232), give Wick's “No.” its own click. We need a moment to wonder why a worn ribbon matters.
* [Emily Short on interactive prose](https://emshort.blog/how-to-play/writing-if/my-articles/the-prose-medium-and-if/) explains how a description can suggest the player's next action. A precisely chosen detail can do the work of a direction. Test whether the player actually finds the door.
* [Inkle on Heaven's Vault](https://www.inklestudios.com/2017/05/08/heavens_vault_progress) describes triggering reactions as the player moves. [Yarn Spinner's annotated script example](https://github.com/YarnSpinnerTool/YSDocs/blob/main/docs/getting-started/writing-in-yarn/lines-nodes-and-options.md) separates spoken lines, commands and options. On paper, mark what happens when the player approaches, what happens on a click and what only happens if they ask.

## Five scene rehearsals

### Let Ada dodge the question

At the [school coat](../../game/story/prologue.dlg#L47), Ada is upstairs secretly getting a puppy ready. Rook thinks she might ask them to stay. The current exchange explains both sides. Opus suggested keeping the coat description and trying this exchange.

> **Ada**  You'll still come round for tea?  
> **Rook**  Is that all you're asking?  
> **Ada**  Bring biscuits, then.

The last line gives Ada a way to ask for another visit without admitting how much she wants one. The risk is that a new player won't know about [the kennels](rook-and-wick.md#L36). This is the one explicit mention of taking over in the current script. If that matters here, try “I thought you were going to ask me to stay.” Avoid explaining the joke afterwards.

### Give the camera something to catch

At the [bus stop](../../game/story/prologue.dlg#L95), the player reads “Rook lifts the puppy with both hands. The camera clicks.” The [existing performance](../../game/world/prologue.gd#L333) includes the lift, shutter sound and flash. It also contains a better story. The puppy looks at Rook while Ada tries to get a photograph.

```text
@pose memory camera
ada(warm): Hold still, both of you.
@pose memory photograph
> She's looking up at Rook.
@pose memory ask
ada(soft): What are you going to miss?
```

Try a second reading with “Ada never does get her to look at the camera.” The first stays close to Rook. The second lets the narrator smile. Keep the original question and all three answers. The photograph turns up again in the bedroom, where Ada finally gets to supply the caption.

A staging trap matters here. The [dialogue box](../../game/dialogue/dialogue_box.gd#L173) runs pose commands until it reaches something to display. The [prologue](../../game/world/prologue.gd#L255) finishes the previous gesture when a new one starts and suppresses sounds during that fast finish. Simply deleting the text between photograph and ask can skip the shutter. A silent version needs an actual pause that the player can advance. Check fast input and muted audio as well as normal reading speed.

### Let the player leave the kitchen

The [ticket pickup](../../game/story/prologue.dlg#L64) ends with “Rook buttons both tickets into a pocket. The front door is behind the boots.” The second sentence suddenly sounds like directions. Try giving Ada one last practical worry as Rook leaves.

```text
@set packed_ticket
@pose memory pocket
ada: Mind the boots by the front door!
```

Ada is still upstairs. She knows where the boots are without seeing Rook. The existing repeat inspection confirms both tickets by touch. If a first-time player misses the exit, restore the explicit location.

### Carry the player's tone through a branch

In the [inn](../../game/story/inn.dlg#L14), the player can ask about Ada, demand a list or order supper. The replies sound different up to the moment all three paths lead to “Who did you serve last the night Ada died?” On the supper route Bryony just said Lettie's full name. A moment later she says it again as if the conversation had started over.

Try keeping the question on the first two paths and letting the supper path use what Rook just learned. The first label takes the warm and cold paths. The second follows the third bowl of stew. Both go to the same clue.

```text
=== bryony_ask_last
rook(wary): Who did you serve last the night Ada died?
bryony(wary): Lettie Morrow.
@goto bryony_drink

=== bryony_supper_last
rook(wary): Was she in the night Ada died?
bryony(wary): She was the last one I served.
@goto bryony_drink

=== bryony_drink
bryony(wary): {Port and hot water, just before midnight.} I made it myself.
@clue inn_drink
@if met_lettie -> inn_compare
bryony(neutral): There by the stairs. Mind the bowl. Still hot.
@end
```

This outline requires redirecting the three incoming jumps. It adds a click, so compare it with a version that repeats the drink line in each branch and shares only the clue command and aftermath. Check both witness orders. The important invariant is that the player hears who was served last, what she drank and when, whichever approach they chose.

### Give Pike somewhere to go

Neon picked the [cannery confrontation](../../game/story/cannery.dlg#L79). In [Will Rogers' account of staging Reach](https://www.willnrogers.com/post/designing-a-narrative-scene), a character who once led the player starts backing away from them. The change in who controls the conversation becomes visible. [Emily Short on scene pacing](https://emshort.blog/2008/05/04/plot-scene-by-scene/) describes using a quieter stretch between demanding scenes.

Try this with the existing words first. These are directions for the team, never text for the player.

* **Before the fight.** Pike holds the gap. As Rook presses him, he gives up half a step, still blocking the way. His eyes go to the office window just before “Keep it down.” Rook offers to go to the station. Pike looks back at Rook. Now we can see who he's afraid of.
* **After the fight.** Keep Pike there through his offer of tea. Let him leave on that awkward kindness. Currently the [walk away](../../game/world/encounters.gd#L67) happens after the conversation. Moving it earlier would require staging work and a check that the gate still opens correctly.
* **Alone.** Widen the frame enough to see Wick stop Rook reaching for the notebook. Keep “Yours first.” Keep the four crescent marks in Rook's palm. That's exactly the kind of detail the player can't see at this scale, and it changes how we understand the whole interview.

## A pass at the desk and a pass in the game

1. Give each person a private objective. Write the one fact a player must learn even if they skip every optional conversation.
2. Walk through the scene silently. Mark where everyone stands, what they can see, what their hands are doing and the instant something changes. Put production notes in comments or cues. Give the player only the details worth noticing.
3. Read both sides aloud. After each reply, ask which word or action prompted it. If the reply could follow any line in the scene, try a more specific response.
4. Play the shortest route and one curious route. Advance quickly once. Check whether a gesture lands before its reply, whether choices arrive after enough context and whether a clue survives without audio.
5. Ask a fresh reader where they're going, what they think just happened and what each person was trying to avoid saying. A missed destination needs clearer guidance. Two plausible readings of a goodbye can both work.
