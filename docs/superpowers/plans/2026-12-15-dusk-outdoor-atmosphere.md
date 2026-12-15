# Outdoor atmosphere Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Moving air (particles and low mist) on the prologue street, the churchyard and the marsh, matching the harbour.

**Architecture:** Each map's builder already calls `build_harbour.gd` `_particles(d: Dictionary) -> GPUParticles3D`. Add emitters in each builder, under one `Air` node per map, using existing frames. Generated scenes are rebuilt by `tools/dev.sh` and `tools/prologue_maps.sh`.

**Tech Stack:** Godot 4.7.2, GDScript, the project's own test runner (`tools/test.sh`).

**Spec:** `docs/superpowers/specs/2026-12-15-dusk-outdoor-atmosphere-design.md`

## Global Constraints

- Crisp, not hazy: no FogVolume, no volumetric fog, no glow changes.
- Frames only from `game/art/world/fx` (dust, ember_a/b, leaf_0/1, mist_wisp, moth_0/1).
- Each map's total particle `amount` at or under the harbour's own total.
- Never hand-edit generated `.tscn` files.

## Review Focus

- Daylight (part 3 memory in the churchyard): moths and embers glow by energy; they must not read as sparks in daylight. Check the still.
- Dialogue: mist and leaves must not sit over the portraits or text for long. Check a dialogue still on each map.
- Performance: amounts bounded by the test below.
- Old saves and shots: only new nodes are added, so existing shot lists still run.

---

### Task 1: Budget test

**Files:**
- Test: `game/tests/integration/test_outdoor_air.gd`

- [ ] Write `test_each_outdoor_map_has_moving_air`: for `res://prologue/city.tscn`, `res://maps/churchyard.tscn`, `res://maps/marsh.tscn`, instantiate, find the `Air` node, assert it has at least 4 `GPUParticles3D` children.
- [ ] Write `test_air_stays_within_the_harbour_budget`: sum `amount` of every `GPUParticles3D` in each map; assert it is at most the sum in `res://maps/harbour.tscn`.
- [ ] Run `tools/test.sh --only=test_outdoor_air`; expect the first test to fail (no `Air` node).

### Task 2: Prologue street

**Files:** Modify `game/tools/draft/build_city.gd` (new `_air(root)` called at the end of `build`).

- [ ] Moths and dust at each of the five lamps (copy `HarbourLayout.LAMP_FX`, as `_build_fx` does).
- [ ] Steam: `mist_wisp` rising slowly (dir up, speed 0.1 to 0.2, energy about 0.35, fade) from the laundry yard (x -6.4, z -1.6) and Alder's door (x 15, z -0.6).
- [ ] Gutter mist: `mist_wisp`, flat billboard 2, low over the gutter at z 3.42 along the street.
- [ ] Leaves: `leaf_0/1` blowing along x.
- [ ] `tools/prologue_maps.sh --force city`, then the budget test.

### Task 3: Churchyard

**Files:** Modify `game/tools/build_chapel.gd` (churchyard builder; replace the two loose `HarbourLayout.FX` emitters with an `Air` node holding them plus the new ones).

- [ ] Low mist between the graves, leaves from both yews, embers rising from the three votives, moths at the gate lamp.
- [ ] Rebuild with `tools/dev.sh`; run the budget test.

### Task 4: Marsh

**Files:** Modify `game/tools/build_marsh.gd` (move `Haar` emitters under `Air`, add near-water mist and willow leaves).

- [ ] Rebuild, run the full suite and `tools/playthrough.sh`.

### Task 5: Look and show

- [ ] Before and after stills of each map at gameplay speed, one with dialogue up, plus part 3 in daylight. Tune amounts by eye.
- [ ] Short clip per map with `tools/shoot.sh`. Delete raw frames.
- [ ] Show Vic, then commit (with the spec and plan) only on Vic's OK.
