# Handoff: Dusk

Updated 21 December 2026, for any agent picking up the work. Read `AGENTS.md` first, then this page. It holds the current state only. What each piece of work added, and how, is in the [history](history.md), newest first. Add a dated section there when work lands and keep this page short. Trust the code and `git log` where either page disagrees with them.

## Now | 21 December 2026

- Added on 21 December, on `main` and in the Desktop app: [optional fights that are easier to find](history.md#optional-fights-that-are-easier-to-find--21-december-2026), [a sound for every move](history.md#a-sound-for-every-move--21-december-2026), [one look for Wick](history.md#one-look-for-wick--21-december-2026), [creature calls and a second investigation tune](history.md#creature-calls-and-a-second-investigation-tune--21-december-2026), [boss music](history.md#music-for-the-serious-fights--21-december-2026), [sound for the last three chapters](history.md#sound-pass-on-the-last-three-chapters--21-december-2026), and new art for [Croft and Sam](history.md#faces-for-croft-and-sam--21-december-2026), [four companions](history.md#close-ups-for-four-companions--21-december-2026) and [Rook's notebook](history.md#rooks-notebook-at-the-star--21-december-2026).

- A [cold read of both rescue routes](story/campaign-pacing-review.md#cold-read-after-the-revision--20-december-2026) followed the dialogue revision. Vic approved the fixes, including a Sunday funeral and why Joss kept quiet. The Pike scene has since been cut from 39 boxes to 27 on its longest route. Whether it still drags waits for Vic's playtest.

- The [battle animation pass](history.md#battle-animation--20-december-2026) is playable across presets. Start with Ember Flick into Kindle, then try Black Flame. Turn Zoom also controls the attack push. The Max reflections are easiest to see on the quay.

- The first full campaign beta is tagged `beta-1`. Both rescue routes reach Home. The [campaign polish](history.md#campaign-polish-after-beta-1--20-december-2026) follows that tag. A first-time controller playtest and a full listening pass remain open. Vic has approved the sound of Chapters 6 to 8 from a one-minute clip.

- Opus tuned Coyle, the Chapter 7 reserve scaling and both Tobias rematches. The [campaign balance report](battle/campaign-balance.md) covers both rescues. Playtest Coyle with Tug and with Crumb and Brim. Vic approved two follow-ups on 21 December. Coyle's and the foreman's creatures [gain a level or two](battle/campaign-balance.md#finales-that-keep-up--21-december-2026) when Wick arrives at 18 or above, and Coyle's [split up after a faint](battle/campaign-balance.md#coyle-after-a-faint--21-december-2026). Nobody else scales with Wick's level.

- Chapter 8, *The Last Light*, and *Home* have a [first playable build](story/chapter-8-preproduction.md#first-godot-build). Talk to Wick after Chapter 7, then meet Kit at the pier head and at the east landing. After the vote and landing, use the kennel books, meet Grace west of the pier and check the cups in the cottage. Walk west with Wick or hold Confirm to skip to the bench. Both rescues reach the ending. The Tuesday night commitment and final staging remain open for Vic’s review.

- Chapter 7, *The Cost of Truth*, has a [first Godot build](story/chapter-7-preproduction.md#first-godot-build). After Grace's walk, use the kennel books or talk to Wick at the kennels. The two rescue routes each have two fights. Both reach `chapter_seven_done`. The five approved cast designs, Joss's guarded portrait, the net loft and the evening practice are in game. Vic's visual, listening and balance reviews remain open.
- Chapter 6, *What Ada Knew*, is playable from start to finish (`chapter_six_done`), with Croft A art, the [lower ward set](../game/world/ward_set.gd), [character animations](../game/world/ward_motion.gd), the chapter sound pass, Opus's pacing pass and a Chapters 1 through 6 consistency pass (895 tests and all three playthrough bots passing). After Chapter 5 use the kennel books or talk to Wick at the kennels. Visit the washhouse door and use the books to make the call. County Records and the weigh office ledger work in either order. See the [route, staging and pacing decisions](story/chapter-6-preproduction.md#first-playable-in-godot). Vic's creative read and listening check remain open.
- Chapter 5, *The People We Trust*, is playable from start to finish (`chapter_five_done`): from the flat callback (`trust_flat.dlg`) through Friday morning (the foster dog ramp reunion and Kit signing her statement in `trust_morning.dlg`), Tug's quay introduction, optional practice spar (`spar_tug`) and recruitment (`trust_quay.dlg`), all three investigations playable in any order (`trust_investigations.dlg`, `chapter_five.gd`: bill 906 at County Records, Mrs Vale's arrivals book in `vale_home`, and blue ticket 318; the May ledger, Christmas sofa photo, former driver's April ferry log, and Ada's order book at the cottage; Lane's cannery steps blind spot, weigh office 14 August shift sheet, and the practice daybook K03 entry), and the quiet kennel ending (Kit's shift-swap confession and the green-blanket call for the chosen family). After Chapter 4 talk to Wick or use the flat notebook. Vic chose Tug B, foster dog A, Lane B and Mrs Vale A. See the [design references](story/chapter-5-preproduction.md#design-review), [rehearsal](story/chapter-5-rehearsal.html) and [encounter plan](battle/chapter-5-encounters.md).
- Chapters 3, 4 and 6 each add a match to the west quay stall. Open matches come first on its menu and the case file names who is waiting. Each pays experience and one lunch ticket on the first win. After Kit signs, talk to Coyle's lad in the east cannery yard before Chapter 5 ends. Beating his level 17 Rivetusk adds the ward card to the case file. All four fights allow withdrawal and a retry. See [the encounter notes](battle/chapter-5-encounters.md).
- Lane B and Mrs Vale A now have dedicated world sprites at the cannery steps, weigh office and Vale home. Tug’s quay scene has a dedicated deckhand, grounded skiff, fish barrow and coiled towline.

- Chapter 4, *The Fire*, is playable through both final questions. From a completed Chapter 3 save, talk to Wick or use the cottage phone. After Kit's calls, take the west sign on the quay. Talk to Wick on West Road to board. At number 6 walk left to the lane for the station or right to Alder's. Return to number 6 after the hearing. Check the notebook by the window after Kit rings. See the [checkpoints and handoff](story/chapter-4-preproduction.md#the-city-and-the-flat) and [dialogue rehearsal](story/chapter-4-rehearsal.html).

- Start every chapter with the [master design guide](DESIGN.md). Match the prologue and Chapter 1 for light, depth and staging. Use [Chapter 2’s camera direction](art/hd2d-style-guide.md#camera-direction) for exploration, dialogue and close-ups.

- Follow [Ada’s revised timeline](story/chapter-2-options.md#2-what-did-ada-know). Chapter 2 plants the former driver’s name on two reports. Keep him distinct from the Marsh Road driver. Check the signatures in Chapter 5. Kit shares part of Ada’s letter in Chapter 6.
- Use the [rescue fund outline](story/storyboard.md#the-rescue-fund--writers-only). Pike, the ledger and the case file use the rescue fund. Older builds have the previous dialogue. Keep the internal Drownbell encounter ID `ring` for save compatibility.

- New Game starts in a storm when Rook is six. The [expanded opening](story/prologue-expanded.md) includes the quay errand, Nell's search, two evenings with Ada and the postponed visit. Vic picked the striped jumper for Rook at six and the yellow oilskin and braid for Kit at twelve. Both are in game. Check pacing with Vic.
- Astra and Opus reviewed all the dialogue in the prologue and Chapter 1, then gave Pike, Harrow and Kit voices of their own. Read the [dialogue review](story/dialogue-review.md) before changing lines.
- Chapter 2 starts at the office ledger after the latch. Six new maps connect to the quay and marsh. Continue restores the saved map and migrates old preview checkpoints. The west quay has a jobs board and stall. See the [map builder](../game/tools/build_paper.gd), [scenery](../game/world/paper_scenery.gd) and [story controller](../game/world/chapter_two.gd). Forced headless exit from the title with dummy audio can report two Ogg resources still playing (quay and dusk), also reproduced on the prior Desktop build.
- Chapter 3, *The Missing*, is playable from start to finish. After Chapter 2, talk to Wick or use the cottage phone and choose Start Chapter 3. It runs from Ada's letter and the height marks through the vet practice on West Road, Barney's new home, Grace's stitching and Sam's window, to the search sketch at the tide gauge, then ends at Ada's kitchen door. Two optional Chapter 3 encounters plus a sandbox spar are built: the dry-stone wall skirmish on West Road (`west_road_wall`, Lv 15 Bellfry and Cindermoor, open from `#4 The kennel office` onward, withdraw and retry, one-time XP), Moss's spar on the marsh bank (`spar_moss`), and the zero-stakes Cairnram practice spar at Ada's bowl (`spar_cairnram`, unlocked once `sparred_cairnram` is set). The [preproduction plan](story/chapter-3-preproduction.md) explains how to play it and what carries over from Chapter 2. The [encounter notes](battle/chapter-3-encounters.md) cover all three bouts. Vic approved Barney B, Vet A and Carer B on 17 December. The script is `game/story/missing.dlg`, the controller `game/world/chapter_three.gd` and the saved progress `game/core/missing_progress.gd`. The ending flags `missing_invited_wick` or `missing_offered_wick_stay` say what Rook offered Wick for the city hearing. Chapter 4 reads them at the cottage.
- Party and Moves now open as the bound journal, like the Field Guide and Case File. Vic chose it from the two concepts in `tools/preview_party.command`.
- On the Chapter 3 build the world art check passed and a casual player who rests beats every Chapter 1 and 2 fight first time at least 84% of the time (`tools/balance.sh`). Moss now charges the weaker friend and follows up on them, so a masher wins 44% of first tries with Wick and Gull and a casual player still always wins (`tools/balance.sh --route=chapter3 --runs=1000`). Rook's patching carries the casual player. Anything that brought them under 95% left the masher near 10%. An enemy's `habits` in `battles.json` turn on behaviour like this (`battle_plans.gd`). From Chapter 2 on, aim for about 80 to 85% for that player and under 50% for one who mashes the strongest hit. Make fights harder through what enemies do (plans, wind-ups, an owner who helps), never by cutting the party's health.
- All 13 items on the [new art list](art/new-art-list.md) are complete, including the furnished rooms, carved pews and marsh banks.
- Work from 15 to 18 December, each with a dated section in the history: a speed pass (see the [open items](#open-items) for current frame times), Chapter 3, County Records in three visits around Kit's call to dispatch, the Marsh Road driver's whistle (level 15, two actions, Confront stops it, a CC0 whistle sound), the Party and Moves journal, Wick answers "Talk to Wick" at every free-walk stage of the prologue, lighting checked with dialogue up (no burned-out faces, posts fade in close-ups), Octopath lighting inside and out (pools of light in every room, a view of its own for each window, lamp pools on the ground outdoors), save hardening (an earlier copy of each save, failed saves said out loud, damaged parties tidied), rain, dawn and weather sound, outdoor air and lived-in dressing, Wick in fights, stats on the Party page.
- The long opening's room builders now live with the others in `game/tools` (`build_laundry.gd`, `build_city.gd`, `build_flat.gd`, run by `build_prologue_maps.gd`). They are part of the game, not a throwaway draft.
- The rehearsal's automatic runs each save to `user://prologue_auto_<process>.json`. A run deletes its save when it ends, and a new run sweeps up any left by runs that were killed. `test_rehearsal_cleanup` covers both.

- Chapter 2 has a [preproduction plan](story/chapter-2-preproduction.md), [The Latch & Breakfast](story/latch-and-breakfast.html), [County Records](story/latch-and-breakfast.html#records), [Ada’s kennel book](story/latch-and-breakfast.html#kennels), [Marsh Road and the holding pen](story/latch-and-breakfast.html#road), [the will and collar call](story/latch-and-breakfast.html#will) and an [interactive desk rehearsal](story/chapter-2-rehearsal.html). Save the rehearsals until after the blind playtest. The [final review](story/chapter-2-review.md) is complete. All three follow-up decisions are approved and the rehearsal passed 192 scripted runs. The [Godot script](../game/story/paper_trail.dlg) now runs from the office ledger through the collar call and both endings. See the [production notes](story/chapter-2-preproduction.md#first-playable-section) for locations and checkpoints.

- Clover joins from Ada's vegetable patch after Kit reads the letter in Chapter 6, with no fight. Snatch, Scatterseed, Skittish and First Bite are new. Clover's [portrait](../art/reference/portraits/clover_ab.md) is in. The [dock worker's history](story/worker.html) is a draft. Vic named them Joss and chose the tide board at first light for their Chapter 7 meeting. Chapter 7 sets `knows_worker` at the introduction. See the [history](history.md).

## Waiting

- **On Vic:** the Chapter 1 playtest, the seven-part prologue played start to finish, rumble and the controls on a real DualSense, how Pike, Ferris and Drownbell feel, the Marsh Road driver's fight and whistle, and whether the third County Records visit (about 49 lines) drags. If it does, break it when the dock worker arrives. Pause at the latch for blind reactions before choosing Chapter 2.
- Vic approved [Ada](story/ada.html), [Kit](story/kit.html), [Rook](story/rook.html), [Wick](story/wick.html), [Pip](story/pip.html), [Grace](story/grace.html), [Harrow](story/harrow.html), [Coyle](story/coyle.html), [Pike](story/pike.html), [Lettie](story/lettie.html), [Bryony](story/bryony.html), [Tobias](story/tobias.html) and [Ferris](story/ferris.html) on 16 December. Vic also approved [Sam](story/sam.html) and Option D. All fourteen histories are canon. See the [writers’ notes](story/character-bible.md#ada-morrow) after the blind playtest.
- **On Vic, Chapter 3:** a play through Chapter 3 (including the newly built West Road wall skirmish and Ada's bowl Cairnram spar). Then two open design choices from the [preproduction review](story/chapter-3-preproduction.md#review-before-locking-dialogue): keep the optional Moss spar and expand the historical search sheet beyond the three named lines. Moss's working name and the hearing notice are still draft.
- **After the playtest:** use what Vic found to decide where Chapter 1 needs work. Watch for confusing leads and whether Ada, Bryony, Kit and Ferris sound distinct. Read the [eight-chapter storyboard](story/storyboard.md) before extending Chapter 2, *The Paper Trail*. Ask Vic which clues led to their conclusion. Keep the [approved solution](story/chapter-2-options.md#d-the-brothers) out of the blind playtest. Kit’s disclosure now depends on trust. The split inheritance is approved. Rook inherits the cottage and Kit the kennels.

## What Dusk is

Dusk is a working title. Vic has yet to choose the final name. Keep the
project name and save directory stable during development.

Vic's original, story-first creature RPG. Rook (27, they/them)
and Wick (9, she/her) return to Greyhallow for Ada's funeral. Ada raised
Rook. Rook raised Wick, a fire and ghost hound, from eight weeks old.
Wick speaks to Rook. Other creatures communicate through behaviour. Fighting shady
townsfolk shakes clues loose. Godot 4.7.2, 2.5D in the Octopath style:
block-built 3D with pixel textures, billboard sprite characters, side-on
battles. Target: 60 fps at 1080p on an M1 Pro MacBook Pro.

- Read [Rook and Wick](story/rook-and-wick.md) before writing either character. It includes spoilers for later chapters.
- See the [storyboard](story/storyboard.md) and [character bible](story/character-bible.md) for the current story and cast.
- 2.5D design: `docs/superpowers/specs/2026-12-11-dusk-hd2d-design.md`
- Art rules: `docs/art/hd2d-style-guide.md`
- Original slice plan: `docs/superpowers/plans/2026-12-11-dusk-hd2d-slice.md`

## Where things live

- **Maps.** `game/world/harbour.gd` runs every map. What makes a place different (who is there, its arrival scene, its sound, what follows a talk or a fight) lives in `game/world/places`. To add a map, write a script there and list it in `Harbour.PLACES` and `Game.MAPS`; `place.gd` explains each hook. Fights and walk-offs are in `encounters.gd`, and the `--dev-*` launch flags in `game/dev/dev_start.gd`.
- **Generated scenes.** Every map is built by a script in `game/tools`. Never hand-edit the output.
  - `game/maps/harbour.tscn` comes from `game/world/harbour_layout.gd` through `build_harbour.gd`.
  - The marsh comes from `game/world/marsh_layout.gd` through `build_marsh.gd`. The cottage, chapel, inn and cannery have `build_cottage.gd`, `build_chapel.gd`, `build_inn.gd` and `build_cannery.gd`. Rooms share `build_interior.gd`.
  - The long opening's rooms (`game/prologue/laundry.tscn`, `city.tscn`, `flat.tscn`) come from `build_laundry.gd`, `build_city.gd` and `build_flat.gd`. `tools/prologue_maps.sh` rebuilds whichever is stale, and `tools/dev.sh` runs it for you. Godot gives nodes new random IDs on every save. Both scripts keep the committed file when a rebuild changes nothing else (`tools/lib/maps.sh`), so don't commit a map whose diff is only `unique_id` lines.
- **Chapter 3.** `game/world/chapter_three.gd` takes over from `chapter_two.gd` once Chapter 3 starts and places each scene. `game/core/missing_progress.gd` holds the chapter's state. The practice and West Road maps come from `game/tools/build_paper.gd`, like Chapter 2's. Barney's home is a visit, listed in `Game.VISITS`, so it has no town map pin (`game/world/places/barney_home.gd`). The search sketch is `game/ui/search_routes.gd`.
- **The prologue.** `game/prologue/director.gd` stages the seven-part long opening that New Game plays. `game/world/long_opening.gd` and the place scripts open each part in the real game. The rehearsal in `game/tools/draft` opens the same rooms on their own save (`tools/play_prologue_draft.sh`).
- **Story.** Scenes are `.dlg` files in `game/story` (the long opening's is `game/prologue/opening.dlg`), written to the [dialogue and text guide](story/dialogue-and-text.md). Busts are in `game/art/busts`, world art in `game/art/world`.
- **Saves.** `SaveSystem` (`game/core/save_system.gd`) writes three slots (`save.json`, `save_2.json`, `save_3.json`) through a temporary file, keeps the earlier good save as `.prev` and falls back to it if a save can't be read. A save from a newer Dusk is never replaced by that fallback: its slot says "Needs a newer Dusk", can't be loaded, and is only replaced after asking (`SaveSystem.newer`). `SaveSlots` only reads. Tests and the rehearsal use paths of their own and never touch the player's saves.
- **Sound.** `HarbourSound` (`game/audio/harbour_sound.gd`) picks each place's bed and weather from its flags. Sources and levels are in `docs/audio`, and every source is CC0 (see `CREDITS.md`).
- **Look.** The [style guide](art/hd2d-style-guide.md) has the art rules. World art is 64 texels per metre; run `tools/dev.sh --force-harbour` after changing texture sizes.

## Controls

| Action | Keys | DualSense |
| --- | --- | --- |
| Move | WASD or arrows | Left stick or D-pad |
| Run | Shift | R2 or Square |
| Interact, next line, select | J | Cross |
| Back | K | Circle |
| Case file | I | Triangle |
| Greyhallow map after the return bus | M | R1 |
| Conversation log | L | L1 |
| Pause menu | Esc | Options |

The map opens from Pause or its shortcut. Browse with left and right, then confirm to pin or unpin a place. Visits and the pin save separately from story flags. When adding a Greyhallow location, add its route and door labels to `game/ui/town_map.gd` and check the case notes in `game/case/case_pages.gd`.

Put every new prompt through `Controls.prompt(label, "{confirm}   Continue")` and never write a key's name in a label; a test looks for them. Never use Z or X.

## How fights work

[The design](superpowers/specs/2026-12-13-dusk-battle-rework-design.md), approved by Vic on 13 December, owns the rules, the six fights and the screen. The [battle bible](battle-bible.md) owns types, levels, learning moves and traits.

| File in `game/battle` | Job |
|---|---|
| `battle_rules.gd` | Every rule, with no knowledge of the screen |
| `battle_plans.gd` | Picks what the enemies mean to do |
| `battle_pilot.gd` | Plays the player's side well, for tools and tests |
| `battle_scene.gd` | Runs a fight: asks the player, asks the rules, plays the answer |
| `battle_hud.gd` | The screen |
| `battle_stage.gd` | The fighters on the real map |
| `battle_effects.gd` | The cards, pieces and lights a move throws |
| `bold_moves.gd` | The six moves with staging of their own |

Fights are in `game/data/battles.json`. `confront.ways` lists what Rook can use against whoever is behind one, `remarks` what they say in passing and `win` the music afterwards. Black Flame, Squall, Dive, Toll, Shelter and Thick Fog are staged in `bold_moves.gd`. `tools/shoot.sh tools/shots/bold_moves.json build/move-effects` films all six. Where everyone stands is `FRIENDS` and `FOES` in `battle_stage.gd` and `ARENAS` in the harbour layout. The lens is `BATTLE_FOV` in `camera_rig.gd`. A hit that finds a weakness gets a burst, a big gold number and its own sound. A resisted one gets a dull scuff and a small grey number (`verdict` in `battle_effects.gd`, `pop_damage` in `battle_hud.gd`). Plates never cover Rook's face or the owner's (`_keep_off_faces`). On somebody's turn they step forward and the camera leans in on them, then stands back while you aim (`attend` in `battle_stage.gd`). Options has Turn zoom, which turns the lean off and keeps the step. One arrow hangs over whoever's turn it is and slides to whoever they aim at (`_over_head` in `battle_hud.gd`). Friends have a thin experience bar under their health, which a win fills (`grow`). Turn arrow, Enemy next move and EXP in fights are in Options too, on by default. Options has a Battle section. Battle speed (Normal or Fast, 1.5 times) and Hold to speed up (Run plays a round 3 times as fast) set `Engine.time_scale` while a round plays out (`pace` in `battle_scene.gd`). Choosing, replacing and lessons stay at 1, and the scale goes back to 1 when the fight ends. Shot lists can use `{"options": {...}}` and `{"hold": "run"}` / `{"release": "run"}`. Enemy next move covers the badges (`plan_badge.gd`), the "Next:" line and the "!" beside Confront. With EXP off, a win still shows the bar. `tools/shoot.sh tools/shots/turn_arrow.json build/turns` films both. Each creature lists its own [weaknesses](battle/weaknesses.md). There is no type chart.

**Companions.** Ten in all (Vic, 13 December): six join through the story and four can be missed. Four travel, with Wick always one of them. The rest live at Ada's (`game/world/residents.gd`), where Rook can talk to them and trade places. Trading also works wherever Rook can rest (`GameStateData.can_trade`). Friends at Ada's earn the same experience as the ones travelling. Every other creature is an opponent or wildlife. The cast is in the [creature roster](creature-roster.md#companions).

For recordings, a battle step is a list like `"p0 lunge e1"`. `tools/shots/pike_fight.json` shows the Pike fight.

## Vic's decisions (don't reopen without asking)

- Befriending replaces capture. Wick permanently occupies one of four
  party places. She can switch out in battle.
- Present-day Wick stays a tall, lean hound with a feathered tail and candle
  flame tip. Use puppy Wick B in the departure memory and bedroom photograph.
  Portraits must read calm and kind at neutral. Only "sad" droops.
- Approved designs: Rook B and Wick B overworld sprites, the 48-colour
  master palette, sky B (cloud banks). Tobias A, the lad B and Gull B were
  picked by Claude when Vic said to pick.
- Vic approved Wick B and Gull A for dialogue. The six Wick expressions
  and two Gull expressions use the designs in
  `art/reference/portraits/wick_gull_ab.png`. Review all eight with
  `tools/shoot.sh tools/shots/portraits.json build/portraits`.
- Vic chose the open dialogue look with big painted portraits on 2026-12-12:
  no box, the foot of the screen darkens, cut-out busts rise from the bottom
  corners, words start at the left beside the speaker, choices sit under the
  line they answer. Rook is on the left, everyone else on the right, and the
  listener is smaller and dimmed. Narration is italic with no portrait.
  Positions are in `game/dialogue/dialogue_layout.gd`. The busts live in
  `game/art/busts` ([how to make one](../art/reference/portraits/busts.md)).
  The 160 px portraits stay in the case file and party list. In story text,
  `*word*` leans on a word and `{word}` turns a clue gold. Review with
  `tools/shoot.sh tools/shots/dialogue.json build/dialogue`. See the
  [design](superpowers/specs/2026-12-12-dusk-dialogue-flow-design.md).
- Vic chose Ada A and young Rook B for the prologue portraits, painted by
  Astra. Ada also has `warm` and `soft`. Young Rook has `nervous` and `happy`.
  The [portrait notes](../art/reference/prologue/portraits/README.md) hold the
  prompts. The memory shows Rook at eighteen while `prologue_pending` is set.
- Keep the original harbour street at 32° and save the sky reveal for the hilltop. Choose the walking pitch and travel limits for each new map.
- Look: crisp, not hazy (no full-frame bloom, faint fog). Motion and
  particles move in whole texels with hard alpha.
- Names are placeholders. No em or en dashes in game text, docs or commits.

## How the team works

- **Vic directs** and judges by eye. Report as a clip plus a few stills,
  then a short list, then questions last. Offer key designs as A and B.
- **Sol** (GPT-6.2 Sol, Codex) paints: image-generation references, then
  palette-mapped and hand-cleaned in PhotoCraft. Code never draws sprites.
  Sol's briefs must be self-contained (exact file names and sizes, the art
  checker command, "do not commit", "delete intermediates").
- **Credits:** every commit carries a `Co-Authored-By` line per model whose
  work is in it; new models get a line in `CREDITS.md`.
- **Keep Vic's Mac clean:** delete intermediates; tools clean up after
  themselves. Time-box tooling to about ten minutes, then ship and report.

## Tools

- `tools/dev.sh`: import, rebuild any stale maps, run the tests (about 25 s). `tools/test.sh --only=name` runs a subset, `--times` lists the slowest.
- `tools/playthrough.sh`: three bots play from New Game (`--only=hasty`, `thorough` or `mash`). Hasty and thorough play both rescue routes between them through Home. The masher stops after the prologue. Run it before every app rebuild and after story changes. Extend the routes in `game/tests/playthrough/test_playthrough.gd` when a chapter lands. `PlayBot.follow` takes choices by label and prints any planned choice a route never offers.
- `tools/play_prologue_draft.sh --part=N`: the rehearsal for one part of the long opening. `--auto` plays it through, `--continue` resumes.
- `tools/compare.sh`: proves a cleanup changed nothing by replaying 13 recorded routes on the last commit and on your files (about two minutes). It can't hear sound or see shaders, particles and menus.
- `tools/balance.sh`: how hard each fight is, from thousands of simulated playthroughs (about 30 s). [How to read it](../tools/balance/README.md).
- `tools/shoot.sh shots/x.json out/`: clip and stills from a shot list. Each shot gets 240 real seconds unless its list sets `max_seconds`. `tools/capture.sh` records a clip or, with a `.wav` name and `--part=N`, a prologue part's sound.
- `Check this Mac.command` (`tools/check_this_mac.command`, shipped beside the app in the friend zip) is for people without the tools. It runs the benchmark on every view at 1080p, once on Vulkan (GPU timers) and once on Metal (what the game uses), in throwaway home folders, and writes `Dusk check <date>.txt` to the Desktop with the Mac's model, chip, memory, macOS and power state. About 4 minutes on the M5 Max. `--only=` and `--out=` are for trying it.
- `tools/bench.sh --suite=world` measures the heaviest views. `tools/bench_baseline.json` holds 43 views at 1080p High on the M5 Max, through Chapter 8. Measure with nothing else running. Another agent filming the game can make a view read several times slower. The baseline from 20 December was up to a third too slow and was replaced on 21 December. `--app` tests the exported build on ten 1080p views; add `--graphics=balanced` or `low` for the cheaper presets.
- `tools/export_mac.sh`: builds and checks `build/Dusk/Dusk.app` after `tools/dev.sh` passes. To update the Desktop copy, replace `~/Desktop/Dusk.app` with it and verify the signature.
- `python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all`

## Open items

- [Max graphics](art/max-graphics.md) is optional. Under Graphics, press left once from High to try Max. High stays the default.
- [Dialogue pacing and emotional continuity](story/campaign-pacing-review.md) has Opus’s findings and Astra’s recommendations. The revisions are playable. Ask a fresh player what Sam thought Ada knew before they visit Records after the vote.

- Godot 4.7.2 reports three dummy shader allocations at headless shutdown.
  It is an engine bug in the headless (dummy) renderer, not Dusk code, and
  the game itself is unaffected (the Metal capture logs are clean). Each
  ParticleProcessMaterial shader that a GPUParticles3D with a draw pass
  uses is never freed. The harbour's `Fx` particles make three. This
  reproduces it with nothing from Dusk loaded:
  `var p := GPUParticles3D.new(); p.draw_pass_1 = QuadMesh.new();
  p.process_material = ParticleProcessMaterial.new(); p.free()` in a
  `SceneTree` script run with `godot --headless`. A fix needs a Godot
  patch or a newer release. Nothing else leaks at exit in the tests.

- Verify 60 fps at 1080p on an M1 Pro MacBook Pro. The slowest view
  (walking the quay) takes 2.26 ms on the M5 Max. Public benchmarks put that
  GPU at about 4 to 4.5 times an M1 Pro's, so expect about 9 to 10 ms there,
  against a 16.7 ms limit. That is an estimate, not a measurement. Send the friend zip to someone
  with an M1 Pro: they double-click `Check this Mac.command` and send back the
  report it leaves on their Desktop.
