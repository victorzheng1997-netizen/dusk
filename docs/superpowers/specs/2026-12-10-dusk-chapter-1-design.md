# Dusk, Chapter 1: design

Date: 2026-12-10. Director: Vic. Lead: Claude. Art drafts and gameplay help: Sol (Codex).

Labels used below:
- **Decided:** Vic decided it.
- **Proposal:** Claude's suggestion, not yet confirmed. The builder should treat it as the plan unless Vic changes it.
- **Builder's call:** left to whoever plans the build.

Background and earlier decisions are in [docs/CONCEPT.md](../../CONCEPT.md).

## 1. Intent

Dusk is an original, story-first creature RPG for adults. A burned-out city detective and their creature partner, Wick, come home to a fog-bound fishing town after the woman who raised the detective drowns. The police say it was an accident. The town, run by a corrupt mayor, would like it to stay that way.

**Chapter 1** is the first playable chapter. It has two jobs:
1. **Prove the whole loop at target quality:** exploring, talking, investigating, the case file, befriending creatures and battling, all in the agreed art direction.
2. **Hook the player:** a complete, satisfying 60 to 90 minutes that ends on a twist pulling into Chapter 2.

**Who it's for (decided):** Vic plays it himself and shows friends. It's a free fan project, not a commercial release.

## 2. Goals, non-goals, anti-goals

**Goals**
- A Chapter 1 that a friend can download and play start to finish on a Mac, with saving.
- Every screen meets the art bar in §5.
- The mystery is solved by thinking, not by clicking everything. The player has to notice and connect.
- Creatures matter to the story: Wick's reactions and other creatures' grounded "testimony" are real evidence.
- Battles are worth doing. They're short, tactical and few, and they matter to the story.

**Non-goals (Chapter 1)**
- The whole game, the final accusation, or the full creature roster.
- Voice acting, online features, translations, controller rebinding, multiple save slots.
- Windows, Linux or web builds. Nice to have, not required.
- A GBA version or any GBA limits.

**Anti-goals** (failure even if it works)
- It looks like the throwaway demo: mismatched borrowed art, muddy sprites, bright cartoon tiles.
- Anything resembles Pokémon: creature designs, Poké Ball-style capture devices, UI layouts, terms like "trainer" or "gym" used the Pokémon way, or Pokémon's sound.
- Grinding is needed to progress.
- The tone turns cartoonish, quippy or edgy for its own sake. Mature means grief, guilt and quiet menace treated seriously.
- The story is told in long walls of text, or the dialogue sounds robotic. (Vic found Meridian's dialogue "robotic and procedural".)

## 3. Constraints

- **Engine (decided):** Godot 4 (4.7.x, installed via Homebrew). The game is fully custom code. No Pokémon or Emerald code or assets.
- **Original content only.** Assets come from Dusk's own pipeline (§5). Free assets are allowed only if they're CC0 or CC-BY with original designs, and they still have to meet the art bar. The CC0 tiles in spike/godot-demo don't meet it and must not ship.
- **Game text rules (Vic):**
  - No em or en dashes anywhere in game text, drafts or briefs. Use full stops, commas or new sentences.
  - Dialogue needs warmth and personality: hesitation, interruptions, distinct voices. Sol drafts dialogue and Claude edits it.
- **Platform:** macOS Apple Silicon first. Vic and the friend he shares with both use Macs.
- **Team:**
  - Claude: lead. Architecture, map composition, art cleanup, dialogue editing, review.
  - Sol: image-generation art drafts and gameplay code tasks as assigned.
  - Vic: decisions, art picks, playtesting.

## 4. Approaches considered

**Engine**

| Option | Trade-off | Outcome |
| --- | --- | --- |
| pokeemerald-expansion total conversion (Meridian's toolchain) | Gets battles, saving and the tools for free, but leaves Pokémon-shaped UI and code to strip, keeps Nintendo's code, and makes the mystery UI hard on 240×160 | Rejected |
| Custom GBA homebrew (Butano) | Fully ours and runs in mGBA, but the most work, with the same screen and colour limits | Rejected |
| **Godot 4, custom** | Fully ours, no hardware limits, text-based files suit AI agents, a map editor Vic can use, Mac and web exports. Battles, menus and saving get built from scratch. | **Chosen by Vic** |

A throwaway spike in spike/godot-demo proved movement, follower, lighting, fog, portrait dialogue and a case file in Godot.

**Art direction** (all targets in art/target/)

| Option | Trade-off | Outcome |
| --- | --- | --- |
| A: rich 16-bit pixel art | Most consistent and cheapest to produce, slightly flat mood | Asset detail level |
| B: high-resolution pixel art | Best mood, but most of the difference from A is lighting | Mood target, achieved with Godot lighting |
| C: painted 2D | Beautiful, but tiles show seams and characters are hard to animate | Used only where nothing tiles or animates |
| **A plus lighting, with painted C for stills and portraits** | A's cost with B's mood. Painted art lands at the emotional beats | **Chosen by Vic** |

## 5. Art direction and pipeline

> For current production, follow the [master design guide](../../DESIGN.md) and [HD-2D art and camera guide](../../art/hd2d-style-guide.md). This section records the initial design.

**Decided**
- The world (tiles, props, characters, overworld creatures, battle sprites) is pixel art at the detail level of `art/target/style_a_16bit.png`.
- Godot supplies the mood of `art/target/style_b_hd_pixel.png`:
  - dynamic lights (windows, lamps, Wick's flame)
  - drifting fog
  - water reflections and shimmer
  - a cold blue dusk grade
- Painted art in the style of `art/target/style_c_painted.png` is used for:
  - dialogue portraits
  - story stills at key moments
  - the title screen
  - case-file and creature-journal illustrations
- **Pipeline:** Sol drafts with image generation, Vic picks, Claude cleans up (grid, palette, consistency) and checks against the targets.
- **Vic does not want purely code-drawn sprites.**
- **Approvals (decided):** Vic signs off key designs only: Wick, each named cast member and creature design, one tileset per area, and the master palette. Everything else follows those and is judged against the targets. Sol and Claude pass work to each other directly. Vic sees screenshots at each milestone.
- **Placeholders (decided):** rough placeholder art is fine in early test builds. It must all be replaced before anything is shared.

**Proposal (technical)**
- **Resolution:**
  - Game resolution 320×180, scaled by whole numbers (×4 = 1280×720, ×6 = 1920×1080).
  - The world uses 16×16 tiles. Characters are about 16×24. Overworld creatures fit a 24×24 box or smaller.
  - Battle sprites are 96×96, since there's no longer any 64×64 GBA limit.
  - The 64×64 Wick sprites in art/sprites/wick/ get redrawn or upscaled to 96×96 to the new bar.
- **Shared palette:** one master palette of about 48 colours for the whole world, so assets from different drafts match. Each creature has its own colours within it.
- **Painted portraits:** about 160×160 source, shown smoothly scaled. This is the one place filtered (non-pixel) scaling is allowed.
- **Wick has a reference sheet:** front, side, back, the overworld walk, and portrait expressions (sad, wary, warm). Every Wick asset is checked against it.
- **Wick's approved key designs (Vic, 2026-12-10):**
  - **Painted portraits** in art/portraits/wick/: neutral, happy, sad, alert, growl and uneasy.
  - **Overworld set** in art/sprites/wick/overworld/: the walk cycle in three directions, five poses and two icons. Approved as the working set; the side profile gets judged again in the harbour scene.
  - **Battle sprites** in art/sprites/wick/battle96/: neutral, determined and hurt.
  - Older 64×64 moods are in art/sprites/wick/.

**Builder's call:** tooling for slicing drafts into tiles, checking the palette, and laying out atlases.

## 6. Story: Chapter 1

**Story decisions through 2026-12-11**
- [Rook and Wick](../../story/rook-and-wick.md) is the character canon, including their years in the city and the reason for Rook's leave. Save the details of that case for later chapters.
- Rook raised Wick from eight weeks old. She is their permanent partner. Gull was Ada's companion.
- **The man at the top is the town's corrupt mayor.** Greyhallow is full of his people, and of people with secrets they want kept.
- Testimony is grounded (§7.4). Fights with shady townsfolk are how clues get pried loose (§7.5).

The remaining mystery outline is Claude's proposal. The cast and scenes below use the established history of Rook and Wick.

### 6.1 The cast

| Name (placeholder) | Who they are | Secret |
| --- | --- | --- |
| **Rook** (player names them) | 27, they/them. Raised by Ada. Left Greyhallow at 18. A perceptive city detective on forced leave, dry with friends and unguarded with Wick. | Why they were put on leave and kept putting off the visit home. |
| **Wick** | 9, she/her. Ada gave her to Rook the day they left. A seasoned tracker, watchful with strangers, affectionate and stubborn at home. She misses Ada too. | Wick was in the city with Rook when Ada died. Her reactions tell Rook what she senses now. |
| **Ada Morrow** (the victim) | Creature breeder on the headland. Raised Rook. Found drowned off her own pier. | Trusted two forged reports over Kit’s warning. Later stopped selling to Coyle and arranged safe homes. |
| **Mayor Silas Harrow** | Gives the eulogy. | Directed the search away from the cannery to protect Sam. Covered up Ada’s murder. |
| **Sam Harrow** | Town clerk and Silas’s brother. | Clears false rescue claims. Ordered Ada’s death. |
| **Sergeant Pike** | The town's only police officer. Ruled it an accident. | Paid through the rescue fund under the initials S.H. Scared, not evil. |
| **Brann Coyle** | Runs a rescue ward at the cannery. | Pockets reimbursements for fictitious care. Arranged the sabotage of the pier. |
| **Lettie Morrow** | Ada's cousin, contesting the will | Deep in debt to the mayor. A red herring: she was in town that night to beg Ada for money. |
| **Old Tobias, the keeper** | Lighthouse keeper. Drinks. Saw the lamp go out. | Saw more than he says (later chapters) |
| **Grace Ashby** | Mother of Nell, the child who went missing ten years ago. Never stopped looking. | None. She's owed the truth. |
| **Kit** | 22. Idolized Ada and wants to help, maybe too much. | Works nights for Coyle. Ada trusted Kit with the meeting time, and Kit told Coyle without knowing what would happen. |
| **Bryony Hale** | Innkeeper of the Drowned Lantern. Hears everything, sells nothing for free. | Pays Coyle "insurance" |
| **Coyle’s lads** | Dockhands who answer to Coyle. | Block Rook’s investigation. |
| **Gull** | Ada's own creature, a Greywing. It vanished the night she died. Found hiding in the marsh, traumatised. | It saw the planks being sawn and swapped. It is the witness. |

### 6.2 The truth (spoilers, for the team only)

**Ten years ago.** The council paid Coyle for repairs and staffing he never provided. Nine-year-old Nell Ashby got through a broken gate at the cannery. A frightened dog Ada bred killed her. Coyle carried her into the marsh. Silas steered searchers away from the ward.

**This year.** Ada checked the signatures, halted sales and left Kit an apology with the solicitor. While tracing returned animals she bought the old dog back and arranged foster care. She found gingham in his collar and asked Kit to meet her at midnight. Kit gave Coyle the time and place when asking for leave. See the [current storyboard](../../story/storyboard.md) for the evidence and the brothers’ roles.

**The night she died.** Coyle's lads sawed through the boards at the pier's end. Ada walked out with her lamp, the boards gave way, and the black water took her. The keeper saw the lamp, then darkness. Before dawn, the lads swapped in new boards and dumped the sawn ones in the marsh reeds. Gull saw all of it. Next morning the sergeant ruled it an accident two hours before the body was even recovered. The mayor's people searched Ada's cottage for the ribbon and changed the lock, so the heirs couldn't get in first.

**The ribbon.** A thread remains under the collar lining. Ada sewed a scrap into her kennel coat. Grace recognises the stitching in Chapter 3.

### 6.3 Chapter 1 beats

1. **Cold open (painted still).** Night, fog, a lamp moving at the end of a pier, then it goes out. No words.
2. **Arrival and funeral.** Rook and Wick get off the bus at the chapel. The mayor gives a moving eulogy, and Wick, normally steady, presses against Rook's legs and won't stop growling at him. Rook meets the town at the graveside: Pike, Lettie, Coyle, Tobias, Grace, Kit and Bryony. (Setup: Wick's reaction to the mayor pays off at the end.)
3. **Harbour (free exploration).** This is the spike's scene, done properly. Three opening clues:
   - the keeper's lamp
   - the new boards at the pier's end
   - the changed lock on Ada's door
4. **First fight.** One of Coyle's lads blocks the quay: "Mayor's town, detective. Go home." He's the battle tutorial. Wick is already a seasoned fighter, so this teaches the controls, not the creature. Win, and he lets slip that the lads were "working late" the night Ada died.
5. **The marsh (first route).** Wild creatures, and the first optional befriendings. Here Rook finds **Gull**, Ada's missing creature. Befriending it is a story event, not a battle: patience, Wick, and Ada's old whistle from the cottage. Gull then leads Rook into the reeds and drags out the **sawn plank ends**, cut clean, not broken. Another lad guards the marsh gate: a second fight.
6. **Ada's cottage.** Getting in needs the new key, which Kit has "for safekeeping". Kit hands it over nervously. Wick searches the rooms for Ada. Rook sits with her before looking for evidence. The place has been searched. Ada's note reads "Midnight. End of the pier. I'll bring what I found."
7. **The inn.** Talking, alibis and contradictions. Lettie claims she was in the city that night, but Bryony says she drank at the inn that night (red herring). Dialogue choices (gentle, blunt, guarded) change how people open up. Upstairs, Wick has claimed the bed in an optional scene.
8. **Deductions** (in the case file):
   - **D1:** new boards + sawn plank ends = *the pier was sabotaged. It was not an accident.*
   - **D2:** Ada's note + the keeper's lamp = *Ada went to meet someone at midnight. She was lured.*
   - D1 opens a confrontation with Sergeant Pike. He picks a fight rather than answer (the third fight). He drops his copy of the report, which was filed two hours before the body was recovered (a new clue).
9. **The cannery (boss).** Calm Drownbell or win the encounter to reach the ledger. Vet bill 906 appears twice, marked paid. A separate payment to Pike bears the initials S.H.
   - **D3:** the report's timing + the ledger = *Pike is paid to call it an accident.*
10. **Twist and end (painted still).** Wick sniffs the ledger and growls exactly as she did at the funeral. Rook recognises the smell of the mayor's sweet pipe tobacco. The office door creaks. The mayor is standing there, smiling. "Detective. I think it's time we talked." *To be continued.*

**Chapter 1 clues (about 10):**
- the keeper's lamp
- the new boards
- the changed lock
- the lad's "working late"
- the sawn plank ends
- Ada's note
- Lettie's broken alibi (red herring)
- Grace's memory that Ada visited last week to ask what Nell was wearing that night (points to Chapter 2)
- the early report
- the ledger

## 7. Systems: Chapter 1 scope

**7.1 Exploring the world** (proposal, based on the spike)
- Four-direction grid movement. Running is allowed.
- Wick follows the player.
- Doors and map transitions.
- Things to examine and NPCs to talk to.
- Camera with map limits.
- Lighting and fog layers per map.
- Always dusk or night in Chapter 1, with no day cycle.

**7.2 Dialogue** (proposal)
- A text box that types itself out, with painted portraits and speaker names.
- Dialogue choices, with 2 or 3 options.
- Flags and conditions.
- Portraits can change expression mid-scene.
- Narration with no portrait.
- **Builder's call:** the script format. It must be plain text that Sol and Claude can write and review in git, with flags and choices. A custom lightweight format is fine, and so is an existing Godot dialogue plugin with a text format and a permissive licence.

**7.3 Case file** (proposal)
- Tabs:
  - **Clues:** text, where the clue came from, and a small painted or pixel image.
  - **People:** a portrait and known facts that update as you learn more.
  - **Places.**
- **Deductions:** choose two clues and confirm a link. A correct link adds a deduction and opens a lead. A wrong one gets a gentle "that doesn't connect" with no penalty, and the attempt isn't counted. Chapter 1 has 2 or 3 deductions.
- **Not in Chapter 1:** accusations.

**7.4 Creatures and befriending** (proposal)
- No capture devices.
- A wild creature can be **befriended** once it's weakened in battle, by an action that fits the creature: offering food, sitting with it, or showing Wick. Success depends on its condition and the action chosen.
- Some creatures can only be befriended outside battle, as story events. Gull is one.
- **Witness creatures (decided: grounded).** Wick speaks to Rook. Other creatures communicate through behaviour. None show visions. Testimony is behaviour the detective reads: leading Rook somewhere, digging something up, cowering at a voice, refusing a place, reacting to a smell. Rook's narration says what it means, and the clue goes into the case file. Wick does this throughout, and so do befriended witnesses.
- **Party (decided).** Wick holds one of the four places permanently. She can switch out of a fight. Up to three other creatures can join her.
- **Chapter 1 roster:** about 8 species. Wick (fully grown and experienced from the start), Gull the Greywing, and 6 coastal and marsh creatures drawn from the earlier ideas (Haarmoth, Lurkel, Tinclaw, Drownbell), redrawn through the pipeline.
- **Creature journal:** an entry for each creature seen or befriended, with painted art.

**7.5 Battles** (proposal)
- Turn-based, one on one. Switching costs a turn.
- Each creature has up to 4 moves.
- Stats: HP, Attack, Defence, Focus (special), Resolve (special defence), Speed. Levels and experience.
- **Six types**, with a type chart: Tide, Ember, Stone, Gale, Wild, Gloom.
- **Creatures can have one or two types (decided, Vic, 2026-12-11).** Against a dual type, the two multipliers multiply together. The same-type bonus applies when the move matches either of the user's types.
  - **Wick is Ember and Gloom:** fire and ghost, a candle that burns at funerals.
  - Wick is weak to Tide, Stone and Gale, and resists Wild.
- **Statuses:** Soaked, Burned, Shaken, Asleep.
- **Battle screen:** its own layout, deliberately not Pokémon's. Painted backdrop per area, 96×96 sprites, HP shown in Dusk's style.
- **Chapter 1 battles (decided: fights with shady townsfolk are how clues come loose):**
  - Coyle's lad on the quay (the tutorial).
  - The lad guarding the marsh gate.
  - Sergeant Pike.
  - The cannery boss: Drownbell, frightened by the bell.
  - Optional: one or two more of the mayor's people around town, each giving up a minor clue or item when beaten.
  - After every human fight, the loser talks. A clue, a slip or an item comes out of it.
  - Wild creatures on the marsh are optional, for befriending and experience. They're visible on the map, not random, so the player can avoid them.
- **No grinding:** a player who fights every visible creature once should be the right level for the boss.

**7.6 Menus and saving** (proposal)
- Pause menu: Party, Case File, Journal, Items, Save, Options.
- One save slot, plus an autosave on every map change.
- Options: text speed, volume, window scale.

**7.7 Audio**
- Vic chose a trial with human-composed CC0 piano in a few quiet moments. See [harbour audio](../../audio/harbour.md). Keep exploration mostly unscored. The final score is open.

## 8. Content: Chapter 1 scope

**Proposal**
- **Maps (7):**
  - chapel and graveyard
  - harbour quay (with the pier)
  - the inn interior
  - Ada's cottage interior
  - the marsh path
  - the cannery outside
  - the cannery office
- **Named characters:** Rook, Wick, Gull, Mayor Harrow, and the 7 townsfolk (Pike, Coyle, Lettie, Tobias, Grace, Kit, Bryony). Each has a painted portrait. Plus 3 or 4 of Coyle's lads with overworld sprites, and about 10 background townsfolk.
- **Creatures:** about 8 species, each with a battle sprite (front and back), an overworld sprite with a walk cycle, and a journal painting.
- **Clues and deductions:** about 10 clues and 2 or 3 deductions.
- **Painted stills:** 3 (the cold open, the funeral, the final twist).

## 9. Quality bar and checking

**Proposal**
- Every new map gets a screenshot set at game resolution. Claude scores each one against the targets in art/target, the way Meridian's maps were scored, and shows Vic before calling it done.
- **Automated tests,** run headless:
  - a scripted playthrough bot that finishes Chapter 1
  - softlock checks (every required clue can be reached)
  - battle balance runs (the boss is winnable at the expected level with the expected team)
  - a text checker (no dashes, line-length fit)
- **Release:** a signed Mac app zip with a START HERE note, as Meridian's friend package had.

## 9a. Build order (Claude's call)

1. **A vertical slice first,** built to the full art bar: the harbour map, the dialogue and case-file systems, Wick's tutorial battle, and the befriending of one creature. This is the first thing Vic can show friends, and the point where the art pipeline gets proven at scale.
2. The rest of Chapter 1's systems and maps.
3. Story content last, written by Sol and edited by Claude, following §6.

The Mac build uses free ad-hoc signing, as Meridian's friend package did.

## 10. What's left to the builder

- Godot project structure, code architecture, and scene and resource layout.
- The dialogue script format (within the rules in §7.2).
- Battle maths: damage formula, stat curves, type chart values. Vic reviews the feel, not the numbers.
- Tooling: asset slicing and palette checks, the playthrough bot framework, build and export scripts.
- How Sol's and Claude's work is split into tasks.

## 11. Open questions for Vic

1. **Names.** All the names in §6.1 are placeholders, including the town (Greyhallow), the default detective name (Rook) and the mayor. Vic can rename anyone at any time. Changing names won't change the plan.

Resolved on 2026-12-11
- Befriending and a party of four, including Wick.
- Rook and Wick's history, personalities and ages are canon.

Resolved on 2026-12-10:
- **Culprit:** the corrupt mayor.
- **Wick:** the detective's long-time partner.
- **Testimony:** grounded.
- **Battles:** shady townsfolk give up clues.
- **Approvals:** Vic signs off key designs only, and placeholders are fine in early builds.
- **Ada** raised the detective. This was the proposal, and Vic didn't object.
