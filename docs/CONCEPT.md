# Dusk: concept

> **Update, 2026-12-10:** parts of this early concept were superseded by [the Chapter 1 design](superpowers/specs/2026-12-10-dusk-chapter-1-design.md). Wick is now the detective's own long-time partner, not the victim's creature. The corrupt mayor is behind the death. Testimony is grounded. Where the two documents disagree, follow the design doc.

Status: early concept, 2026-12-10. Worked out between Vic and Claude in a brainstorm. Items marked **Settled** are Vic's decisions. Items marked **Proposal** are Claude's suggestions that Vic hasn't confirmed yet, so treat them as starting points.

## The pitch

A burned-out city detective comes home to a fog-bound fishing town to bury someone from their past. The police say it was an accident. The only witness is the victim's creature, and it can't talk.

## Who it's for

**Settled:** Vic plays it himself and shows it to friends. It's a story-first creature RPG with an adult tone.

## Tone

**Settled:** mature and story-focused.

**Proposal:** "mature" means serious subjects treated with weight, not shock. The themes are grief, guilt, small-town silence, what people owe each other, and the cost of looking away when care fails. Violence happens mostly off screen and is felt through its aftermath. The story should be clear enough to follow without being simplified.

## The player

**Settled:** the player is an adult detective.

**Proposal:**
- They're on forced leave after a case in the city went wrong. The game can reveal what happened slowly, and it can echo the main mystery.
- They grew up in the town and left. The victim is someone from their past: the person who raised them, or an estranged older sibling. Vic to choose.
- They have no authority here. The local police want them gone, and nobody has to answer their questions. Every lead has to be earned.

## The victim and the starter

**Settled:** the victim was a creature breeder, found drowned and ruled an accident. Their creature is grieving and skittish, and it won't let anyone near except the detective. It saw what happened.

**Settled:** the victim's creature is the player's starter.

**Proposal:**
- Its reactions to people, places and smells are clues. It flinches at a voice, growls at a coat, or won't cross a certain jetty.
- It evolves at story moments, not at a set level. Each evolution comes with trust earned, and with a memory it can finally show you.

## How the mystery and the creature RPG fit together

**Settled:** an even split between investigation and classic creature-RPG play: routes, wild encounters, levelling and building a team.

**Proposal:**
- **The town is the map.** Harbour, cannery, cliffs, marsh, lighthouse road, the victim's farm on the headland. Each one is a place to explore for evidence and a route with wild creatures.
- **Creatures are witnesses.** Wild creatures that live near a scene, and suspects' own creatures, each hold a piece of the truth. Befriending or catching them unlocks what they know. Collecting is investigating.
- **Team strength opens story beats.** Getting past a suspect's guard creature, or surviving the cliffs at night. Grinding has a reason because the case needs it.
- **Battles have story weight.** Suspects can set their creatures on you. At the cannery, players can recognise what frightens Drownbell and silence the bell to get past peacefully.
- **Case file.** A menu that tracks clues, testimony and open questions, so players can pick up after a break.

## Creatures

**Proposal:** about 30 to 40 creatures, all native to this coastline (sea, shore, marsh, cliff, fog, night). A small roster lets every creature have a place in the story and a possible role as a witness.

## The town and its secrets

**Settled:** the town has a public rescue fund being drained by fraudulent claims, a fight over the victim's inheritance, and a child who went missing ten years ago.

**Proposal for places:**
- The harbour and the pub, where the town talks and lies.
- The cannery, with a working rescue service and a neglected lower ward.
- The victim's breeding farm out on the headland.
- The cliffs and the lighthouse, where someone saw something that night.
- The marsh, where the search for the missing child ended.
- The chapel and graveyard, for the funeral that opens the game.

**Proposal for the cast** (roles only, names to come):
- The police sergeant who ruled it an accident. Lazy, scared, or covering?
- A relative contesting the will.
- The cannery owner who pockets money intended for treatment and foster care. See the [storyboard](story/storyboard.md#the-rescue-fund--writers-only) for the evidence.
- The lighthouse keeper, who drinks and won't say what they saw.
- The missing child's parent, who never stopped looking.
- A young local who idolized the victim and wants to help, maybe too much.

**Proposal for the structure:** the drowning and the missing child turn out to be connected. The victim was close to finding out what happened ten years ago. The actual answer is Vic's to decide.

**Proposal for the ending:** the player names who did it. A wrong or half-proved accusation has consequences that play out, rather than ending in a game over.

## Engine and art

**Settled (2026-12-10):** Dusk is a fully custom game in **Godot 4**, not an Emerald total conversion. This replaces the earlier Meridian toolchain plan. The throwaway test is in spike/godot-demo.

**Settled (2026-12-10): the art direction is "A plus lighting".** Assets are drawn at the detail level of target screenshot A (art/target/style_a_16bit.png), which is rich 16-bit-era pixel art. Godot adds the atmosphere of target B (art/target/style_b_hd_pixel.png) in real time: glowing windows, lamp pools, drifting fog, reflections on the water, and Wick's flickering flame. These targets are the bar every asset is judged against.

**Art pipeline:** Sol drafts with image generation, Vic picks, then Claude cleans each asset up to the grid, palette and target. Vic doesn't want purely code-drawn sprites.

**Proposal:** Vic likes the painted look of target C (art/target/style_c_painted.png). Use it where nothing needs to tile or animate: dialogue portraits, story stills for key moments, the title screen, and case-file and creature-journal illustrations. The world itself stays pixel art.

**Open:** music and sound.

## Open questions for Vic

1. Who was the victim to the detective?
2. Who did it, and why? This fixes everything else in the mystery.
3. What went wrong on the detective's last case in the city?
4. Town name, and the names of the cast and the starter.
5. How long a game: a short first chapter, or the whole story?
6. Art source for creatures, characters and music.
