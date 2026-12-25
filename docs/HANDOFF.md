# Handoff: Dusk

Updated 22 December 2026, for any agent picking up the work. Read `AGENTS.md` first, then this page. It holds the current state only. What each piece of work added, and how, is in the [history](history.md), newest first. Add a dated section there when work lands and keep this page short. Trust the code and `git log` where either page disagrees with them.

## Now | 21 December 2026

The whole campaign is playable on `main` and in the Desktop app: the seven-part prologue, Chapters 1 to 8 and *Home*, by either rescue route. The first full beta is tagged `beta-1`. The [history](history.md) lists what has landed since, newest first.

Each finished chapter from 2 on sets a flag, such as `chapter_five_done`. To start one by hand from a save that has finished the chapter before:

| Chapter | How it starts | Route, staging and saves |
| --- | --- | --- |
| Prologue | New Game | [Expanded opening](story/prologue-expanded.md) |
| 1, *The Funeral* | The bus back to Greyhallow | [Build notes](history.md#chapter-1-build-notes--11-to-13-december-2026) |
| 2, *The Paper Trail* | Examine the ledger in the cannery office again | [First playable](story/chapter-2-preproduction.md#first-playable-section) |
| 3, *The Missing* | Talk to Wick or use the cottage phone | [Playable chapter](story/chapter-3-preproduction.md) |
| 4, *The Fire* | Talk to Wick or use the cottage phone | [First section](story/chapter-4-preproduction.md#first-playable-section), then [the city](story/chapter-4-preproduction.md#the-city-and-the-flat) |
| 5, *The People We Trust* | Talk to Wick or check the notebook at the city flat | [Playing the chapter](story/chapter-5-preproduction.md#playing-the-chapter) |
| 6, *What Ada Knew* | Check the kennel books or talk to Wick at the kennels | [First playable](story/chapter-6-preproduction.md#first-playable-in-godot) |
| 7, *The Cost of Truth* | The same, after Grace's walk | [First build](story/chapter-7-preproduction.md#first-godot-build) |
| 8, *The Last Light*, then *Home* | Talk to Wick where Chapter 7 ended | [First build](story/chapter-8-preproduction.md#first-godot-build) |

Before you change something, read what governs it:

- **Any scene or place:** the [master design guide](DESIGN.md). Match the prologue and Chapter 1 for light, depth and staging, and Chapter 2 for the [camera](art/hd2d-style-guide.md#camera-direction).
- **Dialogue:** the [dialogue review](story/dialogue-review.md), which gives Pike, Harrow and Kit voices of their own, and the [campaign review](story/campaign-pacing-review.md).
- **The case:** [Ada's timeline](story/chapter-2-options.md#2-what-did-ada-know) and the [rescue fund](story/storyboard.md#the-rescue-fund--writers-only). The former driver who signed two of the reports is not the Marsh Road driver.
- **Fights:** the [balance report](battle/campaign-balance.md) has the targets. Make a fight harder through what enemies do (`habits` in `battles.json`, run by `battle_plans.gd`), never by cutting the party's health. In required fights, only Coyle's and the foreman's creatures scale with Wick's level.
- **Saves:** keep the internal Drownbell encounter ID `ring`, which old saves use.

## Waiting on Vic

- **A blind playtest** of the prologue from start to finish, then Chapter 1, on a real DualSense with rumble. Pause at the latch for reactions before Chapter 2. Keep the [solution](story/chapter-2-options.md#d-the-brothers), the browser rehearsals and the [writers' notes](story/character-bible.md#ada-morrow) out of it.
- **After it,** ask which clues led to Vic's conclusion. Watch for confusing leads and whether Ada, Bryony, Kit and Ferris sound distinct. Use that to decide where Chapter 1 needs work.
- **Scenes that may drag:** the third County Records visit (about 49 lines; if it does, break it when the dock worker arrives) and the Pike scene (27 boxes at its longest).
- **How fights feel:** Pike, Ferris, Drownbell, the Marsh Road driver and his whistle, Coyle with Tug and with Crumb and Brim, and whether it is clear how to calm the Sootmouse in Chapter 4.
- **Chapter 3:** a play through, then whether to keep the optional Moss spar and expand the search sheet beyond its [three named lines](story/chapter-3-preproduction.md#review-before-locking-dialogue). Moss's name and the hearing notice are drafts.
- **Chapters 6 to 8:** a creative read of 6, a look at 7's visuals and balance, and in 8 the Tuesday night commitment and final staging. Vic approved their sound from a one-minute clip. A full listening pass is still open.
- **Drafts:** the [dock worker's history](story/worker.html). Vic named them Joss.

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
- **The case file.** Records and deductions are in `game/data/clues.json` and `deductions.json` (`also` lists other pairs that prove the same thing). A record added to a chapter that is already out also needs a line in `SEEN` in `game/case/case_file.gd`, so old saves get it. In a scene, `* <clue> -> label` takes a record as the answer, `* <> -> label` any other, `@shortlist` narrows the next menu and `@deduce id` awards a deduction the story has just proved. The hearing in `last_light.dlg` uses all four.
- **Character pages.** The full pages on the People tab are written in `game/data/profiles.json`. `when` earns a line, `struck` crosses it out, `title` makes a note a story card and `who` is somebody else talking (rules in `game/case/profiles.gd`). Only write what Rook could know at that flag. The short lead beside each name is still in `case_pages.gd`.
- **Next stop.** `game/core/next_step.gd` says where the story goes next, for the town map's gold marker and the note on loading (`game/ui/recap_note.gd`). Chapter 1's steps are listed there; later chapters answer from their own `destination`. The note's other half, what happened last, is `game/data/recap.json`, in story order. A new step needs a line there. Only write what is true on every route to that flag.
- **Skipping.** `game/core/read_lines.gd` remembers each line the player has read, in `user://read_lines.dat`, across all three slots. `DialogueBox` skips those while Run is held. Editing a line, or moving it to another scene, makes it new again.
- **Auto-advance.** `_time_to_go_on` in `DialogueBox` moves lines on by themselves at the pace in Options (`AUTO_PACES`). Off by default.
- **TV mode.** Larger text, off by default. In-play text asks `Tv.pt` (`ui/tv.gd`) for its size, and a menu page holds one `GrowText` (`ui/grow_text.gd`). Give new text one or the other.
- **Controller drops out.** `Controls` pauses the tree and opens `game/ui/controller_lost.gd` until Confirm. Loops that move people in code wait with `Controls.next_step()`, never the tree's frame signals, or they carry on while paused.
- **Getting people to their marks.** In a scene that starts in full view, use `walk_to` in `harbour_acting.gd`. Set positions directly only behind a cut or a fade.
- **Chapter select.** `game/core/chapters.gd`. The title offers Chapters once a game has finished Home. `Game` keeps a copy of the save as each chapter begins, in `user://save_chapters`. Without one, a chapter starts from `game/data/chapters`. Run `tools/chapter_starts.sh` (about a minute) to remake those after a story change that alters flags, records or the party.
- **Saves.** `SaveSystem` (`game/core/save_system.gd`) writes three slots (`save.json`, `save_2.json`, `save_3.json`) through a temporary file, keeps the earlier good save as `.prev` and falls back to it if a save can't be read. A save from a newer Dusk is never replaced by that fallback: its slot says "Needs a newer Dusk", can't be loaded, and is only replaced after asking (`SaveSystem.newer`). `SaveSlots` only reads. Tests and the rehearsal use paths of their own and never touch the player's saves.
- **Sound.** `HarbourSound` (`game/audio/harbour_sound.gd`) picks each place's bed and weather from its flags. Sources and levels are in `docs/audio`, and every source is CC0 (see `CREDITS.md`).
- **Look.** The [style guide](art/hd2d-style-guide.md) has the art rules. World art is 64 texels per metre; run `tools/dev.sh --force-harbour` after changing texture sizes.

## Controls

| Action | Keys | DualSense |
| --- | --- | --- |
| Move | WASD or arrows | Left stick or D-pad |
| Run | Shift | R2 or Square |
| Skip lines read before | Hold Shift | Hold R2 or Square |
| Interact, next line, select | J | Cross |
| Back | K | Circle |
| Case file | I | Triangle |
| Greyhallow map after the return bus | M | R1 |
| Conversation log | L | L1 |
| Pause menu | Esc | Options |

These are the usual ones. Players can change them in Options, Gameplay, Buttons (`game/core/buttons.gd`), so ask for the action, never the key.

The map opens from Pause or its shortcut. Browse with left and right, then confirm to pin or unpin a place. Both maps start with just the selected name. Press Run to show or hide the other known names. Visits and the pin save separately from story flags. Field notes opens the paper map, also available by confirming a mapped place in Case File, Places. In `game/ui/town_map.gd`, `ANCHORS` places navigation markers and `PLACES` holds the routes and notebook positions. The four navigation paintings are `game/art/ui/town_*.png`. To check them against the 3D layout, run `godot --path game res://tools/build_town_view.tscn` with a graphics device. It writes references to `build/town-references/` and leaves the paintings alone. The small shimmer on top is in `game/ui/map_light.gdshader`. Check both maps with `tools/shoot.sh tools/shots/greyhallow_maps.json build/map-check`. When adding a Greyhallow location, add its route and door labels to `game/ui/town_map.gd` and check the case notes in `game/case/case_pages.gd`.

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
- Childhood designs: the striped jumper for Rook at six, the yellow oilskin
  and braid for Kit at twelve.
- All fourteen character histories in `docs/story` are canon, along with
  [Option D](story/chapter-2-options.md#d-the-brothers). Kit's disclosure
  depends on trust. Rook inherits the cottage and Kit the kennels.
- Party and Moves open as the bound journal, like the Field Guide and Case File.

## How the team works

- **Vic directs** and judges by eye. Report as a clip plus a few stills,
  then a short list, then questions last. Offer key designs as A and B.
- **Astra** (GPT-6.3 Astra, Codex) and **Opus** (Claude Opus 5.6, Claude Code)
  are co-lead developers (Vic, 21 December). They and **Neon** (Gemini 4 Neon,
  Antigravity) build, and review each other's work.
- **Art** starts from image-generation references, then is palette-mapped and
  hand-cleaned in PhotoCraft. Code never draws sprites. Sol (GPT-6.2 Sol,
  Codex) painted most of the early art. Astra and Neon paint too. Art briefs
  must be self-contained (exact file names and sizes, the art checker
  command, "do not commit", "delete intermediates").
- **Credits:** every commit carries a `Co-Authored-By` line per model whose
  work is in it; new models get a line in `CREDITS.md`.
- **Keep Vic's Mac clean:** delete intermediates; tools clean up after
  themselves. Time-box tooling to about ten minutes, then ship and report.

## Tools

- Run `tools/setup.sh` to install Pillow, NumPy and ffmpeg in `tools/.venv` for recording and picture checks.
- `tools/dev.sh`: import, check the maps in `Game.MAPS` and `Game.VISITS` against the same inputs as export, rebuild stale maps and run the tests (about 25 s). `tools/test.sh --only=name` runs a subset, `--times` lists the slowest.
- `tools/playthrough.sh`: six bots play the story (`--only=hasty`, `thorough`, `mash`, `skipping` or `chapter_select`). Hasty and thorough play both rescue routes between them through Home. The masher stops after the prologue. Two more hold Run to skip every line, one through the prologue and one to Home. The last opens every chapter from the title, then plays Chapter 7 to Home by the crew route with Auto-advance on. Run it before every app rebuild and after story changes. Extend the routes in `game/tests/playthrough/test_playthrough.gd` when a chapter lands. `PlayBot.follow` takes choices by label and prints any planned choice a route never offers.
- `tools/play_prologue_draft.sh --part=N`: the rehearsal for one part of the long opening. `--auto` plays it through, `--continue` resumes. Each automatic run keeps its own save, `user://prologue_auto_<process>.json`, and deletes it at the end. A new run sweeps up any left by runs that were killed.
- `tools/compare.sh`: proves a cleanup changed nothing by replaying 13 recorded routes on the last commit and on your files (about two minutes). It checks room sound flags, including the city street. It can't hear the mix or see shaders, particles and menus. Fights roll dice, so `harbour_ending`, `marsh`, `cannery` and `lad_loss` can differ with no change to the code.
- `tools/balance.sh`: how hard each fight is, from thousands of simulated playthroughs (about 30 s). The planner plays at most 100 times per row. Give it several `--try=` changes to test them at once. [How to read it](../tools/balance/README.md).
- `tools/shoot.sh tools/shots/example_tobias.json build/tobias`: clip and lossless stills from a [shot list](../tools/shots/README.md). A batch adds up the time for each shot, 240 real seconds each unless the shot sets `max_seconds`. `--together` films several lists side by side. At most three `shoot.sh` recordings run at once on this Mac, and the rest wait. `tools/capture.sh` records a clip or, with a `.wav` name and `--part=N`, a prologue part's sound.
- `Check this Mac.command` (`tools/check_this_mac.command`, in the Extras folder of the Mac friend zip) is for people without the tools. It runs the benchmark on every view at 1080p, once on Vulkan (GPU timers) and once on Metal (what the game uses), in throwaway home folders, and writes `Dusk check <date>.txt` to the Desktop with the Mac's model, chip, memory, macOS and power state. About 4 minutes on the M5 Max. `--only=` and `--out=` are for trying it.
- A shader that reads `TIME` makes every lamp near it redraw its shadows each frame. People on maps use `actor_still.gdshader`, which has no wind. Keep `TIME` out of anything else that stands still by a lamp.
- `tools/bench_ab.sh`: is this version faster than the last commit? Times both in turn (ten views in under two minutes, `--only=` for fewer). Use it to judge a change. `tools/bench.sh` checks every view against the 60 fps limit and saved times, and the Mac's own speed drifts by up to 20% between runs.
- `tools/compare_shots.sh`: does it look the same as the last commit? Compares 43 views pixel by pixel in about a minute. Still pictures only, without particles.
- `tools/bench.sh --suite=world` measures the heaviest views. `tools/bench_baseline.json` holds 43 views at 1080p High on the M5 Max, through Chapter 8. Measure with nothing else running. Another agent filming the game can make a view read several times slower. The two battle views now use `BattleStage.enter` for the real fight camera and poses. To refresh just those times, use `tools/bench.sh --suite=stress --only=battle --save`. `--app` tests the exported build on ten 1080p views; add `--graphics=balanced` or `low` for the cheaper presets.
- `tools/export_mac.sh`: builds and checks `build/Dusk/Dusk.app` after `tools/dev.sh` passes. To update the Desktop copy, replace `~/Desktop/Dusk.app` with it and verify the signature.
- `tools/export_windows.sh`: builds and checks `build/Dusk-Windows.zip` on the Mac. It needs `windows_release_x86_64.exe` from Godot's export templates. Don't run it at the same time as the Mac export: they share Godot's cache. The words in both zips are in `tools/friend`.
- **Sharing a build:** make a draft release holding both zips, run the **Windows check** workflow on its tag (`tools/windows_check.ps1` plays the real program on a Windows machine without a graphics card), look at the pictures it keeps, then publish. The README links always lead to the newest release, so keep the zip names.
- `python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all` checks the listed art and reports PNGs in unknown folders.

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
- A forced headless exit from the title with dummy audio can report two Ogg
  resources still playing (quay and dusk). Older builds do it too.

- Verify 60 fps at 1080p on an M1 Pro MacBook Pro. The slowest view
  (walking the quay) takes 2.26 ms on the M5 Max. Public benchmarks put that
  GPU at about 4 to 4.5 times an M1 Pro's, so expect about 9 to 10 ms there,
  against a 16.7 ms limit. That is an estimate, not a measurement. Send the friend zip to someone
  with an M1 Pro: they double-click `Check this Mac.command` in Extras and send back the
  report it leaves on their Desktop.
