# Dusk | Battle progression

[Battle bible](../battle-bible.md) · [Research](research.md)

**Proposal for Vic, 13 December 2026.** This covers XP, levels, moves and passives. The combat rework owns all in-fight behaviour and the five Chapter 1 starter kits. The battle bible owns types and this progression plan.

**Live** means the current working tree. **Draft** exists only in the throwaway two against two fight in `game/tools/battle_draft/`. **Proposed** is new here. All proposed numbers are starting points for the simulator.

## How this fits the team rework

The [rework design](../superpowers/specs/2026-12-13-dusk-battle-rework-design.md) records Vic's team battle direction. Use existing levels in the first balance pass. Shared points, including rewards for resting friends, await approval. A fifth move creates a loadout choice without deleting anything. The examples below assume the proposed starting kits for illustration. Benchmarks from the old campaign only describe the baseline.

## Summary

1. Wick goes from level 12 to about 38 over eight chapters. Every level costs 100 points.
2. Story fights pay fixed points to every friend, including those resting. Talking past a fight pays the same.
3. Friends who fall behind Wick catch up. A chapter ceiling limits early overlevelling.
4. A creature never forgets a move. Equip any four known moves, free, outside battle.
5. Each creature equips one passive from up to three choices after the first balance pass.
6. No evolution, stat training, random natures or ability rolls. Wick stays Wick.

## What exists now

| Area | Live behaviour | Source |
|---|---|---|
| XP curve | Level cubed. Maximum 100 | `Creature.gain_xp` |
| XP reward | `floor(xp_yield * level / 7)`, times 3 for an opponent | `BattleEngine.xp_reward` |
| Who earns it | The creature that lands the finish. Talking past Ferris pays the first creature standing | `BattleEngine`, `DlgRunner` |
| Stats | HP `floor(2 * base * level / 100) + level + 10`. Others the same term plus 5 | `Creature` |
| Moves | Four maximum. A fifth silently pushes out the oldest | `Creature.gain_xp` |
| Choosing or relearning moves | None. A forgotten move is gone | No interface |
| Passives | None | No field in `species.json` |
| Party | Four travel, the rest go in `resting`. Wick can't rest | `GameStateData` |

### Current gaps

- The forgotten move problem is latent. All 14 species in `species.json` have four or fewer moves, so nothing has been lost yet. The fifth learnset entry triggers it.
- Battle reports a new level but doesn't announce a new move.
- Draft kits, powers and multipliers are constants in `rules.gd`. Ember Flick is 40 power live and 35 in the draft. Copy no draft number without deciding which is right.

### Why change XP

The cost of the next level grows faster than battle rewards. At equal level, a trainer opponent with 80 yield pays 342 XP at level 10 against a cost of 331. The next level costs about 1.84 such payouts at 20, 2.72 at 30 and 3.59 at 40. Dusk has a handful of fights per chapter, so we'd need filler or inflated yields.

Finisher XP also punishes using support creatures, especially in two against two.

Chapter 1 today pays 1,560 XP on the required route, whether Ferris is fought or talked round. If Wick earns all of it, Wick ends at level 14. Spread across finishers, the result varies with who landed the last hit.

## Proposed levels and points

`points` runs from 0 to 99. Each 100 gives one level. Keep the stat formula. Shared points change early levels, so rerun balance before adoption.

### Chapter bands

These targets assume the required route with no optional fights.

| Chapter | Starts | Ends | Required points | Ceiling | Story opponents |
|---|---|---|---|---|---|
| 1 The Funeral | 12 | 15 | 300 | 16 | 8 to 15 (live) |
| 2 The Paper Trail | 15 | 18 | 300 | 19 | 14 to 18 |
| 3 The Missing | 18 | 21 | 300 | 22 | 17 to 21 |
| 4 The Fire | 21 | 23 | 200 | 24 | 20 to 23 |
| 5 The People We Trust | 23 | 27 | 400 | 28 | 23 to 27 |
| 6 What Ada Knew | 27 | 31 | 400 | 32 | 27 to 31 |
| 7 The Cost of Truth | 31 | 35 | 400 | 36 | 31 to 35 |
| 8 The Last Light | 35 | 38 | 300 | 40 | 34 to 39 |

Chapter 4 is a disciplinary hearing, so it asks for less. Later chapters can change length by redistributing points, without touching the curve. New progression stops at 40.

### Rewards

Store `points` per encounter in `battles.json`.

| Encounter | Points |
|---|---|
| Minor story fight | 50 |
| Standard story fight | 70 to 80 |
| Chapter finale | 100 |
| Optional wild encounter, won or befriended | 20, once per encounter |
| Story or case milestone | 25 to 50, only where a chapter has few fights |

### Payment order

1. A win, a befriending and a peaceful resolution of the same encounter pay the same. Record the encounter flag so it pays once.
2. Everyone in `party` and `resting` is paid, including fainted friends. Add a new recruit after distributing points. Snapshot the current party and resting list before paying anyone.
3. Take each creature's gap behind Wick before payment. A gap of 4 or more pays double. A gap of 2 or 3 pays 1.5 times, rounded down. Otherwise pay face value.
4. On reaching the ceiling, stop at 0 points. Anyone already at or above it keeps their level and banked points unchanged. Say "As strong as they'll get for now" on the Party page.
5. Losing or leaving pays nothing and removes nothing.
6. On a level, raise current HP by the gain in maximum HP, as now. A fainted friend stays fainted.

Never scale opponents to the player. Returning to an early fight should feel easier.

### Chapter 1 worked example

Set Coyle's lad to 50, Ferris to 70, Pike to 80 and the ring to 100. Gull joins at level 10 after the lad.

| After | Wick | Gap before | Gull |
|---|---|---|---|
| Start | 12 + 0 | | |
| Coyle's lad, then Gull joins | 12 + 50 | | 10 + 0 |
| Ferris, fought or talked round | 13 + 20 | 2 | 11 + 5 |
| Pike | 14 + 0 | 2 | 12 + 25 |
| Ring | 15 + 0 | 2 | 13 + 75 |

Both optional wild encounters add 40 points to Wick. Wick reaches 15 + 40, below the ceiling. Their absence costs less than half a level.

### New friends

A story recruit joins at the level written for the scene, no lower than 3 below Wick's expected level. They know every level move up to that point. If a player returns late for a wild friend, keep the level they fought and let catch-up work.

## Proposed moves

### Known and equipped

- `known` is permanent. `moves` stays the equipped list of one to four.
- Change moves on the Party page at any time outside battle. No fee, item or tutor.
- Learning fills an empty slot automatically. With four equipped, add the move to `known` and mark it New. Never interrupt the scene for a choice.
- Show a swap with the old and new effect, type, power and effort cost together.
- Require at least one damaging move that costs no effort. If a swap would remove the last, explain why it's refused.
- Opponents use an explicit `moves` list in battle data. Adding a move to a learnset must not change an old fight.

Because nothing is forgotten, relearning is just equipping it again.

### Three ways to learn

| Source | Use | Rule |
|---|---|---|
| Level | The creature's own style | 10 or 11 by level 34, including the starting kit |
| Lesson | A person or place teaches a compatible move | One or two per chapter. Reusable and never missable |
| Bond | A story moment changes how a named friend fights | One each for Wick and Gull at first. Required route only |

Lessons can fill a coverage gap. They shouldn't hand out another species' signature. If a player misses the scene, put the lesson in Ada's kennel notes by the next chapter. This is a story placement for Vic to approve.

### Cadence and budget

Aim for **12 to 15 unique learnable moves** per species, four equipped. Count 10 or 11 level moves including the starting kit, two or three compatible lessons and zero or one bond move. A signature counts once inside its acquisition source. A late recruit starts with its earned options. No optional lesson or bond is required for a story fight.

| Level | Cumulative level moves | Purpose |
|---|---:|---|
| Through 12 | 3 to 5 | Starter kit and early identity. Follow the combat spec for Chapter 1. |
| 13 to 20 | 6 to 7 | Coverage and the first real loadout choices |
| 21 to 27 | 8 to 9 | Protection, setup or a different target |
| 28 to 34 | 10 to 11 | A late signature and an alternative to an early role |

Use the rework’s effort bands. Plain attacks build 1, light support is free, strong moves cost 2 and a best move costs 3. Use its six conditions and two combos. Aim for a damaging option of each type by level 20. Leave the first six fights unchanged when expanding later learnsets.

### Example learnsets

**Partial examples only.** Bold entries are proposals. The combat spec takes precedence for starting kits. A library entry need not be equipped.

| Creature | Early | 13 to 20 | 24 to 26 | 31 to 34 |
|---|---|---|---|---|
| Wick | Ember Flick 1, Lunge 1, Low Growl 8, Hold Fast 11, **Black Flame 12** (Gloom, equipped over Hold Fast) | **Heel 19** (move in front, brace) | **Kindle 25** (strong against Burned, ends it) | **Last Light 33** (Ember, both foes) |
| Mourngull | Peck 1, Gust 1, Mourning Cry 9, **Squall 10** | **Salt Wing 19** (physical Gale) | **Tailwind 25** (brace ally) | **Harbour Dive 32** |
| Kilnback | Ember Flick 1, Shell Up 1, Banked Coal 8 | Kiln Heave 13, **Stoke 19** (ally's next Ember attack) | **Hearthwall 26** (cover and brace) | **Open Kiln 33** |
| Fenlure | Brine Spray 1, Marsh Snare 1, Low Growl 9 | Undertow 14, **Reed Veil 20** (protect ally from one status) | **Drag Under 26** (strong against Exposed) | **Floodmark 33** |

Bond moves sit outside this table. One possibility is that Wick learns a two creature move with Gull after Chapter 5. Gull learns a calling move after leading Rook in Chapter 6. Vic decides after the scenes exist.

Use the same budget for the other ten species. Build each full learnset when its chapter is scheduled.

## Proposed passives

Call them **traits** in game. An equipped trait is active while its creature is on the field. These examples assume paired combat where they refer to guard, partners or effort. One can be equipped. The first is known on joining. The second opens at level 20 and the third at 30. A new recruit unlocks all choices earned at its level. Swap them outside battle for free.

The first team build excludes traits. The following 28 ideas cover the first two choices only. Draft the third after baseline testing. Wick could try Kindling at 30, regaining 1 effort when consuming a burn once per round. Every effect must appear in the forecast and respect Alert.

### Trait constraints

- It has one visible trigger and one effect a player can repeat in a sentence.
- No random chance. No type immunity. No extra turns.
- Direct damage modifiers stay within 20%. HP recovery stays within 1/16 of maximum per round.
- Effort refunds, guard wear and status prevention happen at most once per round for a side, or once per battle where stated.
- Two equal traits on a side don't stack.
- Read shows an opponent's trait. Show its name when it triggers. An opponent using its second trait needs a story reason or a clear visual cue.

| Creature | First trait | Second trait at 20 |
|---|---|---|
| Wick | **Faithful**, takes 15% less when stepping in | **Low Light**, deals 15% more below half HP |
| Mourngull | **Lookout**, first hit on a foe preparing an attack wears 1 extra guard, once per round | **Sea Legs**, stops the first Soaked per battle |
| Tinclaw | **Hard Shell**, takes 20% less from the first hit each battle | **Salvager**, gains 1 effort when a foe's guard breaks, once per battle |
| Haarmoth | **Soft Wings**, takes 15% less from physical hits while above half HP | **Dust**, the first Shaken it applies lasts 1 extra round |
| Drownbell | **Deep Toll**, Shaken foes deal 10% less to it | **Undertide**, deals 15% more to Soaked foes |
| Kilnback | **Firebrick**, stops the first Burned per battle | **Banked Heat**, its first Ember hit after being hit deals 15% more |
| Fenlure | **Patient**, deals 15% more if it acts after its ally | **Reedbed**, ally takes 15% less after Fenlure uses a support move, until round end |
| Cairnram | **Sure Footed**, stops the first Exposed per battle | **Headlong**, deals 15% more to an open foe |
| Thistlehop | **Skittish**, takes 15% less if it has already acted | **Seedfall**, its first support move each battle costs 1 less effort |
| Bellfry | **Roost**, its first support move each battle costs 1 less effort | **Resonance**, its first damaging hit after support wears 1 extra guard, once per round |
| Briarhound | **Watchful**, stops the first Shaken per battle | **Hold On**, deals 15% more to Exposed foes |
| Sootmouse | **Warm Cheeks**, first hit on an unburned foe deals 15% more | **Scurry**, after a support move, takes 15% less until round end |
| Cindermoor | **Curl Up**, a damage reduction move also clears Shaken | **Smoulder**, the first contact attacker each battle is Burned |
| Steamussel | **Clamp**, takes 15% less while braced | **Pressure**, deals 15% more after taking a hit this round |

Recheck all triggers against the combat spec before coding. Don't recreate a removed rule inside a passive.

## Data and code

Add lesson IDs and level-gated trait IDs to species data after approval. Use the rework spec for encounter structure, initial moves and combat costs. Put traits in `game/data/traits.json` with `id`, `name`, `text`, `hook`, `limit` and `effect`.

Start with `damage_dealt`, `damage_taken`, `status_try`, `guard_wear`, `guard_broken`, `effort_cost`, `after_move` and `after_hit`. Check the attacker first, then target, ally and remaining actors in party order. A trait can't trigger another trait. Preview and execution must call the same calculation.

### Integration order

1. Establish the six-fight baseline at existing levels without traits.
2. Once approved, test permanent learning, shared payment and migration against that baseline.
3. Test revised coverage and trait effects separately. Recheck all six encounters.

Put payment in one function used by battle, dialogue and the simulator. Today `_check_end`, `DlgRunner` and `balance_sim.gd` each call XP logic separately.

## Save migration from version 2 to 3

| Field | Conversion |
|---|---|
| `level` | Keep the saved level, even above 40. Freeze progression above the current cap |
| `xp` | Remove it after calculating `points = floor(100 * (xp - L^3) / ((L + 1)^3 - L^3))`, clamped to 0 to 99 |
| `known` | Saved moves plus every learnset move up to the level, without duplicates |
| `moves` | Keep valid equipped moves in order, repair a missing free attack and fill empty slots. Apply the new starter presets to untouched default kits only |
| `trait` | First trait |
| `paid` | Mark completed encounters from existing story flags so they can't pay again |
| `hp`, status, resting friends | Keep |

Before bumping the version, check the migration. `SaveSystem._upgrade()` erases position and facing for every older version. That is right for version 1 and wrong for version 2. Only the upgrade from 1 to 2 clears position. The upgrade from 2 to 3 changes progression. Keep the existing backup of the old file.

Unknown moves are dropped, as now. Unknown traits fall back to the first. Loading and saving version 3 twice must give the same data.

## Validation

### Automatic checks

- Every learnset, lesson, opponent move and trait ID exists. Learnsets are sorted and have no duplicates.
- Each species has a free damaging move at join and damage for each of its types by 20.
- Every chapter's required paths, fought or peaceful, pay the points in the band table.
- The Chapter 1 example produces the exact table above.
- Payment covers several levels, catch-up boundaries, the ceiling, fainted and resting friends, and repeat visits.
- A fifth move is kept in `known` and equipped moves don't change.
- Migration covers level 12 at 0%, partway and almost full, a resting friend, invalid moves and version 1.
- Trait limits reset at the right time. Deterministic previews match actual damage. Random rolls stay within the preview range.

### Balance gates

Extend the simulator to use the final rules. Every story fight needs results for the expected level, 2 below with no optional fights, and the chapter ceiling. Use default moves first, then sensible swaps.

| Question | Starting target |
|---|---|
| Casual, rested, expected level, required friends | About 80% first try, close to the current rested Pike result |
| Same fight at the ceiling | No more than 15 points easier |
| Any single trait | No more than 8 points change in win rate |
| Any move equipped on every sensible build | Review it |
| Any pair clearing every chapter best | Review it |

Show Vic before and after numbers. A playtest outranks the simulator.

On 13 December the draft fight's 100 fight quick run gave a greedy attacker ignoring Rook 0%, casual 77% and planner 100%. That is one fight at fixed levels. It doesn't validate this progression.

## Decisions for Vic

1. Levels 12 to about 38, with a small ceiling above each chapter?
2. Shared points for every friend, including those resting?
3. Free move changes with nothing forgotten?
4. Three trait choices at recruitment, 20 and 30 after the first balance pass?
5. No evolution? Growth comes from moves, traits and story.
