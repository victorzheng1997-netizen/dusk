# Lived-in Dressing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the flat's window a view and dress the empty harbour terraces and the prologue street's gardens with existing art.

**Architecture:** The window gets a `View` node of unshaded sprites behind the frame, cropped to the opening at true pixel size, tinted each frame from the pane's colour by a small script. The harbour dressing goes in `HarbourLayout` lists, with colliders for hard props. The street dressing goes in `build_city.gd`.

**Tech Stack:** Godot 4.7.2, GDScript, generated scenes.

**Spec:** `docs/superpowers/specs/2026-12-15-dusk-lived-in-dressing-design.md`

## Global Constraints

- Existing art only. Never plot sprites from code. Sprites stay at 64 texels per metre (no scaling).
- Change generated maps only through their builders, then rebuild with `tools/dev.sh` (harbour) and `tools/prologue_maps.sh --force city flat` (prologue).
- The director and the telephone tint `World/Pane` through its material's `albedo_color`. Keep that path and material type.
- No clutter on paths, stairs, doors, triggers or NPC spots. Clumps with gaps, never rows.
- The slowest benchmark view stays near 2.02 ms.

## Review Focus

- Rook walking into a new hard prop on a terrace: expect a collider, not a walk-through.
- The bots' route up the terraces to the chapel: expect it to stay open (`tools/playthrough.sh`).
- The flat at each hour (evening, night, dawn, Sunday): expect the roofs to read as a silhouette against the pane, never brighter than it.
- The street camera: expect nothing new in the gardens tall enough to hide Rook on the street.
- The terrace views at the bench's "stairs" and "hilltop" cameras: expect the frame cost to stay near today's.

---

### Task 1: The flat's window view

**Files:**
- Create: `game/world/window_view.gd`
- Modify: `game/tools/draft/build_flat.gd`
- Test: `game/tests/integration/test_window_view.gd`

**Interfaces:**
- Produces: `WindowView` (`extends Node3D`), `@export var pane_path: NodePath`, `const SHADE := 0.85`. Each frame every `Sprite3D` child's `modulate` is the pane colour times `SHADE`, alpha 1.

- [ ] **Step 1: Write the failing test** `test_flat_window_shows_roofs_tinted_by_the_pane`: instance `res://prologue/flat.tscn`, assert `World/View` is a `WindowView` with a `Sprite3D` child using `hill_roofs.png` with `region_enabled`; set the pane colour to `#1B2342`, call `_process(0)`, assert the roofs' modulate equals that colour times 0.85.
- [ ] **Step 2: Run** `tools/test.sh --only=window_view`. Expected: FAIL, no `World/View`.
- [ ] **Step 3: Implement** `WindowView`, then in `build_flat.gd` add `View` with a `Roofs` sprite cropped to the opening (1.7 by 1.4 m, 109 by 90 texels), just in front of the pane.
- [ ] **Step 4: Rebuild the flat and run the test.** Expected: PASS.
- [ ] **Step 5: Film the flat at each hour** with `tools/play_prologue_draft.sh` stills and check the view reads.

### Task 2: Harbour terraces as back gardens

**Files:**
- Modify: `game/world/harbour_layout.gd` (`DRESSING`, `PROPS`, `WALLS`)
- Test: `game/tests/integration/test_harbour3d.gd`

- [ ] **Step 1: Write the failing test** `test_terraces_are_dressed`: count `DRESSING` and `PROPS` entries whose `pos.y` is 2 or 4; assert at least 12 per terrace. Assert each hard prop on a terrace (crates, barrels, barrel, rock_small, fence, lobster_pots, wicker_basket) lies inside one `WALLS` box widened by 0.6 m.
- [ ] **Step 2: Run** `tools/test.sh --only=harbour3d`. Expected: FAIL.
- [ ] **Step 3: Add the dressing.** On each walkable terrace: a tree, two or three gorse clumps, bushes, flower clumps and rocks along the back wall, a washing line hung between a tree and stacked crates, a fence run, and crates and barrels by the stairs. Keep out of x -1.9 to 1.9, the lamp, the east barricade and anything already placed. Add a collider in `WALLS` for each hard prop.
- [ ] **Step 4: Run** `tools/dev.sh` and `tools/playthrough.sh`. Expected: all pass, PASS 2.
- [ ] **Step 5: Film the terraces** (the shots Vic sent: west of the inn, the stair climb, the terraces behind the boarded house) and compare before and after.

### Task 3: The prologue street's gardens

**Files:**
- Modify: `game/tools/draft/build_city.gd`
- Test: `game/tests/integration/test_outdoor_air.gd` (add a dressing count)

- [ ] **Step 1: Write the failing test** `test_street_gardens_are_dressed`: instance `city.tscn`, count `World` sprites whose z lies between 4.4 and 9.1; assert at least 45.
- [ ] **Step 2: Run** it. Expected: FAIL.
- [ ] **Step 3: Replace the even row** of tufts and flowers at z 8.4 with seeded clumps (fixed seed) and add flower beds, gorse, rocks and pebbles. Nothing taller than a bush within 3 m of the street. Keep the lane, the shelter, the bench and the slipper clear.
- [ ] **Step 4: Rebuild** with `tools/prologue_maps.sh --force city` and run `tools/dev.sh`. Expected: PASS.
- [ ] **Step 5: Film the street** from Vic's angle and compare.

### Task 4: Check and hand over

- [ ] Run `tools/bench.sh --suite=world`. Expected: PASS, slowest view near 2.02 ms.
- [ ] Make one before-and-after sheet in `build/`, delete scratch files, and show Vic. Commit only when Vic says so.
