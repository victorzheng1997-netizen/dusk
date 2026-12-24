# History: Dusk

What each stretch of work added, newest first, moved out of the [handoff](HANDOFF.md) on 15 December 2026. Sections keep their dates and describe things as they were then, so trust the code and `git log` where they disagree. Add a dated section here when a piece of work lands, and keep the handoff to the current state.

## Less waiting on tools | 24 December 2026

Opus went through two weeks of agent history to see where time went, then timed each fix on a quiet M5 Max.

- **Tests.** The check that Rook stays gender-neutral read the whole story again for every label. It now reads it once: 15.5 s to 0.01 s, and a full run from about 40 s to 29 s.
- **Fights.** `tools/balance.sh` takes several `--try=` changes and runs them at once: four in 10 s, not 36 s, with the same reports.
- **Filming.** `tools/shoot.sh --together` films shot lists side by side: three in 47 s, not 99 s. A clip can vary by a frame or two between takes, filmed together or alone. At most three `shoot.sh` recordings run at once, whichever agent started them. Stopping one now closes its copy of the game.

## A Windows version, and downloads for friends | 22 December 2026

Both versions are on the [releases page](https://github.com/victorzheng1997-netizen/dusk/releases) as Beta 2, and the README links to the newest.

- **Windows.** `tools/export_windows.sh` builds it on the Mac: one program with the game inside, so it can't lose its data file. The **Windows check** workflow plays it on a real copy of Windows and keeps pictures. That machine draws in software, so speed on a real PC is unknown.
- **Mac.** The zip is now `Dusk-Mac.zip`. START HERE used to say right-click and Open, which current macOS no longer allows. It now gives the System Settings steps.
- **START HERE** is one page without spoilers. The walkthrough, the music credits and Check this Mac are in Extras. The words are in `tools/friend`.
- Neither version is registered with Apple or Microsoft, so both computers warn people the first time. Stopping that means paying for a developer account or certificate.

## Lines the mystery was missing | 22 December 2026

Opus read Chapters 2 to 8 in playing order and listed what a newcomer would never be told. Opus and Neon wrote these lines together, and Vic approved them.

- **Why Sam did it.** At the pier Rook now names Nell, the latch and the ribbon. Silas says Coyle rang Sam the night she died, then won't say who Sam rang. Kit passes on Grace's leave to say Nell's name.
- **Nell and Coyle.** Rook asks him where she is at the slip. If he got away, Rook and Kit talk about it in the net loft.
- **Pike** says what he was paid for. **Joss** says the repair gang never came, and a cart went past after five.
- **The yellow scrap.** Rook works out that it came from the collar. Croft says Coyle took Barney off the ward the next day.
- **Rook's call to Grace** in Chapter 2 now gives the reason for ringing about a collar.
- **New to the story:** Coyle asked Pike to sign early, and took Barney away the next day. The people pages for Sam, Pike and Croft match.
- **Still open:** bill 906 goes nowhere after Chapter 5, Chapter 2 has a lot of codes, Chapter 5 gives away the ferry trip before Ada's letter, and Ada's letter in Chapter 3 already says she has finished with litters.

## Changeable buttons, and two unreliable tests | 22 December 2026

**Buttons** is in Options, Gameplay, on the title and in the pause menu. It lists what each key does, or each controller button if that's what the player is holding.

- **Changing one.** Confirm on a row, then press the new button. If another action had it, the two swap, so nothing is doubled or left without one. Pressing the one it has now leaves it alone. The last row puts them all back for that device.
- **Always the same.** The left stick and D-pad move. The D-pad, Caps Lock and the system's own buttons can't be given away.
- **Spares** such as the arrows, Space, Enter and Square still work until the player gives them another job.
- **Prompts** follow at once, and a row that gets too long shrinks to fit. Keys go by their place on the board and show the letter printed there.
- **Where it lives.** `core/buttons.gd` has the usual buttons, names and rules. The page is `ui/buttons_page.gd`. Only changes are saved, in `options.cfg`. A saved set that makes no sense is ignored. Recordings show the usual ones.
- `test_buttons.gd` presses real keys and a trigger through the page. It hasn't been tried on a real controller.

**The tests.** Two had each failed once and passed the next time.

- **Rook easing to a stop.** The new TV mode tests left the game marked busy, as if a menu were open. The tests are dealt out differently each run, so it only showed when the walking test came next in the same copy of Godot. `run_tests.gd` now clears that, the options, the buttons, the clock and the pause before every test.
- **Crossing the marsh** (`Parameter "texture" is null`). Doors load the next room on a second thread. Without a screen, Godot can't safely make textures on two threads at once. A project with nothing in it but that gives about 140 errors a run, and none with a screen. `MapPassage` no longer loads ahead in tests. The game still does.

## TV mode | 22 December 2026

Larger text for playing across a room. **TV mode** is second in Options, Gameplay, on the title and in the pause menu. It starts off, and shows at once when changed.

- **In play.** Dialogue, choices, prompts, the conversation log, notes and hints are 3 points larger, about a fifth. Their sizes come from `Tv.pt` in `ui/tv.gd`. A very long line comes down a size before it climbs too far up the picture, and choices share one size that fits.
- **Menus and books.** Put one `GrowText` (`ui/grow_text.gd`) inside a page and its labels grow until they would touch a neighbour or leave their panel. A new page needs nothing else. `WITH` makes labels share a size and `FOOT` says where words must end.
- **Rook's notes** on people run over more pages instead of shrinking.
- **Fights.** Names, numbers, moves and results are larger. A list of six commands has no room to grow, and neither do some long button prompts.
- **Barely larger:** the chapter list, and the smallest labels on the party and people pages. They would need new layouts.
- **Button prompts** are fitted again when the controller changes.
- `test_tv_mode.gd` lays out every line and choice in the story, and turns the mode on and off in the menus.

## The rest of the visual review | 22 December 2026

Motion in fights, and the whole prologue at reading pace. The Pike fight, the four newest learned moves, the older bold ones and three more rehearsed fights all read well, and nothing there needed changing. Every faulty moment was in the prologue.

- **The goodbye at the bus.** Ada walks back for the photo and in again. She used to glide on still feet.
- **Ada's kitchen.** Six-year-old Rook walks over to the wool instead of appearing beside it. The Sootmouse hops out. Ada takes steps to reach Rook.
- **Sitting with the puppy**, under the table and by the bed at Laundry Row. Rook walks to the spot, then sits.
- **Finding Mr Dunmore.** The picture cuts round behind the advert. The shelter used to vanish in a wide shot.
- `test_prologue_steps.gd` holds Ada's steps at the bus. In the rehearsal Rook still jumps to the teapot in part 2, because the autopilot cancels the walk. It doesn't happen in play.

## Walks for six scenes, and a pause for a lost controller | 22 December 2026

- **Six scenes.** People now walk to their marks in `light_posters`, `knew_grace`, `light_finish` and `paper_safe_trip`. `walk_to` in `harbour_acting.gd` takes them round anyone in the way. A new pose or the end of the scene puts them on the mark.
- **The Sootmouse.** If Rook gets there before Kit, Kit hurries over during the first line instead of appearing there.
- **Outside the practice.** Wick is by Kit before the picture comes up.
- **The walk to the bench.** Holding Confirm to skip it now fades to dark and back.
- **`step_to`** allows for getting up to speed, so its last step is no longer a quarter of a metre long. Every scene that uses it gains.
- **Controller.** If the one in use drops out, the whole game pauses, fights and the prologue included, and a card says so. Confirm on the keyboard or the reconnected controller carries on. Nothing happens on the title or when playing on the keyboard. The card is `ui/controller_lost.gd`, opened by `controls.gd`.
- **Loops that move people in code** should wait with `Controls.next_step()`, because the tree's own frame signals keep going while the game is paused.
- `test_staged_arrivals.gd` plays the six scenes and fails if anybody moves over 0.2 m in one step. `test_controller_lost.gd` covers the pause. It hasn't been tried by unplugging a real controller.

## Second visual review | 22 December 2026

A shorter look at what the review of 21 December left out: motion, skipping, controller prompts and the newer screens. Prompts, the map, character pages, the loading note and chapter select were fine, and skipping leaves everyone on their marks. `test_visual_review.gd` holds the fixes.

- **Cottage call.** The camera sits to the right when the vet rings back, so it no longer cuts Kit in half.
- **Croft's scene.** The ward rota hung behind Rook's head and looked tucked into the hat. It's on the back wall now. Kit lowers their hand once Croft has the papers.
- **Wick trots over** when a scene starts with her further than a step from Rook. She used to slide there in 0.32 seconds from any distance (`_pair` in `harbour_acting.gd`).
- **Menus.** The field guide's unread marks end with the rule instead of running off the book. The save card names the place once, unless the last save was somewhere else.
- **Still to do.** People jumped to their marks in full view in six scenes (fixed the same day, above). Motion in fights and the prologue at reading pace weren't checked (done the same day, above).

## Chapter select and auto-advance | 22 December 2026

Two more from the quality of life list of 21 December. Bigger text came later the same day (above). Changeable buttons came after that (above).

- **Chapters** joins the title once a game has finished Home, and stays even if that game is replaced. Pick a chapter, then a slot. It asks before replacing a game. Loading shows the usual note about where to go.
- **Where a chapter starts.** The game now keeps a copy of the player's save as each chapter begins, so their choices and party carry over. The latest time they reached a chapter counts. Without a copy, the chapter starts from a ready-made game recorded by the thorough bot, with everyone befriended and the van route taken. The hint above the list says which it will be.
- **Auto-advance** is in Options, Gameplay: Off (the default), Slow, Normal or Fast. Each line stays up for its length at 12, 17 or 24 letters a second, and at least 0.9 seconds after its last letter. Cards stay longer. Choices, fights, the log and another window in front all hold it.
- **A gap this found.** After Chapter 4, nothing on loading or on the map said how to start Chapter 5. Both now point to the notebook in the flat.
- A sixth bot opens every chapter from the title, then plays Chapter 7 to Home by the crew route with the lines moving on by themselves.

## Quicker speed passes | 22 December 2026

The pass below took far longer than it should have, mostly on repeated benchmarks and on tools that were then thrown away. Vic asked how to avoid that.

- **`tools/bench_ab.sh`** times an older version and the current files in short turns. A view counts as faster or slower only when every round agrees by over 5%.
- **`tools/compare_shots.sh`** photographs the benchmark's views in both versions and compares every pixel. It saves the old, the new and where they differ.
- Both take their views from `BenchRunner`, so new benchmark views are covered too. Each was tried on planted changes as well as on matching versions.
- `AGENTS.md` has a short routine for speed work, with a time limit.

## Faster rooms and doors | 22 December 2026

Vic asked for more speed with no loss of picture quality. Old and new code were timed in turn, because the Mac's own speed drifts by up to 20% between runs.

- **Lamp shadows.** Godot redraws a lamp's shadows every frame while anything near it has a shader that reads `TIME`. People shared the plants' wind shader, so every lit room did this all the time. Walkers now use `actor_still.gdshader`, the same shader with the wind compiled out. GPU time fell 18 to 27% in the tavern, cottage, bedroom, office and chapel. Places with plants or nets by the lamps, such as the quay, are unchanged. Upright sprites turn with the camera, so `Harbour._turn_shadows` has their shadows redrawn while a staged camera swings.
- **Doors.** `MapPassage` loads the next room during the fade.
- **Arrivals.** `particle_warmup.gd` plays out steady mist, birds and dust in 4 steps a second instead of 30 before the first frame. Moths and leaves swirl, so they keep the short steps.
- **Picture check.** All 43 benchmark views match the old version to within its own flicker. In a separate shadow test with a close-up lens, about 30 pixels on the edges of the inn's staircase differ by up to 11 levels out of 255. With the game's own camera, 15 spots across the inn match exactly, so nothing was changed.
- **`tools/compare.sh` works again.** It still read a creature `status` that went with the old battle system. Routes with fights can differ between runs of the same code, because enemies pick moves at random.
- **Tried and dropped.** Fewer texture reads on walls, and a quicker move lookup in battle. Neither gained anything measurable.

## Greyhallow in gouache | 21 December 2026

The navigation map uses four painted views based on the Godot miniature. The afternoon illustration sets the layout for the morning mist, dusk and night versions. The labels, routes, pins, shimmer and notebook stay separate. The scene builder now writes reference renders outside the game.

## Greyhallow from the playable scenery | 21 December 2026

Replaced the navigation illustration with four Godot views of the town. The builder combines the harbour, churchyard, marsh and cannery scenery with the West Road, kennel, road and pen builders. Distances are compressed for the menu. County Records uses the town's building pieces and clock because the playable room is an interior. The map loads the finished views and keeps the glints, pin and prompts live. Rook's paper map keeps its own drawing and marker positions.

## Greyhallow map labels | 21 December 2026

Both maps start with small markers and a single name that fades in above the selection. Run toggles the names of all known places on the current map. Field notes uses the notebook's italic ink. On the town map a glowing white arrow marks Rook, pulsing gold diamonds mark next stops and a rose pin marks the player's choice. The three can share one place.

## Greyhallow in two maps | 21 December 2026

The town map now shows the harbour, the hill and the marsh in changing light. The story sets the time. A white arrow shows where Rook is, a gold diamond marks each next stop and a rose pin marks the player's choice. The strip below gives the walking route or warns when it is closed.

Open Field notes from the map or confirm a Greyhallow entry in Case File, Places. Rook's paper map follows the same landmarks and shows the latest note on each known place. Browsing it leaves the player's pin alone. Places outside town stay in the list.

## Where was I, next stop and skipping | 21 December 2026

Vic asked what quality of life features made sense and picked three of eight.

- **Where was I?** Loading a save shows a slip from Rook's notebook for about ten seconds: the last thing that happened, in Rook's words, and where to go next. It never stops play, and goes as soon as a scene or a menu opens. There are 71 lines, one for each turn of the story.
- **Next stop.** The town map marks where the story goes next in gold and opens on it. In Chapter 5, where the leads can be followed in any order, it marks every open one. The player's own pin still comes first. Options, Gameplay, Next stop turns off the marker and the note's directions.
- **Skipping.** Holding Run goes quickly through lines the player has read before, in any of their games. It stops at a new line, a choice, a fight or an ending card. Run has to be let go once after a scene opens, so running into somebody never skips them. After two old lines in a row, the corner says which button to hold. Skipped lines still go in the conversation log.
- **Saves from before this** have no record of what was read, so scenes can be skipped only once they have been read again.
- Two new bots hold Run through the prologue and through Chapters 1 to 8. `tools/shots/load_recap.json` and `skip_scene.json` film all three. No new art was needed.

## Character pages in the notebook | 21 December 2026

Vic wanted Rook's notebook to say who people are, for fun and world building. Twenty people have full pages, opened with confirm on the People tab. Rook, Wick, Ada, Kit, Pip and Grace get the most, then Gull and Jean. Bryony, Pike, Harrow, Sam, Tobias, Lettie, Coyle, Croft, Lane, Ferris, Joss and the vet have shorter ones. Opus wrote them and Astra reviewed the text. See the [design](superpowers/specs/2026-12-21-dusk-character-pages-design.md).

- **The look.** Vic found the first version "just text after the picture" and picked a mix of two mock-ups. The left page stays put: a taped photo, quick facts, a thing or two that belongs to them and the faces of people they know. The right page turns through Before, What they're like, Stories and Lately.
- **Stories.** Vic asked for fun memories for the people closest to Rook. Then Vic asked for more of them later on, so they now arrive from the bus in Chapter 1 through to Home. Some come from the approved histories and some are new. Vic approved them all, along with the ones taken from the draft notes for Pip, Gull, Grace and Joss.
- **Pages that grow.** Notes, facts and faces join as the story earns them. When Rook was wrong, the old line is crossed out on a card with the correction. Wick, Kit and Ada add the odd remark.
- **What's new.** A NEW tag marks a changed page, with dots on the People tab and the section. They clear once the new notes have been turned to (`notes_read` in the save). Old saves fill in from their flags.
- **Where it lives.** `game/data/profiles.json`, read by `game/case/profiles.gd` and drawn by `profile_view.gd`. Tests fail if a line waits on a flag the game never sets, a picture is missing or anything runs off the page.
- **New on the People tab:** Rook, Ada and Jean from the bus in Chapter 1, Pip once Kit hands over the key, Sam once he's introduced and the vet from the first visit.
- **New flags** remember six optional remarks, so a page only mentions what this player heard: `heard_slipper`, `heard_door_marks`, `heard_pip_speech`, `heard_sheet_bets`, `heard_lettie_knock` and `heard_lettie_lent`.
- `tools/shots/people_pages.json` films them. No new art was needed.

## The showcase runs to 21 December | 21 December 2026

Vic asked for a video of how the game has changed, and for `showcase/` to catch up with it.

- **The video.** `showcase/dusk-evolution.mp4` (1:51) shows the same walk, talk and fight in old versions of the game. Opus unpacked each version from git and filmed it again.
- **The page.** `showcase/index.html` has new stills from 15 to 21 December and a section on the later chapters. Pictures that said "Today" now have real dates. The old pictures all stay.

## Faces for the vet, Lane, the driver, the carer and Coyle | 21 December 2026

Five people with real scenes still spoke every line with one face. Astra painted seven more, and 31 lines now use them. No words changed.

- **New faces.** The vet is amused and concerned, Lane warm and shaken, the Marsh Road driver troubled, the practice carer amused and Coyle angry. A wary driver was painted too, but Vic turned down the finished portrait, so those lines keep his neutral face.
- **Looking the right way.** Lane and Mrs Vale looked off the screen, away from Rook. Both are mirrored, and the pale fringe round their hair is gone.
- **A test for missing faces.** A line tagged with a mood nobody has painted shows the calm face without any warning. `test_every_mood_in_the_story_has_been_painted` now looks for those.

## Visual review and its 18 fixes | 21 December 2026

Vic asked for a look over the whole game for visual bugs and blocked staging. Opus had both story bots play at reading pace with a picture taken of every settled line, then fixed all 18 findings. `test_visual_review.gd` holds the ones a test can see.

- **Out of the way.** The tree at Alder's moved along the street. Tobias leaves the frame at Ada's door and during Pike's call, and the phone box does in Clover's garden (`_stand_aside` in `harbour_acting.gd`). Wick waits in front of the upturned boat when Kit is met from the right. Rook stands on the far side of Kit at the washhouse when coming from the left.
- **Closer shots.** Tobias's first talk and the ferry clerk in Chapter 5 have close-ups, and the clerk stands clear of the lamp.
- **Fights.** A bystander or wild creature who would be seen against a fighter leaves until it's over (`see_through.gd`). Rook stands further back on Marsh Road and West Road, where one step forward used to cover the second friend.
- **Coyle's launch** floats at the waterline, west of the steps, and leaves that way. The near side of the boat is cut from the same painting at run time and drawn over the passengers, so they sit inside it (`_near_side` in `chapter_eight.gd`).
- **Fight screen.** Plates allow for long conditions and keep a gap. "Withdraw" stands clear of "Effort". Plates move over when the owner speaks and there's no room above. If a friend's plate is in the way, the words go below the owner's feet. Long lines stay on screen.
- **Text.** A scene can open with choices alone. The shade follows a line lifted for a long menu. Notices split evenly. The city flat's lines match its one room, and Alder's has a line before its choice.
- **Smaller.** Coyle's car is heard past the works and no longer drives through the yard. The pale plate by the door hinge that burned out in the lamplight is gone.

## A telephone on the quay for Pike | 21 December 2026

Pike's Chapter 7 scene says he waits by the quay telephone, but the quay had none, so he took his call from thin air. Astra painted a small call box on a post, with the receiver on its hook and with it off. It stands between the inn and Ada's cottage (`QUAY_PHONE` in `harbour_layout.gd`) and stays there all game.

- **The call.** Pike turns to the box, the receiver leaves its hook and goes back when the scene ends (`call_box` in `fire_props.gd`). The lamp in front fades so it doesn't cover Wick.
- **Why there.** His old spot by the west lamp is where the bench stands in Chapter 8.

## Real walks for eight more people, and phones held properly | 21 December 2026

Vic noticed Kit gliding, so Opus checked everyone the story moves. Eight people slid or shuffled on one or two frames. Astra painted each a four-frame walk: Croft, the Marsh Road driver, Coyle, his handler, the foster woman and Grace from the side, Pike and Ferris from behind.

- **Fights.** Whoever stands behind a fight used to reach their place in under 0.7 seconds however far it was, so Coyle slid in at up to 11.5 metres a second. `_step_back` in `battle_stage.gd` walks them there at a brisk pace and lets them arrive after the camera.
- **Scenes.** `Walker.stroll` walks someone along a tween and leaves them facing as they were. `walk_prop` in `knew_stage.gd` does the same for painted stand-ins. Wick and Kit use their own steps in the loft, and Wick and Grace at the bench.
- **Custody.** One officer walks down the slip. The other is already beside Rook, because that sprite is only painted from behind.
- **On the telephone.** Rook's phone pose had no readable hand, and the code laid a loose receiver across the face. Kit and Pike had no pose at all. Astra painted `pose_phone` for all three and Rook's `pose_phone_sit`, each holding the receiver. The desk receiver is hidden during a call, and the prologue's cord runs from the painted mouthpiece (`MOUTH` in `corded_handset.gd`).
- **To film them,** use `walks.json`, `walks_cost.json` and `walks_slip.json` in `tools/shots`, and `phones.json` for the calls. `test_walks.gd` checks that each set has four different frames.

## Dialogue review and Sam's ending | 21 December 2026

Opus read every scene from New Game through Home, plus the fight banter, clues and deductions. Vic approved the fixes and chose the ending. Neon gave the new lines a cold read.

- **Sam is charged.** Home never said what happened to him. Now Joss rings to say they gave the inspector their name, and Rook tells Kit. The case notes for Joss and Silas follow.
- **Two slips.** Kit posted her statement in Chapter 5 and had it at the pier in Chapter 8, so it's now a copy. Rook had already told the station about Tuesdays before Kit asked.
- **Clearer lines** for the ferry log, the family who moved out, Barney's blanket, Pike and the finding, and Kit asking about Coyle.
- **Consistency.** People ring each other and Lettie has a solicitor. The Marsh Road driver has a dog. Drownbell is "she" once Pike has said so. Times read "4:10 am".
- **Lane's scene is shorter and has a turn in it.** Nobody ever asked Lane about that night, and Lane was sure Nell couldn't have come past the steps. The walk to the bridge shows otherwise. Both visit orders and the notebook question from Chapter 4 carry through, the map no longer marks the bend before the player answers, and a notice points to the other half of the lead.

## A fight in Chapter 4, and a walk for Kit | 21 December 2026

A story-only player went about 87 minutes, by a bot estimate, from the Marsh Road driver to Chapter 7 with no required fight. Vic picked Astra's idea from a short list: a frightened Sootmouse that comes back to the kennels for one of Ada's jumpers. Opus built it, and Astra painted the curled Sootmouse and the jumper and gave the scene a cold read. See [the scene](story/chapter-4-preproduction.md#the-one-who-came-back).

- **Calm** replaces Befriend here. A battle can name the action, its reply and its lesson under `befriend`, and `"joins": false` settles a wild fight without anyone joining. Withdrawing from one of these heals the party.
- **`eases_if_left`** is a new habit: it lashes out after a hit and braces after a quiet round, never twice running.
- **Balance.** Four rounds. A casual player wins first time, ending on about 70% health with Wick and Gull. The finales hold steady. See the [report](battle/campaign-balance.md#the-sootmouse--21-december-2026).
- **Kit walks.** Kit had two near-identical stride frames. Astra painted a four-frame side walk (`walk_right_0` to `3`), used here and wherever `ward_motion.gd` walks Kit.

## Daytime water, unlit lamps and matching buttons | 21 December 2026

By day the harbour water was a pale, flat sheet and the lamp glass still looked lit. The shader was written for night, where its ripples are faint light on dark water, and sun and low fog washed them out. Astra gave it daylight waves in bands, depth, contact shadows at the wall, pier and boat, and a few sun glints (`day_water` and `day_quay` in `water.gdshaderinc`). The amber was painted on the lamp post itself, so `day_lamp` in `sway.gdshaderinc` turns the glass grey with a dark wick. The low haze is lighter on the quay and at the cannery. Every other day map with water gets the new surface. Night and evening keep theirs. GPU time on the day quay is unchanged (1.7 ms at 1080p High on the M5 Max).

Menus named buttons in the pixel font while fights used small caps. `Controls.prompt` now puts every button on the same cap (`game/ui/key_row.gd`), in menus, notices, the title and over people's heads. Two or more spaces in a prompt start a new one, a single space keeps a sentence together: "Hold {run} to run".

## A run hint, Quit and clearer Options | 21 December 2026

Vic didn't know there was a run button. After two seconds of steady walking the game now says "Hold Shift to run" once per save, with the button for whatever is being played on. Anyone who runs first never sees it (`run_hint_seen`, `_teach_running` in `harbour.gd`).

Options opens on its list of sections. Moving up and down used to run from one section into the next, so two Gameplay rows led straight to the graphics settings. Select now opens a section, up and down stay inside it, and Back returns to the list.

The pause menu has Quit game above Back. It asks first, saves, then closes. If the save fails it says so and offers Quit anyway.

## Recordings keep away from the player's saves | 21 December 2026

A one-off recording opened a map directly, skipped the title's check and autosaved over Vic's slot 1. `Game` now picks the save file at startup, so any launch with a `--dev-` flag uses `dev_save.json` whichever scene it opens. Scripts that open a map with no `--dev-` flag must set `Game.save_path` or a throwaway `HOME`.

## The case file after Chapter 1 | 21 December 2026

Every deduction used Chapter 1 clues, so for seven chapters the case file could only say "That doesn't connect." Astra drafted, Opus checked and built, and Vic approved the list. The [design](superpowers/specs/2026-12-21-dusk-case-file-design.md) has every pair and what it changes.

- **Eight deductions and twelve records** in Chapters 2 to 7, making 14 and 31. All are optional. Lines that gave an answer away before the player could make the link were trimmed.
- **The hearing** is answered from the case file, with a pointer and a guided way through each question. How Rook quotes the private witness is still a choice.
- **The screen** says when two records belong together and when a pair is already connected.
- **Old saves** get the records their story flags show Rook has seen (`SEEN` in `case_file.gd`), never a deduction.

## A shorter handoff | 21 December 2026

Opus cut the [handoff](HANDOFF.md) back to the current state. Its chapter notes were already in the chapter documents, except Chapter 5's, which moved to [playing the chapter](story/chapter-5-preproduction.md#playing-the-chapter). `AGENTS.md` now says what to read first, and the README covers the whole campaign.

## Optional fights that are easier to find | 21 December 2026

A story-only player goes about 87 minutes between the Marsh Road driver and Chapter 7 with no required fight, by a bot estimate. The optional fights in between were easy to miss, so they are now signposted. All of them stay optional.

- **Quay stall.** Open matches come first on the stall's menu, ahead of tickets and practice bouts. The case file names who is waiting, through the `match_open_<id>` condition in `dlg_runner.gd`.
- **West Road.** The Bellfry and Cindermoor stand on the cobbles, clear of the wall and signpost. Wick mentions the prickly one outside the vet's, unless they've already been beaten.
- **Chapter 6.** Tobias's last match opens when Chapter 6 starts instead of in Chapter 5. It is on the way to Records. A casual player with Wick, Gull and Tug wins it first time 84% of the time, a masher 26%. The finales are unchanged for a player who does every fight.

## A sound for every move | 21 December 2026

Eighteen moves had been borrowing another move's sound. Each now has its own, cut to its windup and contact: Snatch is a dart through leaves, Pry strains metal until it pops, and Tug's three ice moves crack louder as they grow. Opus made nine and Astra nine, all from CC0 recordings. A test keeps two moves from sharing a clip. See the [sources and edits](audio/battle.md#a-sound-for-every-move).

## One look for Wick | 21 December 2026

Vic spotted that fights still used the first Wick. Astra repainted the eight fight poses, the 23 city frames and the six puppy frames to match the walking set from 16 December: hair in clumps, warm light on the mane, a collar and ribbon. City Wick is darker with no grey, and the puppy has no name tag yet. The pale mane washed out to grey under the game's lights, so Wick's fur now carries a violet tint that matches the portraits, set per folder in `WICK_COATS` in `walker.gd`. The flame keeps its own colour. See the references for the [fights](../art/reference/wick/battle-b/README.md), [city](../art/reference/wick/city-b/README.md) and [puppy](../art/reference/wick/puppy-b/README.md).

The gate scene in Chapter 7 has more room. Rook stood behind the gatepost, touching the Rivetusk.

## Coyle's creatures split up after a faint | 21 December 2026

When a friend faints against Coyle, his creatures no longer both turn on the survivor. They split up, or go for the newcomer if he gives an order, and the order hits a little harder. A casual player with Crumb and Brim along now wins first time 82% of the time, up from 72%. The other parties hold steady. See the [balance report](battle/campaign-balance.md#coyle-after-a-faint--21-december-2026).

## Creature calls and a second investigation tune | 21 December 2026

All 19 species have a call, cut from real animals: a heron for Reedveil, a hedgehog for Cindermoor, a goat for Cairnram. The other side calls as a fight opens and Rook's first friend answers. See the [sources and edits](audio/calls.md). From Chapter 5 on, Astra's What We Knew replaces Inquiry wherever Rook works on the case, including the council hearing. See the [score notes](../music/README.md).

## Music for the serious fights | 21 December 2026

One tune played in all 33 fights. Astra and Opus each wrote a rough boss theme and Vic kept both. Astra's Behind the Gate plays for Pike, the Marsh Road driver and the Chapter 7 handlers, and Opus's Against the Tide for the foreman and Coyle. Everything else keeps the battle tune. A fight names its piece with `music` in `battles.json`. See the [score notes](../music/README.md).

## Rook's notebook at the star | 21 December 2026

On the marsh, Rook kneels with the notebook open. Wick nudges Rook's wrist, the notebook changes hands and the free one cups Wick's chin. Astra painted the two frames over `pose_kneel`, so only the arms move. See the [reference and prompt](../art/reference/acting/rook/notebook.md).

## Sound pass on the last three chapters | 21 December 2026

The council hearing now plays the case's music, Grace and Nell's bench the funeral's, and the last walk the homecoming's, which fades to the water after the last light. All three had the everyday quay tune. Chapter cards ease the music out over half a second instead of cutting it. The clock at the practice is no longer muffled by the roof. Chapters 7 and 8 gained the sounds their lines describe: the Rivetusk's two stamps (the same in the story and the fight), Coyle's car, the first bus, the letterbox, the mugs, the launch and the paperwork. Chapter 6 needed nothing. A test now checks that every `@sound` in the scripts has a clip. See the [sources](audio/foley.md#chapters-7-and-8). Vic approved it from a one-minute clip and kept the homecoming tune for the last walk.

## Close-ups for four companions | 21 December 2026

Tug, Reedveil, Roseshore and Maplebur have painted close-ups like the other companions, in the party book, the battle menu and the talks at Ada's. Astra painted them from the approved designs. See the [sources and prompts](../art/reference/portraits/companions/README.md). A health plate now widens for a long name, so it no longer runs into the number, and the party book leaves out the trait line for a friend without traits.

## Faces for Croft and Sam | 21 December 2026

Croft and Sam each spoke every line with one face. Croft now has shaken and relieved for the lower ward account, and Sam has uneasy and ashamed for the payment questions and his suspension. Astra painted the four and no dialogue changed. See the [sheets and crops](../art/reference/portraits/busts.md#expression-pass).

## Finales that keep up with Wick | 21 December 2026

Coyle's and the foreman's creatures gain a level or two against a Wick who has done most of the optional fights. The story route is unchanged. See the [numbers](battle/campaign-balance.md#finales-that-keep-up--21-december-2026).

## Cold read of the optional scenes | 21 December 2026

Opus read the 582 scenes neither bot reaches, and bots answering at random finished the campaign eleven times without getting stuck. Kit's morning call now matches the offer to ring, and Grace no longer thanks Rook for a promise nobody made. Every friend at Ada's has a line of their own beside their portrait, written to fit wherever they stand. Apostrophes and quotation marks match across the scripts and the case file. See the [review](story/campaign-pacing-review.md#cold-read-of-the-optional-scenes--21-december-2026).

## Two shorter calls and Clover's leaf | 20 December 2026

Kit's call to dispatch and the practice's call to the cottage say the same things in fewer boxes. See the [box counts](story/campaign-pacing-review.md#cold-read-after-the-revision--20-december-2026). Clover's portrait faces Rook in the garden. Rook kneels clear of the gorse, and Clover stops at the leaf before hopping in close. The first notice in each place is one line tall again. Since the campaign polish earlier in the day, its backing had covered the portraits.

## Clover's portrait | 20 December 2026

Clover has a painted bust and a small portrait. The bust shows in the party book and battle menu, and the small one in the case file. Astra painted two and Vic picked A, the upright one. See the [comparison and prompt](../art/reference/portraits/clover_ab.md).

## Pike at the cannery gate | 20 December 2026

Rook now asks who's on the desk as soon as Pike says Coyle can hear them. The saw marks, cottage drawer and time cards take fewer exchanges. Ferris's torn page still gets its full exchange. From the saw marks choice to the fight, the direct route fell from 27 boxes to 19 and the full investigation from 39 to 27.

## Cold read of the campaign | 20 December 2026

Opus read both rescue routes from New Game to Home as the player sees them. Rook now tells Kit why Nell’s death would hurt Sam, and the case file keeps the evidence for the vote. Astra advised on the open questions and Vic approved the answers. The funeral moves to Sunday, Rook asks Joss about Ada, and Ada's note no longer promises an object. See the [review](story/campaign-pacing-review.md#cold-read-after-the-revision--20-december-2026).

## Battle animation | 20 December 2026

Wick draws embers from her candle, leaves a fading trail on Lunge and draws the fire inward on Kindle. The larger burst depends on the target being Burned. Black Flame takes her light until impact. The party, wild creatures and opposing teams share the same move staging and use species-specific trails. Charges, diving strikes, defences and wide attacks use the original painted art and recorded effects. Extra sound accents play at normal speed. Max adds short-lived reactions in the wet stone, mist and water. The rules, plans and damage tables are unchanged.

Rehearse the [ten-move sequence](../tools/shots/combat_showcase.json) with `tools/shoot.sh tools/shots/combat_showcase.json build/combat-showcase`. The rehearsal stages a Burned target for Kindle. It does not play a scored battle. Compare with a fast round using the battle HUD. Check that guard breaks, multi-target attacks and the recovery after a charge are legible.

## Max lighting and effects | 20 December 2026

The [second Max pass](art/max-graphics.md#second-pass--20-december-2026) adds local bounce lights, moving foam, reflections in wet stone, drifting fog, wind gusts and elemental impact effects. High remains the default.

## Campaign dialogue revision | 20 December 2026

Rook and Kit now connect the earlier Records entry to Sam's fear before either rescue. Joss agrees to the quotation. Pike and Silas address the cottage search and collar. The deferred conversation, written request and will challenge have follow-ups. The hearing, Friday disclosure and pier testimony are shorter. Kit passes on Grace's invitation and Grace asks for a photograph of Barney.

## Max graphics and dialogue review | 20 December 2026

Astra added an opt-in [Max preset](art/max-graphics.md), paired 1080p and 4K benchmarking, 1% lows and an active fire attack in the quay stress test. Opus reviewed the dialogue. Astra checked the findings against the playable branches and recorded [recommendations for Vic](story/campaign-pacing-review.md).

## Campaign combat balance | 20 December 2026

Opus corrected practice healing and story experience in the simulator, carried a party through both rescue routes and tuned Coyle, Chapter 7 reserve scaling and Tobias’s Chapter 3 and 5 matches. See the [simulation results](battle/campaign-balance.md). All 934 automated tests and all three playthroughs passed with the polish changes included.

## Campaign polish after beta 1 | 20 December 2026

Astra updated the staging of the calls, the hearing and Home, and made temporary lights and cameras respond to graphics changes. Evidence now includes the collar seam, the arrivals book, the Christmas card and the police receipt. Lane’s pencil cross stays on the map at the bend. The arrivals book makes one page turn, and short notices shrink back after long save warnings.

## Campaign beta 1 | 20 December 2026

The first full campaign beta includes both rescue routes through Home. After Neon and Opus reviewed the campaign, Astra revised the hearing, the witness follow-up, Grace’s lead on Nell, the lesson stall and Chapter 7 scaling. Continue preserves equipped lessons. Old unpaid van saves pay Wick and Gull once because the save does not date optional recruits.

## Chapter 8 and Home second review | 20 December 2026

Astra revised the Records and marsh detours after Neon and Opus replayed both routes. The escort faces the quay in uniform. Wick sleeps away from the door. Continue repeats the walk directions, which clear on arrival or skip. Western sunlight fades over the quay before the evening lamp and reflections return.

## Chapter 8 and Home review fixes | 20 December 2026

After Neon and Opus played both routes, Astra fixed the cottage phone, Kit’s location, Sam’s response and the ledger. The vote, landing, kitchen and final light have new staging with existing art. The walk takes a deliberate hold to skip. Replays keep the completion label. The campaign bots walk to both ends of the bench.

## Chapter 8 and Home | 20 December 2026

Astra integrated [The Last Light and Home](story/chapter-8-preproduction.md#first-godot-build). Neon and Opus drafted and played the rehearsal. Opus revised the Godot script and Neon reviewed the world integration. The pier saves each accepted argument, both landing outcomes reach the kennel desk and the walk can be replayed. The campaign bots now continue from Chapter 7 through Home. [Integration tests](../game/tests/integration/test_last_light.gd) cover interruptions, choices and both routes.

## Chapter 7 review fixes | 19 December 2026

Opus and Neon reviewed both paths twice. The white ticket carries staff number 14, Kit checks the tags she copied, and older saves without a window choice skip the callback. Calling the crew avoids the van journey and gives the little one someone to do the drops. The four encounters keep their existing arenas. Rescue props clear the combat lanes, Rivetusk returns on a retry and the camera returns to the conversation. The ending transition covers the daytime map before returning Rook to the same place in evening light.

## Chapter 7 cast and endings | 19 December 2026

Opus built the net loft and the carrier sequence. Neon built the practice, alarm, chair and eye drops. Astra integrated both sets, adjusted framing, lighting and hand contact, added skip coverage and brought Vic's five approved designs and Joss's new acting into the game. The [shot files](../tools/shots) cover the loft, practice, quay testimony and slip.

## Chapter 7 first playable | 19 December 2026

Vic chose to hear the whole order at the tide board. Astra and Opus drafted the [rehearsal](story/chapter-7-rehearsal.html). Opus and Neon reviewed both drafts. Astra wired the story, evidence, checkpoints, case file, audio and route tests. Opus staged the visits. Neon built the four encounters, partner cover, Coyle's targeting and the balance route. Astra integrated the staging, reused the van at the slip and adjusted the first battle pass. See the [playable route and open work](story/chapter-7-preproduction.md#first-godot-build).

## Clover and the dock worker's history | 19 December 2026

Opus built Clover, the tenth companion. From Kit reading Ada's letter in Chapter 6, a Thistlehop eats from the open row of Ada's vegetable patch, a new raised bed on the lawn between the stairs and the cottage (`AdaVegetables` in the harbour layout, there from Chapter 1 because Harrow hauled seaweed to it). Rook can leave it or hold out a leaf. Clover joins at level 15 with no fight, to keep Chapter 6 battle-free (`garden_clover` in `knew.dlg`, placed by `chapter_two.gd`, staged in `harbour_acting.gd`). Walking away keeps it for a later visit. New moves: Snatch at 11 (Nature, 50, ends Braced before it lands) and Scatterseed at 16 (Nature, 40, hits every enemy). Hold Fast moves to 14, so Clover arrives bringing Snatch. Traits: Skittish (15% less once it has moved this round) from the progression proposal, and First Bite (20% harder in round one) in place of the proposed Seedfall, which could never fire because Clover's only support move is free. Field Guide, case file, a line at Ada's, foley, tests (`test_clover.gd`, `test_clover_moves_and_traits`) and the thorough bot cover it. Clover has no portrait or bust yet. The party page leaves the space empty. `tools/shoot.sh` now takes `SHOOT_ARGS` (for example `--dev-flags=...`), and `--dev-flags` is applied before the map places anyone, so a shot can start mid-story.

Opus also drafted a history for the [dock worker](story/worker.html), the only witness to Sam's order. It proposes the works window as the sightline, Sam's voice known from the Records queue, a pencil diary of hours that never records words, and two places to meet in Chapter 7 for Vic to choose from.

## Chapter 3 West Road skirmish and Cairnram bowl spar | 19 December 2026

Neon built the two approved optional Chapter 3 encounters from [chapter-3-encounters.md](battle/chapter-3-encounters.md). On West Road (`build_paper.gd`, `paper_scenery.gd`, `west_road.tscn`), a dry-stone wall with a gap now sits between the quay and the vet frontage, clear of the practice door and Grace's waiting spot, with a roosting Bellfry and snuffling Cindermoor (`west_road_wall`, Lv 15 each, non-recruitable) available during free walking from `#4 The kennel office` (`missing_office`) onward until won. The skirmish allows opting out (*Leave them be*), withdrawing and retrying with full heals, pays 456 experience once on the first win (`west_road_wall_won`), and pluralizes multi-foe battle introductions in `battle_scene.gd`. Giving Bellfry `charges_the_weaker`, raising guard to 4, and tuning plans/bulk while lowering might to 0.90/0.88 brought the rested casual win rate for Wick Lv 15 and Gull Lv 14 from 100% to 92% (masher 18%, planner 100%, 4 to 6 turns) while guaranteeing healthy Lv 14 Wick and Lv 13 Gull survive any single round. At Ada's bowl (`harbour.dlg`), `spar_cairnram` now unlocks once `sparred_cairnram` is set as a zero-stakes practice spar (`spar: true`, 100% casual/planner, 78% masher in `tools/balance/sparring.json`) so players who recruit Moss can test it before Chapter 4. Added `game/tests/integration/test_chapter_three_extras.gd` and extended `test_sparring.gd`; all 899 tests and all three playthrough bots pass.

## Chapter 6 sound, pacing and Chapters 1 to 6 consistency | 19 December 2026

Opus and Neon completed the Chapter 6 sound pass: `grace_home` settles without music, `Score.hold` and `score_hush` ease Ada's theme out during Kit's reading and hold silence inside the lower ward and through Grace's walk, `HarbourSound` applies a 900 Hz under-roof low-pass filter and 8 dB attenuation inside the ward with clean bus cleanup, `ward_set.gd` syncs a 0.94 s wire-pulled wall bell and three puddle-drop variants to their visuals, `ward_motion.gd` wires footsteps and paws with Grace slower and 4 dB softer, and three CC0 contact clips (`glasses.wav`, `door_wind.wav`, `paper_soft.wav`) plus `pencil_mark` were added and documented in [foley.md](audio/foley.md). Opus then completed a Chapter 6 pacing and balance pass, extending Kit's first read to 1500 ms, cutting straight from Grace's room to the cannery after telling her, adding a player choice to turn the latch claim over, and confirming Chapter 6 stays battle-free with the three quay matches open. Neon ran a Chapters 1 through 6 consistency pass, fixing missing `Score.theme` mappings for `fire_city`, `fire_room`, `fire_flat` and `vale_home`, ensuring the interview room wall clock ticks without `clock_wound`, and fixing Chapter 6 case-file continuity (removing the pre-tell `grace_home` spoiler, preserving `trust_lad_card` in `cannery`, and refreshing `kennels`, `harrow` and `marsh` notes).

## The lower ward | 19 December 2026

Opus built the lower ward scenery. Neon staged the characters, paper handoff, glasses and map. Astra added the gate and camera direction, animated the bell, made Croft’s reading, pointing and bowed poses and the walking frames for Croft and Kit, and wired both visits into the dialogue. The [interruption test](../game/tests/integration/test_knew.gd) checks that skipping the movements returns the camera without changing the player's position or story flags.

## What Ada Knew, first playable | 19 December 2026

Opus adapted the Chapter 6 rehearsal for Godot. Neon staged the letter, the yard and Grace's room. Astra integrated the route, generated Grace's front room, wired the photograph and case notes, and extended the tests. The [chapter checks](../game/tests/integration/test_knew.gd) exercise both records orders, wrong answers, leaving early, Continue and the other family call. The hasty and thorough players now walk through Chapter 6.

## The quay slate and Rivetusk | 19 December 2026

Opus added three optional matches and the encounter with Coyle's lad. Each match on the slate pays one ticket and experience once. Astra brought Rivetusk A into the yard, gave it a field guide entry and a sniffing pose, and moved the fight east of Lane. The lad's ward card concerns the returning dog. The boar guards the yard.

All four fights have a Withdraw option. The matches use the west quay to keep the fighters clear of Tug. The playthrough bot checks the Chapter 5 ticket and ward card and distinguishes the harbour with the grounded skiff from earlier visits.

## Tug on the east quay | 19 December 2026

After Kit signs, a grounded skiff and a fish barrow flank the approach to the kennel drive. The deckhand wears a yellow oilskin. A coiled towline sits beside Tug, clear of the dialogue box. The three props stay on the quay after recruitment. They are static scenery.

## Chapter 5 witness sprites | 19 December 2026

Lane wears her green work jacket and pencil at both stops. Mrs Vale wears her plum cardigan with her hair pinned up at home. Both use a single profile like the other stationary witnesses. Checked the palette and rendered both beside Rook in Godot.

## Chapter 4 gestures and hearing | 19 December 2026

Vic picked the reviewer in teal. Rook now sits on the near side of the desk so you can see Wick settle on their shoe. Lowered the kennel office floor and rug to keep Rook’s and Kit’s boots visible. Kit reaches for the pencil without turning away. The packing, phone and pencil gestures finish on Confirm. Barney’s paw follows the choice on the rug, and the puppy photo goes back under the pear magnet.

After Opus’s dialogue review, clarified who rang the foster home and where the reviewer should send the decision. The case file now follows Kit’s calls. The notebook shows the player’s question under the one Rook crossed out. Checked both questions in Godot with dialogue open, both routes at Barney’s and the hearing after Continue. The 857 tests, three playthroughs and world art check passed.

### Earlier chapters on screen

Neon inspected rendered scenes from the prologue through Chapter 3, including the shared kennel wall, city lane and fridge. Young Rook reached away from the Sootmouse. Turned Rook toward the table and checked that the mouse stops clear of their knees. The reported extra handset did not reproduce. The pink base has two cradle prongs and the receiver is a separate sprite.

A rendered New Game run on Metal reached the funeral without reproducing the reported uniform binding errors. The summer quay now keeps the glass visible with the lamps off. Tobias carries an unlit lantern in summer and in the chapel. The boots sit by the stairs for the storm and return to the mat before the later interaction. Wick lies clear of the bench. Added a second line of yews behind the churchyard and reduced glare from the altar and the indoor lamps.

Rook steps to the cottage phone and lifts the receiver for the vet call. The cutaway shows the kitchen door while Wick checks the marks. Tests cover the door and the receiver after dialogue. Moved the records clock clear of the shelf, removed the outdoor clock and used frosted panes at the practice and Barney’s home.

Moved signs, reeds and the overturned boat away from the characters. The key lies flat on the bank. Roots and lilies break up the waterline. Lowered the front rails and opened the sightline into the pens. Battle remarks have a dark backing and the health plates leave more space around hats. In the settled Reedveil battle the enemy and turn marker were already in position.

The review sampled dialogue, exploration, puzzles and fights. It did not cover every pause or save screen, encounter state, ending card or alternate Chapter 3 ending.

## Chapter 4 playthrough and visual fixes | 19 December 2026

Opus extended the hasty and thorough routes from New Game through both endings of *The Fire*. The [bot runner](../tools/playthrough.sh) also reports missed choices. Neon checked both routes on screen. Astra closed the kennel office wall, cleared the station lane, moved the doorway conversation inside the station and staged the rug, recorder, call and bedroom scenes. The integration tests cover the interview room entrance, the two hearing checkpoints and the water dish after Continue.

## The Fire through the last question | 19 December 2026

Astra connected the city, interview room and flat, staged the recorder and paper comparisons, and tested both final questions. Opus wrote and tested the [hearing](../game/story/fire_hearing.dlg). Neon wrote and tested the [flat](../game/story/fire_flat.dlg). Rook can stop at Alder's, replay the witness interview and correct the question for the night shift. The last choice carries into Chapter 5. See [production notes](story/chapter-4-preproduction.md#the-city-and-the-flat).

## Chapter 4 to the bus stop | 19 December 2026

The first section of *The Fire* carries Wick's choice into Thursday morning at Ada's cottage. Kit checks foster homes before work. Rook can help with the last call and stop at Barney's on the way to the city bus. The case file follows the route and the save slot reads Chapter 4. The city hearing and evening at the flat remain in the [dialogue rehearsal](story/chapter-4-rehearsal.html).

## Bots through Chapter 3 | 18 December 2026

The hasty and thorough bots now play from New Game to the end of Chapter 3, walking every door with the movement keys instead of jumping between maps like the chapter tests. The thorough player takes Drownbell's rest, the dock worker, the washhouse and kettle, loses to the driver and shows the papers instead, sits on the stair with Wick, starts Chapter 3 from the cottage phone, tries the practice phone before the bill is dated, puts off the visit to Barney, makes a wrong turn at every step of the search, rereads the copy, loses to Moss, then wins and asks Moss along, which sends a friend to rest at Ada's. It quits and continues after most autosaves. The runs found two Continue problems. A save made by the cottage's front door or phone left Rook a few centimetres inside the wall, so Continue dropped them back at the room's default spawn; `Harbour._nearest_footing` now steps up to 0.3 m clear instead. After Continue at the cannery, Wick can stand between Rook and the works gate, so confirm there offers Chapter 3 instead of opening the gate; the player can choose Keep walking. The bots also need to walk to the foot of the harbour stairs first, because the ground map they plan with thinks the flights can be climbed from the side.

## Moss charges the weaker friend | 18 December 2026

Vic asked for a smarter Moss rather than a stronger one. Slate Charge now goes at whoever has the smaller share of their health left, and Moss's other action that round follows it. Both arrows show before the player acts, so covering, bracing, switching or stopping the charge all answer it. Enemies take habits like this from `battles.json` (`charges_the_weaker` in `battle_plans.gd`). A masher with Wick and Gull now wins 44% of first tries, down from 66%. A casual player and a planner still always win. Other fights are unchanged.

## A faster frame | 18 December 2026

Neon cut the cost of every view without changing the look. Daylight in Chapters 2 and 3 uses an orthogonal sun shadow. The street lamps use dual-paraboloid shadows. Flat floors and water no longer cast shadows. Shadow atlases are 2048 and depth of field uses the cheapest bokeh, checked side by side on the harbour and the kennels. Meshes, textures, sway materials and water normal maps are cached and shared. Six world shaders skip work they never use. The battle rules copy fighters field by field instead of by reflection, which speeds up `tools/balance.sh`. The benchmark now covers 35 views at 1080p High, including Barney's home, the practice, the Marsh Road driver and Moss's spar. The slowest takes 2.24 ms on the M5 Max, 7.4 times faster than 60 fps needs (`tools/bench_baseline.json`). The headless benchmark runner now loads `SysBench` and `CasePages` after the autoloads, so the Chapter 2 and 3 controllers compile there.

## Chapter 3, The Missing | 18 December 2026

The [Godot script](../game/story/missing.dlg) runs from Ada's letter to the kitchen door. It starts after Chapter 2 from Wick or the cottage phone and carries forward the promises Rook made, Kit's disclosure and whether Grace was called. Ada's letter sits beside the height marks. At the practice on West Road, the vet checks Barney's collar and bill 906 and rings the county treasurer, in either order. Barney's home is a visit with no town map pin. Barney walks ahead of the rug, waits for the carer to turn it and settles on the frayed corner, and skipping leaves him in the same place. Ada's list of homes is on the fridge. Grace recognises her stitching at the kennels. Sam has a short scene at the County Records window. At the tide gauge the player traces the old search routes on Rook's sketch, which saves each route without moving the map pin. Moss, a Cairnram, offers a friendly spar on the marsh bank. Two stamps warn of Slate Charge, and losing, stopping or walking past all leave the way home open. A win leaves the invitation to join on the bank for later. Moss acts twice a round at reduced power. Vic approved Barney B, Vet A and Carer B on 17 December. Their busts, field sprites and Barney's rug poses are in game. The [controller](../game/world/chapter_three.gd) takes priority over Chapter 2's. [`test_missing_opening`](../game/tests/integration/test_missing_opening.gd) walks the chapter through the ending and a reload, and [`test_moss_spar`](../game/tests/unit/test_moss_spar.gd) checks Moss's hits at Wick levels 14 to 16. The [preproduction plan](story/chapter-3-preproduction.md) and [encounter notes](battle/chapter-3-encounters.md) hold the details and the open choices. Astra built it with Opus and Neon.

## Map rebuilds without churn | 16 December 2026

Godot gives every node a new random `unique_id` each time it saves a scene. Every rebuild therefore rewrote hundreds of lines in the generated maps without changing them, and `tools/dev.sh` rebuilt the prologue rooms on almost every run. A forced rebuild of all 19 maps found nothing else different. `tools/lib/maps.sh` now compares scenes without those IDs and without uniforms written as `null`. `tools/dev.sh` and `tools/prologue_maps.sh` keep the committed file when that is all that changed, and the prologue stamp hashes the scene the same way. `tools/prologue_maps.sh --check`, which `tools/export_mac.sh` runs, no longer fails just because the IDs moved.

## County Records in three visits | 16 December 2026

The counter scene ran about 100 lines in one sitting. Chapter 1's longest runs about 43. Vic asked to split it at the dispatch hold. Sam's window now ends when Kit goes on hold (`dispatch_hold`) and Kit moves to the telephone. A second talk with Sam covers the litter index, Ada's cards, the receipt and the optional comparison. Kit's call then brings dispatch, the dock worker and the driver's copy. The visits run about 19, 29 and 49 lines, each starting at a checkpoint. A finished counter (`kennels_next`) still counts as done, so older saves need no new flags. Astra reviewed the split.

## The driver's whistle | 16 December 2026

A Chapter 2 balance pass found that every simulated player beat the Marsh Road driver first time. The fight was easier than any in Chapter 1. Vic chose to make difficulty come from what enemies do, not from cutting anyone's health. The [driver's Briarhound](../game/data/battles.json) is now level 15 and acts twice a round. Every second round the driver whistles, and its hits land 50% harder. Showing him the dates (Confront) stops the whistling. A casual player who rests wins first time 85% of the time, a masher 64% and a planner always (`tools/balance.sh --route=chapter2 --only=marsh_driver`). From Chapter 2 on, aim for about 80 to 85% for a casual player and under 50% for a masher.

## Greyhallow light and scenery | 16 December 2026

[The prologue and Chapter 1](../game/world/greyhallow_art.gd) use local lighting, leaded window patterns on the floor, timber panelling and foreground plants. The [childhood scenes](../game/prologue/greyhallow.gd) borrow the harbour twice. Summer uses the daylight water and long shadows. The search keeps the street lamps. [The bus](../game/world/shaders/bus_glass.gdshader) shows the same roofs and passing tree through all three window panels on the way out and back. Low graphics disables contact shading, depth of field and the light shafts.

## Ada and the Friday sale | 16 December 2026

Vic revised [Ada’s history](story/ada.html). This supersedes the earlier decision about suspected neglect. The [kennel scene](../game/story/paper_trail.dlg) now gives Kit a specific request Ada dismissed. The [outline](story/storyboard.md) follows Ada’s own enquiries, the homes she arranged and her apology. The later scenes remain in preproduction.

## Exploring The Paper Trail | 16 December 2026

[Six walkable maps](../game/tools/build_paper.gd) connect the counter, kennels, road, pen, feed room and Kit’s kitchen to Greyhallow. The [chapter controller](../game/world/chapter_two.gd) places each scene, advances the case and translates the old office saves. [Scenery](../game/world/paper_scenery.gd) changes with the time of day. Vic chose Reedveil, Roseshore and Maplebur. Three optional jobs, a lunch stall and two friendly bouts open on the west quay. The [chapter tests](../game/tests/integration/test_paper_trail.gd) and [quay tests](../game/tests/integration/test_quay_jobs.gd) cover the new route.

## The Paper Trail in Godot | 16 December 2026

The ledger opens [Chapter 2](../game/story/paper_trail.dlg) on new and existing completed Chapter 1 saves. The [production notes](story/chapter-2-preproduction.md#first-playable-section) cover checkpoints and scene stand-ins. The [staging script](../game/world/paper_stage.gd) lights the cottage, records counter, road, holding pen and works gate. The road doubles as the optional battle arena. The case file records the request, Sam’s admission if obtained, the Friday sale, pickup, transfer, K03 card, will and council message. The [integration tests](../game/tests/integration/test_cannery.gd) cover reload, wrong answers, disclosure timing and a return to the ledger. The Office pack check exercises the preview.

## The rescue fund | 16 December 2026

Vic chose public rescue fraud as the central crime. Pike explains Drownbell’s fear of the van bell. The ledger and both Chapter 2 rehearsals now distinguish suspicion from proof. The [storyboard](story/storyboard.md) follows the claims through to the lower ward, Nell’s death and the inspection. Earlier playtest and review notes describe the drafts tested at the time.

## The Paper Trail rehearsal | 16 December 2026

The [Chapter 2 rehearsal](story/latch-and-breakfast.html) now runs from the latch through the collar call. Vic approved the timing of Rook’s warning to Kit, the old dog’s history and the rescue fund’s genuine placements. Astra integrated those decisions after reviews with Opus and Neon. The [review log](story/chapter-2-review.md) records the final edits and verification.

## Kit and the inheritance | 16 December 2026

Vic approved trust-dependent disclosure for Kit and the [split inheritance](story/chapter-2-options.md#4-who-gets-the-house). Rook always offers help. Kit sets the terms.

## Sam Harrow | 16 December 2026

Vic approved [Sam’s history](story/sam.html) and [Option D](story/chapter-2-options.md#d-the-brothers) after Opus review. His likeness and scene rehearsals remain open.

## Lettie, Bryony, Tobias and Ferris | 16 December 2026

Vic approved the histories of [Lettie](story/lettie.html), [Bryony](story/bryony.html), [Tobias](story/tobias.html) and [Ferris](story/ferris.html) after individual Opus reviews. Rehearsals and proposed player choices remain open.

## Harrow, Coyle and Pike | 16 December 2026

Vic approved the histories of [Harrow](story/harrow.html), [Coyle](story/coyle.html) and [Pike](story/pike.html) after individual Opus reviews. The rehearsals, the order concerning Ada and the identity of the culprit remain open.

## Wick, Pip and Grace | 16 December 2026

Vic approved [Wick](story/wick.html), [Pip](story/pip.html) and [Grace](story/grace.html) after individual Opus reviews. Their private lives and character histories are canon. Rehearsals remain development material. The mystery still needs independent evidence of what Nell wore.

## Rook | 16 December 2026

Vic approved [Rook’s character sheet](story/rook.html) after Opus’s review. The Sunday matinees with Jean and Rook’s habit of putting off difficult conversations are canon. The rehearsals remain development material.

## Kit | 16 December 2026

Vic approved [Kit’s character sheet](story/kit.html) after Opus’s review. The paper races, her habit of committing Mum’s time, the ward job and the circumstances of the pier meeting are canon. The rescue count, the will and how much Kit says the next morning remain open.

## Ada Morrow | 16 December 2026

Vic approved [Ada’s character sheet](story/ada.html) after Astra’s writing pass and Opus’s review. Her life at the Lantern, her habit of taking over and her decision to sell again despite suspected neglect are canon. The chapter outline and decision notes now distinguish her private motives from what the records establish. The rehearsals remain writing material. Playable scenes are unchanged.

## Dialogue review and voice pass | 16 December 2026

Astra and Opus read the whole playable script, prologue and Chapter 1, as first-time players. The fixes keep Rook from knowing more than the evidence shows: two sawn planks match two new boards, nobody knows when the boards were replaced, and the crew's alibi is unverified, not false. Grace's star now sits at the real marsh tide gauge. Rook never names Bryony to Lettie. Callbacks to the kettle, the boots and the dinner whistle point at moments the player has seen. The storm rain loops under the music. A voice pass followed. Pike hides in the passive until he is cornered, Harrow works a room, and Kit stayed as she was. Nobody says Ada "slipped" any more, so Pike's two accounts don't contradict each other. Notes and the habits to keep are in [the dialogue review](story/dialogue-review.md).

## Party and Moves journal | 16 December 2026

Vic chose A, the Open Journal, from two Godot concepts in `tools/preview_party.command`. The other concept put the friend's big portrait over the world beside the pause panel. Party and Moves now open as the same bound book as the Field Guide and Case File, with Party and Moves as its tabs. The pause menu keeps the navy panel, and anything opened from it is the book. Options stays navy.

The left page lists the party with painted portraits, health, experience and weaknesses. A ribbon out of the cover marks the chosen friend. The right page shows that friend's portrait, types, trait, plain sentence and stats, and who is resting at Ada's. While trading places, or when a newcomer joins a full party, the friends at Ada's take the right page. On Moves the left page holds the four and the trait. The right page explains the one under the cursor, then lists what could come in for it. New moves carry a NEW label instead of a gold square. Controls, trading and `Creature.swap_move` are unchanged. `test_party_book` checks that every word stays on its own page with level 100 friends, six at Ada's and fifteen known moves.

## Childhood artwork | 16 December 2026

Vic chose [Rook A and Kit B](../art/reference/prologue/childhood/rook-kit-ab.png). Rook at six has a listening portrait, a walk cycle and poses for playing with the wool, reaching for Ada and falling asleep. Kit at twelve has five expressions, a pose for cueing the puppy and a separate stance at supper. The older portraits return after each memory.

## Four more prologue scenes | 16 December 2026

The storm introduces Ada as Rook's aunt. The afternoon takes place on the playable quay, with optional conversations before supper. Rook and Grace follow the damp search list from the chapel to the tide gauge. The map records the routes but leaves the later mystery open. In the city Wick brings her travelling lead after Rook cancels a visit. Opus reviewed the four scripts. The revision introduces Grace as Nell's mother, puts Harrow in the search and lets Ada hear the reason for the cancellation.

New checkpoints follow the storm, supper, the poster and the cancelled visit. The seven rehearsal entry points stay the same. The test cap is now about 27 minutes. Reading-speed simulations take about 19 minutes. The actors use existing art, including reduced sprites for Rook at six and Kit at twelve.

## Two evenings with Ada | 16 December 2026

Vic established Ada as Rook's maternal aunt, who raised them from age five. The new opening lets the player find a Mother's Day card, tell Ada about the move and make tea on the last night. Opus reviewed voice and motivation. The card moved to the mending basket, Kit gets an introduction and the ticket hunt now follows up on the argument. Ada's last Sunday call echoes the opening request.

The seven parts keep their save boundaries. Quitting before the boots restarts the first evening. Automated runs covered three choices at reading speed, rapid advances and all three skips. The rehearsal cap allows 15 minutes. A clean copy of fd09cb3 reproduced three dummy shader allocations on headless shutdown for the full route and two on replay. The rehearsal reports those counts and rejects other errors.

## Room props, chapel pews and marsh banks | 16 December 2026

The [room props](../art/reference/interiors/clutter.png) and [furniture](../art/reference/interiors/furniture.png) dress five interiors. The inn keeps its keys in view below the jars. Ada's chair and clock keep their interactions. The hanging lantern and wall candle each have a flame tied to their own light.

The [oak carvings](../art/reference/interiors/pews.png) fit the six original pews without narrowing the aisle. The [marsh banks](../art/reference/interiors/banks.png) have a wet soil texture with relief, turf, stones and roots along the waterline. The reeds keep their original positions. All seven maps were checked at gameplay scale.

## Room finishes | 16 December 2026

The inn and its guest room have dark vertical panelling. Ada's cottage and bedroom have worn whitewash. The weigh office has horizontal painted boards over its existing dado rail. Each building tints the quieter floorboards differently. The prologue rooms keep their earlier finishes.

The [four surfaces](../art/reference/interiors/room-surfaces.png) were cropped in PhotoCraft to repeat whole board widths, reduced to 128 px and mapped to the master palette. The height maps use desaturated versions of the same crops with output levels 67 and 189. The normal maps use strength 2. The room finish test checks the floors, back walls and returns in all five maps.

## Tabby, quay gulls and four expressions | 16 December 2026

Vic picked the ginger tabby and white-headed gull from the [left column](../art/reference/quay/animals-ab.png). The [tabby](../art/reference/quay/cat.png) sits, flicks its tail, walks past the inn and curls up. Two [gulls](../art/reference/quay/gull_bird.png) blink, peck and fly over the water to separate landing spots. All three are scenery. Gull's boat encounter is unchanged.

Ferris goes stern at the gate. Mr Dunmore looks confused when Rook tells him Jean's looking for him. Grace looks troubled when she tries to remember Nell's hair clip. Tobias smiles at the hymn and his window box.

## Terrace gardens and the flat window | 15 December 2026

The bench stands by the hill road, the vegetable bed beside the west cottage and the shed on the lower east terrace. All three are solid. The bus stop keeps its original bench for the seated poses. In the flat, a small moon shows above the left roofline at night and fades with the sky as Wick fetches the slippers. All four pieces came from [one sheet](../art/reference/quay/garden-and-moon.png).

## Hanging signs on the city street | 15 December 2026

A loaf, a steaming cup and a folded paper hang from the right corners of Alder's Bread, the café and the newsagent. The painted names stay above the windows. The [sign sheet](../art/reference/prologue/city/shop-signs.png) splits into three 724 px squares in PhotoCraft, each reduced to 96 by 80 before palette mapping.

## Stone cottages above the quay | 15 December 2026

Three cottages back onto the upper terrace wall. The west cottage and the red door cottage have warm windows. The blue door cottage shares the eastern roof and stays dark. The hill road and the view towards the chapel stay open. The doors are scenery.

The [source sheet](../art/reference/quay/harbour_cottages.png) splits at rows 562 and 1120 in PhotoCraft. Each front is 448 by 288 pixels. The glow maps isolate the amber panes before palette reduction. The harbour builder now accepts a base height for facades.

## Puppy Wick looks up at Rook | 15 December 2026

Wick tucks her chin against her collar when Rook reaches under the table. The same shy listening portrait returns when the laundry machines start and when she leans against Rook in the flat.

## Lettie at the inn | 15 December 2026

Lettie gets defensive when Rook arrives and twice when questioned about her alibi. She smiles when she remembers Ada laughing on the way home. The four lines in `inn.dlg` keep their wording.

## Lighting checked with dialogue up | 15 December 2026

Filmed the harbour talk with Tobias and Wick and the whole inn visit with the text up (`dialogue.json`, `inn.json`). The inn and the wide shots read well. The close-up by the east lamp did not: Rook's face and Wick's head burned out white, and the post cut through Wick.

- **No burned-out faces.** People and creatures now use `actor.gdshader` (`sway.gdshaderinc` with `ACTOR_LIGHT`). Its `light()` rolls the total light on a sprite off softly above 1.0 towards 1.6, so a lamp, its pool, Wick's flame and the face fill together cannot push a face to white. Ordinary light is untouched. Props still use `sway.gdshader`.
- **Lamp pools light the ground, not heads.** The pool spot under each street lamp now grows brighter with distance (`spot_attenuation` -1.5, energy 1.8), so the ground looks as before and a head close to the lamp gets far less.
- **Wick's flame keeps its warm glow.** Her flame light used to burn a warm orb into the fur round it from a few centimetres away. The cap stopped that, so the shader now paints the orb round `flame_texel`, which `Follower` and `BattleFighter` move with the flame. The fights' staged moves were filmed before and after (`bold_moves.json`): Black Flame matches; in Squall the flame lights the bird beside Wick a little less than before.
- **Tobias's lantern still glows.** Its glass used to glow only from its own light, which the cap now limits. Its amber glass pixels glow instead (`lantern_glow`, set by `Npc` when it carries a `Lantern`).
- **Posts get out of the way.** In a close-up of Rook and Wick (`HarbourActing._pair`), a lamp post nearer the camera fades to a ghost with its light shaft until the scene ends. When Rook stops, Wick picks a spot beside them that no post hides (`Follower.beside_spot`).

## Octopath lighting, inside and out | 15 December 2026

Vic asked how the rooms compare with Octopath Traveler. The answer was flat light, so every room and every outdoor map got pools of light. Needs-art gaps went to the [new art list](art/new-art-list.md) (items 9 to 13).

- **Pools of light in every room.** `BuildInterior.pools_of_light` gives each room a cool, low ambient (#6E7CA8 at 0.42), stronger warm lamps and fires that fall off faster, a faint fill on characters only (`CharFill`, the character layer) and a deeper vignette. The inn, cottage, cannery, office and chapel all use it. The chapel keeps its rose window and service light and lets only its candles glow.
- **A view of its own for each window.** `window_view.gdshader` swaps the painted view inside a window pane for a crop of the existing sky and roof art, so the kitchen, dormer, north window, inn, inn room and office each look out on something different (sea, horizon, clouds, roofs). No new art. The story's day windows clear the shader before swapping in.
- **Lamp glass goes dark with its light.** `LampGlass` hides a lamp's glowing glass whenever its light is off, so lights out, before dawn and the prologue mornings no longer leave a glowing lamp in a dark room.
- **Lamp pools outdoors.** `_night_pools` in `build_harbour.gd` hangs a downward spot under every street lamp (`HarbourLayout.street_lamp`) on the harbour, marsh, cannery yard, churchyard and city walk, lowers the ambient, caps the moon at 0.5 and adds a little contrast and vignette. Dawn on the city walk fades the pools with the lamps. The cannery post by the bell moved between two windows so its pool no longer blows one out.

## Check this Mac and newer saves | 15 December 2026

- **Check this Mac.** The friend zip now has `Check this Mac.command` beside the app, so anyone can measure their Mac without the tools. It runs the game's own benchmark (`BenchRunner`) on all 26 views at 1080p, once on Vulkan and once on Metal, each in a throwaway home folder, and leaves `Dusk check <date>.txt` on the Desktop. The report starts with the Mac's model, chip, cores, memory, macOS, power source and Low Power Mode (never the serial number), then a summary and both full tables. A full run took 3.6 minutes on the M5 Max. `tools/export_mac.sh` copies it in and checks that it unzips ready to run.
- **Saves from a newer Dusk.** Opening an older build over a newer save used to fall back to the earlier copy and call the save damaged, which would quietly lose the newer progress at the next save. Now `load_state` opens nothing for it, the slot reads "Needs a newer Dusk" and can't be loaded, the title says "Your saved game needs a newer version of Dusk." when there is nothing else to continue, and New Game asks before replacing it, even with a single slot.
- Three test files didn't delete the `.prev` copies their saves left, so they could fail depending on which tests ran together. They do now.

## Save hardening | 15 December 2026

[Design](superpowers/specs/2026-12-15-dusk-save-hardening-design.md). A probe of 138 real saves from a thorough playthrough, each damaged 13 ways, found nothing that breaks the game, so this closes the remaining gaps.

- **One earlier copy.** Each save copies the previous good one to `save.json.prev` before swapping in the new file (`SaveSystem.save`). If the save is there but can't be opened, `load_state` opens the earlier copy and Continue says once: "Your last save was damaged, so this is the one before it." A save the player deleted stays deleted, and a broken file never replaces a good earlier copy. Tests that delete a save must delete its `.prev` too.
- **Failed saves are said out loud.** A failed autosave posts "Couldn't save. Your disk may be full." once, and again only after a save has worked. The pause menu's Save shows the same words. `Game.post_notice` and `take_notice` carry these; the map shows them as a six second toast (`_show_notice` in `harbour.gd`).
- **Damaged parties are tidied on load** (`SaveSystem._tidy`): each friend once, Wick at the front of the party (back from Ada's, or rejoining at the party's level, at least 12), and at most four travelling.

## Rain, dawn and sound | 15 December 2026

Vic chose rain for Laundry Row. [Design](superpowers/specs/2026-12-15-dusk-rain-dawn-sound-design.md), [sound notes](audio/weather.md). Indoor light beams were already there (`LightAir`), so that idea was dropped.

- **Rain on Laundry Row.** It rains all through the first night, between the bricks and the window frame, with splashes at the foot of the opening (`_rain` in `build_laundry.gd`, `test_laundry_row_rain_falls_in_front_of_the_bricks`). The window light is a little colder. The brick wall line stays true.
- **Dawn on the city walk.** Part 5 is half past five (Dunmore is early for the ten to six, the café is shut). `CityDawn.apply` gives it a low gold sun from the south east, a pale sky, fading lamps, no moths and drier glints. The director applies it when part 5 opens, so the rehearsal and the game match (`test_city_dawn`, and a check in `test_long_opening`).
- **Sound.** `HarbourSound.dress_streams()` picks the bed and the weather from the place's flags (`rain`, `windy`, `gulls`, `city_street`). The city walk plays a CC0 early morning street instead of the sea. Laundry Row plays rain on the glass instead of the sea. The quay and the churchyard hill add wind and a distant gull now and then, never over a line. Every mixer player now joins the mixer when it is made, so a mixer that never binds leaks nothing.
- The harbour also has a separate rain mode (`Weather`, `--dev-weather=rain`) that only the benchmark and dev flags use. It could carry a rainy quay scene later.

## Outdoor air and lived-in dressing | 15 December 2026

Vic found the outdoor maps plain, then parts of the game still empty. Both passes use existing art only. [Air design](superpowers/specs/2026-12-15-dusk-outdoor-atmosphere-design.md), [dressing design](superpowers/specs/2026-12-15-dusk-lived-in-dressing-design.md).

- **Moving air.** Every outdoor map has an `Air` node of pixel particles: moths and dust at the lamps, low mist, steam and leaves (`_air` in `build_city.gd`, `build_chapel.gd`, `build_marsh.gd` and `build_cannery.gd`; `QuayMist` in `HarbourLayout.FX`). Vic asked for it "louder but crisp", so `mist_wisp` runs at energy above 1 and nothing hazes the frame. `test_outdoor_air` checks each map has at least four emitters and stays within the harbour's particle budget.
- **Flicker, wind and wet stone.** Street lamps, Alder's oven and the churchyard candles are `FlickerLight`s. The street's plants and washing sway (`SWAY` in `build_city.gd`). Wet stone catches the lit windows and lamps on the street, the churchyard paths and the cannery apron (`STREET_GLINTS`, `YARD_GLINTS`, `WINDOW_GLINTS`; at most eight sources each). The daylight memory turns the street's reflections off (`_bus_stop` in `prologue.gd`).
- **Harbour terraces.** They read as back gardens: trees, gorse, bushes, flowers, a washing line each tied between a tree and crates, fences, crates, barrels and rocks. `PROPS` entries may carry `solid` (a collider's width and depth) and `flip`. `test_terraces_are_dressed` checks the count and that hard props are solid, and `test_harbour_reachability` caught a pocket by the stairs. Vic wants houses here in the end; they wait for Neon's cottage fronts (art list item 3), and the props stay until then.
- **Street gardens and signs.** The gardens are planted from a fixed seed (`_plant_gardens`): clumps, flower beds, stones, bushes, and gorse kept back from the street so nothing hides Rook (`test_street_gardens_are_dressed`). Shop signs are painted boards in a gilt moulding with Jersey10 lettering on a two-texel grid (`_sign`, `_plaque`, `_label`). The near shop is a NEWSAGENT: in part 5 Wick wants "the good bakery" and Rook says it's twenty minutes away, so a second bakery next to Alder's broke the joke.
- **Windows.** Rook's flat looks out on the roofs opposite, cropped to the opening at true pixel size and shaded from the pane's hour colour every frame (`WindowView`, `_view_through` in `build_interior.gd`). Laundry Row keeps the brick wall the script describes ("A brick wall, close enough to touch."), with a strip of night above it and washing across the gap. The two views differ on purpose: six years and a move apart. `test_window_view` covers both.
- **Frame cost.** `tools/bench.sh --suite=world` passes with the slowest view at 2.01 ms on the M5 Max (32-core GPU). Public 3DMark Steel Nomad Light scores put this GPU about 4 to 4.5 times an M1 Pro's, so the heaviest view should take about 8 to 9 ms there, inside the 16.7 ms budget. This is an estimate, not a measurement.

## Wick in fights | 15 December 2026

Vic wants Wick to feel like Rook's partner in fights and in how she grows ([design](superpowers/specs/2026-12-15-dusk-wick-in-fights-design.md), [plan](superpowers/plans/2026-12-15-dusk-wick-in-fights.md)). Merged and pushed on 15 December. Vic approved the lines and the clips.

- **Two Taps.** A Rook command from round two, once a fight, no effort, only while Wick stands on the field. Rook kneels and taps twice, Wick's flame flares and she answers "I'm here." Whatever condition she has ends, and she acts again this round (`BattleRules` "taps", `tapped`, `again`). The balance tool's casual player uses it. `test_two_taps` and `test_two_taps_stage` cover it, and `tools/shots/two_taps_fight.json` films it. Rook's kneel and two taps are the harbour's own animation (`HarbourActing.sound` on the `two_taps` cue, using `pose_lift` and `pose_tap`); the battle waits 1.1 s for it and never poses Rook over it.
- **Her voice.** At most two short lines a fight (`BattleScene.WICK_MOST`) in the remark bubble over her own head, kept above her plate. Moments: round one, an enemy winding up, a broken guard, a weakness Study shows, a friend at a third of their health or less, the win. Lines live in `data/wick_lines.json`, and a fight can give her its own with `"by": "wick"` in its remarks. An opponent's line already showing wins. Nothing is said while she is down or resting. `test_wick_lines` covers it.
- **Story moves.** Wick learns Behind Me when she steps in front of Rook in `pike_press`, not at level 13. The `@learn species move` story command teaches every friend of that kind, travelling or resting, and shows "Wick learns Behind Me.". A species' `"taught"` list of `[flag, move]` lets older saves catch up on load (`GameStateData.catch_up_story_moves`). Loading now keeps moves in the order they were learned. `test_story_moves` covers it. The balance routes have a `learn` step.
- **Balance.** The casual player who rests, Wick and Gull fighting Ferris, first try before and after Two Taps: lad 100 to 100, Ferris 92 to 96, Pike 100 to 99, ring 94 to 95. Fewer go down at Ferris (34% to 24%) and the ring (22% to 17%).
- **Later.** Two Taps' later steps and Wick's later story moves come with each chapter. Astra should review the growth part.

## Stats on the Party page | 15 December 2026

Vic chose numbers with a plain sentence on top, after A and B mockups.

- Pause > Party shows a card beside the list for whoever the cursor is on: a sentence from the species (`StatsCard.sentence`), then Attack, Defence, Elemental attack, Elemental defence and Speed at the current level. Who is resting at Ada's is named at the foot. The full list at Ada's takes the card's place only while trading places.
- Focus and Resolve are now Elemental attack and Elemental defence for players. The keys in the data (`foc`, `res`, category `focus`) are unchanged. Move notes start with Physical or Elemental. The names live in `Creature.STAT_NAMES`.
- A level now adds a line after "Wick reaches level 13." such as "HP +2, Attack +1, Elemental attack +2, Speed +2." (`Creature.gains_since`). Growth stays fixed by species and level.
- `tools/test.sh --only=stats_card` covers it.

## Small fixes | 14 December 2026

- **Furniture.** A walker that presses a direction and doesn't move now steps off the nearest box, so a table corner can't hold Rook (`walker.gd`, `test_furniture_corners`).
- **Reaching tables.** Young Rook stands to read the lease and lift the teapot, with a table-height reach Neon painted. Adult Rook leans over Ada's desk while Wick sniffs beside them. Both step to the table edge first (`Walker.beside_table` and `step_to`). The squat and the kneel stay for things on the floor.
- **Room corners.** Each indoor front corner is one solid post that covers the wall, beam and floor ends, so wide cutscene shots no longer show gaps (`test_interior_corners`).
- **Quay fight.** The lad stands as far behind Tinclaw as Rook stands behind Wick.
- **Long recordings.** `tools/shoot.sh` gives each shot 240 real seconds, and a shot list can ask for more with `max_seconds`. The marsh and cannery lists ask for 480.

## Sound mix | 14 December 2026

Measured before changing anything: scenes sit between -25 and -27 LUFS with peaks no higher than -5 dBFS, so the balance between places was left alone.

- **Menu sounds.** Cursor, choose, back and refuse clicks in every menu, through `Controls.click(kind)`. [Sources and levels](audio/menus.md).
- **Voices level.** Options > Audio has a Voices slider for the dialogue blips, on its own `Voices` bus. Older options files start it at 100%.
- **Faster fights.** Above normal speed, a new move fades the last move's tail in a tenth of a real second. Hits and faints always play to the end, and when all six voices are busy the oldest sound gives way instead of the new one being dropped (`battle_foley.gd`).
- **Harbour.** The water dips 4 dB while Rook talks or fights, as the marsh, cannery and inn already did.
- `tools/test.sh --only=menu_sounds` covers the first three. `test_harbour_audio` checks the dip.

## Traits | 14 December 2026

Every friend has two traits to choose between, on the moves page under the four moves. [The design](superpowers/specs/2026-12-14-dusk-traits-design.md) has the eight, Astra's review and win rates.

- `traits.json` says what each does. A species lists its two under `traits`, and the first is the default. `Creature.trait_id` is saved as `trait`; older saves get the first.
- The effects live in `battle_rules.gd`: damage ones inside `hit()`, so previews match, and once-a-fight ones through `_spend()`, which tells the screen to pop the name in gold. Friends at Ada's don't bring theirs.
- `tools/balance.sh --traits=wick:faithful` tries a trait, or `none`. `tools/shoot.sh tools/shots/traits.json build/traits` films the page and Salvager going off.

## Crumb and Brim's moves | 14 December 2026

Crumb learns Shelter at 11 and Pry at 13. Brim learns Downdraft at 11 and Drowse at 13. All four borrow staging and sounds that were already in the game. [The design](superpowers/specs/2026-12-14-dusk-crumb-and-brim-moves-design.md). `tools/shoot.sh tools/shots/crumb_and_brim.json build/crumb-brim` plays them.

## Sparring and rumble | 14 December 2026

Filling the bowl by Ada's door gets Rook a practice fight once the lad has gone. [The design](superpowers/specs/2026-12-14-dusk-sparring-and-rumble-design.md) says who comes and why four species are kept back.

- A fight with `"spar": true` in `battles.json` gives its enemies Wick's level, pays nothing, rests everyone before and after and can be stopped. It drops Confront and Befriend. A single visitor gets more health and hits harder against two friends (`SPAR_HEALTH`, `SPAR_MIGHT`). `arena` names the ground when several fights share it.
- To add a visitor: the fight, an option under `bowl_fill` in `harbour.dlg`, Field Guide text, a bust and a step in `tools/balance/sparring.json`. Run `tools/balance.sh --route=sparring`.
- In `.dlg` files, `* [flag] text -> label` only offers a choice while the flag holds. Conditions also take `seen_<species>`, read from the Field Guide.
- `Controls.rumble("tap" | "strong" | "heavy" | "bell")` shakes the controller if one is being played with and Options allows it. The strengths are in `RUMBLES`. **Still to check on a real DualSense.**
- The map builder can't load anything that uses an autoload. The Field Guide had broken it through `SaveSlots`, so map names now live in `place_names.gd`.
- Anything between the camera and a fighter, Rook or an opponent goes faint for the length of a fight ([SeeThrough](../game/battle/see_through.gd), Vic's idea). It works on any `Sprite3D` in any arena. Meshes such as walls and rails stay solid, so keep those out of the way.
- `tools/shoot.sh tools/shots/sparring.json build/sparring` films it.

## Choosing moves | 14 December 2026

Friends never forget a move and bring four to a fight. [The design](superpowers/specs/2026-12-14-dusk-choose-your-moves-design.md) has the rules and win rates.

- [Creature](../game/battle/creature.gd) keeps `moves` (the four), `known` and `unseen` (marked gold until looked at). Change the four only through `swap_move`, which refuses to leave somebody without an attack that builds effort. Saves stay at version 2.
- Pause > Party > a friend opens [their moves](../game/ui/moves_view.gd). Triangle or I now trades places, where that's possible.
- To add a move: `moves.json` with a `note`, the level in `species.json`, a cue in `battle_foley.gd` and staging in `battle_stage.gd` and `battle_effects.gd`. Four keys are new: `covers`, `unbraces`, `spends` (far stronger on that condition, then ends it) and `gain` on a move that isn't an attack.
- Crumb and Brim learn two more each at 11 and 13 (see below).
- `tools/shoot.sh tools/shots/choose_moves.json build/choose-moves` films the page and a fight with all four. `new_moves.json` rehearses the moves alone. `tools/balance.sh --moves=` tries a set.

## Field Guide | 14 December 2026

- Open Pause > Field Guide after the prologue. Up and down select a species. Left and right switch between Habitat, Notes, Study and Moves. Confirm cycles through multiple notes or moves. Gold squares mark updated entries until viewed.
- Each slot stores observations and read markers in an optional `guide` field. [Field Guide](../game/core/field_guide.gd) combines these with current friends, story flags and evidence. Old saves can recover sightings from those sources. Only a played battle event records a move or Study. A friend's matchups are already available in Party.
- For a new species, add habitat, battle habits and applicable personal notes. For a peaceful encounter, map a flag set when Rook actually sees the creature. Keep proposed locations and future types out of the guide. The [view](../game/ui/field_guide_view.gd) uses battle idle and breathing frames, and dialogue busts for Notes.
- Run `tools/test.sh --only=field_guide` for save compatibility, battle events, navigation and page bounds.

## Save slots, a fifth friend and quicker tests | 13 December 2026

- **Three saves.** `user://save.json` is slot 1, with `save_2.json` and `save_3.json` beside it. Continue opens the one played last, Load picks one and New Game asks which slot to use. [SaveSlots](../game/core/save_slots.gd) only reads. `Game.save_path` is the game being played. The preview slot, rehearsals and tests set a path of their own and keep the old single-save title.
- Finishing the prologue in any slot offers the skip to the funeral in the others.
- **A fifth friend.** Four travel and the rest go in `GameStateData.resting`. Use `state.welcome()` to add anyone. If the party was full, set `Game.choose_who_rests` and the map asks after the scene. The Party page trades friends once somebody is resting. Wick can't be swapped out. Healing reaches everyone. Where they rest is a story decision still to make, so the screen only says "Resting". `tools/shoot.sh tools/shots/party_room.json build/party` films it.
- The `party_full` check in Gull's quay scene is unchanged. New recruits don't need one.
- **Tests** run in eight copies of Godot at once, each with a throwaway home folder, in about 15 seconds. `tools/test.sh --times` lists the slowest and `--jobs=1` runs them in a single copy. Tests never touch the player's saves.
- **Playthrough:** `tools/playthrough.sh` has two bot players take Chapter 1 from New Game to `chapter1_complete` (about 12 s), and a third, Masher, takes the long opening to the funeral by pressing Confirm every third frame. Masher takes the first option of every choice and the short farewell, and walks only where the bus memory needs feet. Every director auto check (the key, the case, the shoes, the night landing, Wick's pose) runs under it, so a beat a fast player can break fails the run. It found that choices timed their anti mash delay on the wall clock, which a fast headless run never reaches; the delay now counts game time. Hasty takes the shortest path. Thorough takes every detour and peaceful route, loses the first lad fight, and continues after every autosave. Both walk with the movement keys and never teleport or set flags. It prints each section's time and stops at the first place a player gets stuck. `--only=mash` (or hasty, thorough) runs one bot. Run it before every app rebuild and after story changes. `--film` records the hasty run into `build/playthrough` at 4x speed (about 20 minutes, with about 10 GB of temporary space that is deleted afterwards). The routes are in `game/tests/playthrough/test_playthrough.gd` and the bot is `game/tests/play_bot.gd`. When Chapter 2 adds content, extend both routes.

## Controller and conversation log | 13 December 2026

Dusk plays on a controller. Prompts name the buttons of whatever was touched last, with PlayStation shapes for a DualSense.

| Action | Keys | DualSense |
| --- | --- | --- |
| Move | WASD or arrows | Left stick or D-pad |
| Run | Shift | R2 or Square |
| Interact, next line, select | J | Cross |
| Back | K | Circle |
| Case file | I | Triangle |
| Conversation log | L | L1 |
| Pause menu | Esc | Options |

- Put every new prompt through `Controls.prompt(label, "{confirm}   Continue")` ([controls.gd](../game/autoload/controls.gd)). Never write a key's name in a label. A test looks for them.
- The left stick walks at any angle. In menus one flick is one step.
- The [log](../game/dialogue/conversation_log.gd) holds the last 200 lines, with the answers Rook gave. It opens during a line or a choice, while walking and from the pause menu. It stays shut during gestures, fights and ending cards. Saves keep it. Old saves start with an empty one.
- `tools/shoot.sh tools/shots/controls_and_log.json build/controls` films both. Recordings show keys unless a list has `{"controls": "playstation"}`.
- Still to check: a real DualSense. The tests use simulated input.

## Seven-part prologue | 13 December 2026

Vic approved the switch. Choose New Game in Dusk to play all seven parts. Continue preserves the route in the save, including the original short opening. The ordinary slot is `user://save.json`. Finishing the prologue unlocks X during the next feed to choose a goodbye and skip to the funeral.

For anyone who already started in the separate preview slot, `open -n "$HOME/Desktop/Dusk.app" --args -- --long-opening` still opens `user://long_opening.json`. Both slots have their own replay history. No save is copied between them.

Run `tools/play_prologue_draft.sh` for rehearsal controls or `tools/test_prologue_draft.sh` to verify all three goodbyes at reading speed, on rapid Confirm and on replay. Run `tools/dev.sh` before `tools/export_mac.sh`. The export check starts a normal New Game and plays into Chapter 1. Separate runs check the preview slot, interrupted city scenes, replay and an old ticket hunt.

Continue restarts the feed until the boots go on. The ticket hunt keeps its own progress. The first bus asks again if interrupted. Laundry Row, the city walk, the flat and the last bus restart at their opening marks with the same goodbye. Only a save with the calls behind it gets the revised grave and quay conversations. A build without the city rooms sends an interrupted city save to the funeral.

Use `tools/play_prologue_draft.sh --continue` to restart the current part or resume Chapter 1. The first bus asks for a goodbye again if interrupted. Later parts remember the answer. Older unfinished rehearsals without a part number restart at Part 1. A normal launch starts over and can overwrite the rehearsal slot.

Walk up to the bottles, the bed, the phone and the suitcase. Each star gives way to a prompt naming the action. In Laundry Row, press Confirm once to sit by the bed. Move away before Wick comes out and check that the prompt changes to “Sit back down”.

Returning players can press K in Part 1 to skip to the funeral. The menu offers the original three goodbyes, marks the last one if known and lets you go back with K, Esc or Keep playing. The hint fades after the opening exchange. Use `tools/play_prologue_draft.sh --replay` to preview the menu without a completed save. The rehearsal remembers a finish in `user://prologue_draft_finished.json`. It reads the player save to recognise a returning player, never writes to it and keeps the manual rehearsal in its own slot. The route script also checks all three skips.

The five littermates now gather around Rook and head upstairs. Vic approved [lineup B](../art/reference/prologue/littermates/lineup-b-study.png) for all five siblings. All 30 sibling frames are in the rehearsal. Rook switches to one sock as Ada lifts the boot and sleeping puppy together. Ada now has walking and carrying frames. Check the count, lift and stairs in motion. The laundry basket and whistle gestures now finish on Confirm. The [production handoff](story/prologue-expanded.md#review-and-production-handoff--13-december) records the original gaps. Headless Godot reports a dummy shader allocation on exit even with the churchyard loaded separately.

The suitcase stays by the door and the boots are gone from the floor. The first line about the city waits for the room to appear. Part 2 covers going straight to the teapot, trying the front door early and checking the dresser. Part 3 now opens on the bus already at the kerb. Ada puts the basket down after the curtain lifts. Rook checks the tickets and reaches for the puppy. Check Ada's wave as the bus leaves, the two invitations and all three goodbyes.

To check a scene’s sound, run `tools/capture.sh /tmp/telephone.wav --part=6`. Add `--fast` for rapid Confirm. This records the master bus before the volume control, using the dummy audio driver and a temporary home. Use this to check levels and cue order. The dummy audio driver can drift from the scene clock, so use rendered footage for timing against a frame. Delete review WAV files when done.

Run `tools/play_prologue_draft.sh --part=4` for Laundry Row. Look through the window, check the shelf or wait 14 seconds. The machines start on all three paths. The mug rattles to the right before the puppy runs. The wall phone is on the landing jamb so Rook can see the bed. Rook takes the receiver back to the bed. Watch the tail pause, the ears emerge and Wick land in the blanket. The route checks cover each opening at both speeds and check all twelve gestures in order. Watch the folded blanket turn into a heap, a cape, a landing pile and the cover at lights out. Auto checks which parts of Wick peek out after each change. Young Rook has dedicated standing and kneeling phone poses and a sleeping frame. The far hand covers the grip. On the walk the receiver rests between ear and shoulder.

Vic chose the [right pair, B](../art/reference/prologue/city/family-ab.png). Jean wears a cranberry dressing gown and Mr Dunmore a teal cardigan. Both have speaking and listening portraits from the approved designs. In part 5, take the café detour, then walk away from Wick at the bench. Rook admits trying to leave. That route now rejoins the shoe change and first bus. On a second run, interact with Wick to spot the tartan slipper. Walking behind the sign directly also works. Jean kneels to fit the shoes and helps her dad up. He waves at the first bus and walks home with her in Rook’s coat. Rook stays in shirtsleeves on the bench. The driver raises a hand in the cab. Keep the narration for players who miss the gesture. Check the lighthouse poster from ground level, the borrowed coat in both portraits and the shirt on the bench. Wick at three has four city portraits and 23 world frames. Her coat is darker across the crown and back. The older set returns in the flat.

Vic chose [baker A](../art/reference/prologue/city/baker-ab.png), with the white cap and copper moustache. Try the shop next door before Alder’s Bread. The baker has the heel already cut, hands Rook the loaf, then kneels for Wick. Both gestures finish on Confirm. Automated choice 1 tries the near bakery first. All routes check the handoff.

Run `tools/play_prologue_draft.sh --part=6` for the telephone. Rook now has standing and seated phone poses. The receiver and cord follow the poses. Wick carries one slipper at a time before dawn. Auto checks both drops, the receiver back on its hook and Wick resting her chin before the second call. The cradle shakes twice per ring. The whistle reuses the three notes from the feed. The pen finishes before Rook speaks at reading speed. On Saturday, watch Rook pocket the key and shut the suitcase on the bed. Both phones have separate painted receivers. The cords run from the mouthpieces to the wall and worktop phones.

Run `tools/play_prologue_draft.sh --part=7` for the last bus. The first ride’s closing shot returns with grown Wick. Rain runs down the panes. Wick puts her chin on the knee Rook tapped on the first ride. Check the chapel fade and the funeral save on all three goodbyes. Auto checks the saved flags, waits for the bus to leave and checks that the camera and controls return after Wick asks to go home.

### Still open

* Play all seven parts without jumping. Note when you first want to get back to Greyhallow. Check the sound balance on speakers and the pause before Wick brings each slipper.
* Check whether the change in Wick’s coat reads on the first transition from the bench to the flat without a side by side comparison.

## Review checkpoint | 13 December 2026

Vic paused after review to start a fresh thread. The [expanded prologue](story/prologue-expanded.md#review-and-production-handoff--13-december) has a scene-by-scene production handoff. Run `tools/play_prologue_draft.sh` for the separate rehearsal save. At that checkpoint, New Game used the short opening. Three automated routes reached the funeral in about nine simulated minutes. Check the new art rule in [AGENTS.md](../AGENTS.md) before production. No new art was made in this review.

The [Chapter 2 options](story/chapter-2-options.md) include Astra's review and a proposed alternate route. Full spoilers. Keep the decisions open and out of the playtest. The storyboard is unchanged.

## Vic's Chapter 1 playtest

Give Vic a chance to play through Chapter 1 before starting Chapter 2.
Vic is happy with the writing overall and dropped the strict 9/10 target.
No more scoring rounds.

The playable morning bus sequence is on `main`. Choose **New Game** to
start in the cottage. Confirming a new game replaces the existing save.
To see the opening without touching that save, use the clip in
`build/prologue` or run
`tools/shoot.sh --prologue tools/shots/prologue.json build/prologue`.

Vic chose [Ada B, Rook A at 18 and Wick B at eight weeks](../art/reference/prologue/approved.png).
The [production sheets](../art/reference/prologue/production/README.md)
cover the walk, gestures, basket, day window and bedroom photograph.
Keep the puppy separate from Rook for the flame shader. Her collar has one
small loop and one long tail of burgundy ribbon. She has no name tag yet.

[Story cues](../game/story/prologue.dlg) drive the [memory](../game/world/prologue.gd).
Ada stands halfway up the stairs while Rook finds the tickets, then goes
back up for the puppy. The stop, the ride
and the nine-year cut all play before the funeral. Only the memory uses
the daylight windows and the wicker basket. Check all three goodbyes,
their callbacks and Continue with [the prologue tests](../game/tests/integration/test_prologue.gd).

### Things to examine

Objects with something new to say [twinkle](../game/world/examine_cues.gd)
when Rook is a few steps away, and the J prompt floats over whatever it would
use. A twinkle stops after a look and returns if the story changes the words.
A new object needs a point in `POINTS` (or a place in `NO_TWINKLE`); a test
fails without one. Things without a `morning_` scene are plain scenery in the
prologue. Ada's clock ticks once Rook winds it. [Design](superpowers/specs/2026-12-12-dusk-things-to-examine-design.md).

### After the playtest

- Use Vic's experience to decide where Chapter 1 still needs work. Watch
  for confusing leads and whether Ada, Bryony, Kit and Ferris sound distinct.
  Every fight uses the new battle rules as of 13 December. Ask Vic how
  Pike, Ferris and Drownbell feel.
- Read the [eight-chapter storyboard](story/storyboard.md) before planning
  Chapter 2, *The Paper Trail*. **Vic is open to changing who the villain is.**
  Harrow's role, Ada's responsibility, the motives and the ending are all
  open to revision if it makes the story stronger. A useful question for
  the playtest is what Vic thinks happened and which clues led there.
  If the solution changes, revisit earlier clues so players can work it out
  and the characters' choices still make sense in hindsight.
- Check which old clips Vic wants to keep before removing anything from
  earlier sessions.

## Chapter 1 build notes | 11 to 13 December 2026

How Chapter 1 came together, milestone by milestone, with the routes and shot lists that cover each part.

The current Chapter 1 preview ends in the cannery office.

- New Game starts with the lamp on the pier, then a playable memory of leaving home
  nine years ago. Find the tickets in the cottage and say goodbye at the bus.
  The return trip begins the present-day chapel and
  churchyard. The first descent skips ahead to the wreath on the quay.
  A later walk up the harbour steps reaches the quiet chapel. Old saves
  can visit without replaying the funeral. New Game sets `prologue_pending`
  and `funeral_pending`. The bus transition clears `prologue_pending` and
  sets `prologue_done`. A reload before a scene finishes repeats that scene.
- Harrow A wears a carnation and Grace A wears a teal scarf. The eulogy
  and Wick's response are required. Conversations with Harrow, Tobias and
  Grace are optional. Keep both paths at the marker and the link between
  the tobacco and the office ledger. It is too early to award a clue.
- `tools/shoot.sh --funeral tools/shots/funeral.json build/funeral` follows
  the bus through to the quay. The shot also runs in test_funeral. Both
  full playthroughs start at the title and take opposite farewell choices.
- Kit, 22, waits east of Ada's door with her Brindlefin, Pip. Ask Kit for the key before
  or after trying the lock. Either path records the changed lock exactly
  once. Saves from the harbour slice can walk straight to Kit. Pip shows
  the button after the handover and hides it when Kit checks her sleeve.
  He stays with Kit. There is no separate prompt or recruitment battle.
  Replay the reunion with `tools/shoot.sh tools/shots/kit_and_pip.json build/kit-and-pip`.
- The first visit starts Wick's search. Quitting during the search loads
  the arrival save and repeats it. After the conversation the flag
  `homecoming` prevents replays. Press J facing the stairs to go up or
  the mat to return. Downstairs the desk holds Ada's note. Pair it with
  Tobias's lamp, then go back to Kit. Upstairs inspect the photo.
- The Drowned Lantern is west of the pier. Bryony B gives Rook the
  key to Room Three. Follow up about the window for Coyle's insurance.
  Talk to Lettie A and Bryony in either order. Connect the statements
  in Evidence and return to Lettie. Her debt is a lead about Harrow.
  The alibi alone does not put her on the pier.
- The case file builds People and Places from known facts when a tab
  opens. Reviewing an earned deduction does not replay its dialogue.
  No change to the save format. Old saves can walk into the inn.
- Upstairs, the arrival save precedes Wick's bedtime scene. Only the
  rest prompt repeats. Accepting heals the whole party and clears status.
  `tools/shoot.sh tools/shots/inn.json build/inn` follows the investigation
  and the first rest. The tests also cover staying up and coming back.
- The salt marsh opens east of the quay after the homecoming, Ada's desk
  note and Gull's search of the steps. Saves that already reached the marsh
  keep access. Ferris's follow-up
  restores the lad's statement for old saves missing that clue. Haarmoth A has
  seafoam wings and trailing ribbons. Ferris A wears a yellow watch cap.
  See [marsh ambience and footsteps](audio/marsh.md).
- Both wild fights are optional. Befriend is one of Rook's actions and
  Leave sits beside End turn. At half health or less, or with its guard
  broken, offer food to Tinclaw or sit still for Haarmoth. Reading one
  gives a hint. A wrong approach costs Rook's action.
  Leaving keeps existing damage. A defeated wild creature returns on
  reload or reentry. A friend joins once, at full health.
- Wick keeps her party slot. Switching costs a turn, with free replacement
  after a faint. Everyone in the party gains the same XP. A loss restores
  the whole party.
  Deduce the midnight meeting to question Ferris instead of battling.
  Compare the time cards with the lad's statement, then
  inspect the tide gauge. The path east leads to the cannery.
- `tools/shoot.sh tools/shots/marsh.json build/marsh` starts just after
  the quay battle. The same walk runs in test_marsh. The export check
  recruits Tinclaw and resumes in the marsh in a fresh process.
- Pike needs `ded_sabotage` from the two pier clues. Beating him earns
  `early_report`. The teapot heals the party, and `@heal` does the same at
  the end of Pike's scene. Drownbell guards the office.
  Examine the muffled marsh bell and the pulley to calm Drownbell without
  a fight. Peaceful resolutions pay everyone the same XP once.
  See [cannery audio](audio/cannery.md).
- Pair the report and ledger to earn `ded_payoff`. Away from the desk,
  return to the ledger for the reveal. Dismissing the painting saves
  `chapter1_complete`. Continue leaves Rook free to move. The ledger
  offers a replay. Version 2 saves without the funeral have their own line.
- `tools/shoot.sh tools/shots/cannery.json build/cannery` covers both
  fights through the reveal. The same route runs from the tide gauge
  in test_cannery with only Wick and Gull. The export check fights
  both guards with a boosted Wick and resumes in the office.
- `game/world/harbour.gd` runs every map. What makes a location different
  (who is there, its arrival scene, its sound, what follows a talk or a
  fight) lives in `game/world/places`. To add a map, write a script there
  and list it in `Harbour.PLACES` and `Game.MAPS`. `place.gd` explains each
  moment it can act on. Fights and walk-offs are in `encounters.gd`, and
  the `--dev-*` launch flags are in `game/dev/dev_start.gd`.
- `tools/dev.sh` builds all ten maps. The yard and ledger room use
  `game/tools/build_cannery.gd`. The marsh uses
  `game/world/marsh_layout.gd` and `game/tools/build_marsh.gd`.
  For the other areas edit the harbour layout,
  `game/tools/build_cottage.gd`, `game/tools/build_chapel.gd` or
  `game/tools/build_inn.gd`. The cottage and inn share the room shell
  and furniture helpers in `game/tools/build_interior.gd`.
  Keep the generated scenes untouched. All rooms
  share Harbour, with the saved id on the interior root. MapPassage
  carries the fade and input lock across loads. Game.travel changes maps
  and the arrival autosave writes the existing version 2 format.
- `tools/shoot.sh tools/shots/homecoming.json tools/shots/adas_note.json build/homecoming`
  follows both conversations. The same routes run in test_cottage.
  The old outline placed Gull in the marsh. Keep the quay encounter.

- Wick's optional quay conversations include the bus memory and the two
  taps Rook first used when Wick was a pup. Face her, choose "Tap your
  knee twice", then talk to her twice more. Capture the sequence with
  `tools/shoot.sh tools/shots/two_taps.json build/two-taps`.
- The [harbour audio pass](audio/harbour.md) adds recorded water, footsteps,
  dialogue and case file sounds, and piano for the bus memory and office reveal.
  The pause menu has master, music, ambience and effects levels.
- [Overworld acting](art/hd2d-style-guide.md#character-animation-throughout-the-game)
  uses story cues in `game/story/*.dlg` to drive `HarbourActing` and `GullScene`.
  Check Kit's key before the choice, Harrow's notes after the laugh and
  Pike pulling the report back as Rook reaches for it. At the grave,
  on the quay and after Pike leaves, watch who moves first and how the
  other responds. Run `tools/test.sh --only=acting` to check timing,
  interrupted gestures and control returning to the player.
  Rook can start walking during a rise. Keep the visual profile separate
  from the direction used for interactions and saves. Wick's flame
  anchors are in `Follower.POSE_FLAMES`. The reference sheets and prompts
  live under `art/reference/acting/`.
  Capture the three scenes with
  `tools/shoot.sh tools/shots/acting.json tools/shots/gull_retry.json tools/shots/two_taps.json build/acting`.

- **Milestone 2, chunk 1 (talk and examine): done and reviewed.** NPCs
  (Tobias, the lad, Gull), examine and step triggers, dialogue, case file,
  the lad's crate barricade gating the east quay.
- **Look pass 3: done.** Moon glade on the water, glow and grade, wind sway,
  normal maps from Sol's height maps, the night sky over the hill, set
  dressing, pixel particles, contact shadows, rain (`--dev-weather=rain`).
- **Waterfront art pass:** revised stonework, decking and the pier clue,
  architectural trim, chimney smoke, foliage, water and wet stone.
  Reproduce with `tools/shoot.sh tools/shots/waterfront.json build/waterfront`.
- **Human sprites.** Original Rook is the [style benchmark](art/hd2d-style-guide.md).
  Tobias uses the expressive C design with more adult proportions. The shared
  actor shader preserves painted contours without the blue highlight.
- **Lighting and motion pass.** Characters align to screen pixels while
  movement and camera follow stay continuous. Wick's embers track the flame
  in each frame. The quay samples stone, normals and sheen together, and
  water reflections fade across wave crests. Check idle, walking, the pier
  and rain with `tools/shoot.sh tools/shots/lighting.json build/lighting`.
- **Milestone 2, chunk 2.** Talk to the lad to fight Tinclaw on the quay.
  A win opens the gate and records the clue after the follow-up. A loss
  restores the party and leaves Rook close enough to retry. Start directly
  with `godot --path game -- --dev-battle=lad_quay` or record the full
  encounter with `tools/shoot.sh tools/shots/lad_win.json build/lad/win`
  and `tools/shoot.sh tools/shots/lad_loss.json build/lad/loss`.
  Wick, Tinclaw, Haarmoth, Drownbell and Gull each use eight 128x128 right-facing poses under
  `game/art/world/battle/<species>/`. Keep eight clear rows below the feet.
  `BattleFighter.FLAME_TEXELS` follows Wick's tail. Her light also responds
  to health, status and exertion. See the [battle sound notes](audio/battle.md).
  `BattleRules` settles a choice before anything plays, so every event
  carries the numbers to show at that moment. See [how fights work](HANDOFF.md#how-fights-work).
  Record the live encounter with
  `tools/shoot.sh tools/shots/battle_quay.json build/battle/quay`.
  The separate `tools/shots/battle_moves.json` rehearses eleven moves,
  including Gull's, without changing campaign progress.
- **Milestone 2, chunk 3.** Gull waits on the upturned boat past the gate.
  Sit down and let Wick approach. Gull joins at level 10 and leads Rook
  to the landing. A full party leaves Gull on the boat. The steps also
  work if Rook was standing on them when Gull joined. The two plank ends
  stay on the quay after the search. Press I to open the case file, mark
  the new boards and the sawn planks with J, then press J to connect them.
  Dismiss the deduction and finish the exchange with Wick. The game
  saves and returns control to Rook. The same route runs
  in the test suite and in the full capture, including all five clues.
  See `tools/shots/harbour_ending.json` and `tools/shots/gull_retry.json`.
- **Milestone 2, chunk 4.** Continue restores 3D position and facing.
  Version 1 saves keep their story progress and resume at spawn. The
  first save over a version 1 file keeps a backup. The playthrough bot
  and reachability tests run with the suite using isolated save files.
- **Chunk 5.** The live title opens at high tide on the real pier. The
  camera, fog, water and actors belong to an instance with dialogue and
  saving disabled. The title water shader shares wave math with gameplay.
  Its beacon and flame reflections compile only into the title.
  Wick's three seated poses share the same flame anchor at (14, 71).
  See [the reference and prompt](../art/reference/title/wick/prompt.md).
- **World art.** Vic selected the 64 texels per metre version. See the
  [style guide](art/hd2d-style-guide.md) for the current canvas sizes.
  Earlier reference notes describe the source reductions at half size.
  The map builders and shaders use the new grid. Run `tools/dev.sh --force-harbour`
  after changing texture dimensions. Keep the map geometry and camera distances in metres.
  The original paintings supplied 232 of the 381 world images. The
  [native art pass](../art/reference/native64/README.md) replaced all
  138 temporary enlargements, including the height and glow maps.
  Regenerate the other 11 normal maps from their heights
  with `tools/.venv/bin/python tools/art/height_to_normal.py --strength 2`.
- **Mac demo.** Run `tools/dev.sh` and then `tools/export_mac.sh` with the
  Godot 4.7.2 release template installed. The script checks the pack,
  including dialogue and JSON, plays the opening, saves and continues
  in an isolated home, and verifies the ad-hoc signature again after
  unzipping. Only a successful run replaces `build/Dusk/Dusk.app`,
  `build/Dusk/START HERE.txt` and `build/Dusk-slice.zip`. No notarization.
- **Options.** High is the default. Balanced removes volumetric fog.
  Low also removes depth of field and shadows from the two quay lamps.
  Resolution, moon shadows, contact shadows and reflections stay intact.
  The UI uses a 640 x 360 grid. Dialogue and choices use Literata at 15 px.
  New installs start windowed at 1080p. Legacy x4 and x6 preferences map
  to 720p and 1080p, and fullscreen defaults to Native. Fixed resolutions
  use integer UI scaling. Native allows a fractional fit. The readout in
  Options separates internal 3D size from output. Render scale affects
  the 3D pass only. Keep world art at 64 texels per metre.
  Window size and audio levels are independent. The pause menu shows
  controls, and standing still near a target shows the current J action.
