# Dusk 2.5D Look Test Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The harbour quay, inn, cottage and pier as a lit 2.5D scene, with
Rook walking freely and mature Wick following, at 60 fps. It is built for Vic
to judge in motion against the render, as a go or no-go.

**Architecture:**
- A generator script builds `maps/harbour.tscn` from a layout table:
  - boxes and wedges with world-space (triplanar) pixel textures
  - facade quads sized from their textures
  - Y-billboard `Sprite3D` props
  - lights, `WorldEnvironment` and fog volumes
- A `CharacterBody3D` walker drives Rook. A trail follower drives Wick.
- A camera rig follows at a fixed pitch.
- The 2D UI (title, menus) stays on the 320×180 canvas, scaled by whole
  numbers. The 3D renders at the window's real pixel size.

**Tech Stack:** Godot 4.7.2 (Forward+, Metal), GDScript, the existing headless
runner (`tests/run_tests.gd`), Python 3 + Pillow (venv) for the art checker.

**Spec:** `docs/superpowers/specs/2026-12-11-dusk-hd2d-design.md`. Milestones
2 and 3 (the slice rebuild, then speed tuning and the Mac build) get their own
plan after Vic's go.

## Global Constraints

- Pixel density: **32 texels per metre** on every world texture, facade, prop and sprite.
- World textures sample `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`. Sprites sample
  `TEXTURE_FILTER_NEAREST`. Textures import lossless: no VRAM compression,
  even when Godot detects 3D use.
- **60 fps** in normal play. Benchmark floor: average and 1% low ≥ 60 at
  native resolution on the dev Mac (M5 Max). The baseline is an M1 Pro MacBook Pro
  at 1080p. Verify it in milestone 3.
- Physics ticks 60 per second, physics interpolation on, vsync on.
- Camera: fixed pitch 30 to 35°, FOV 25 to 30°, no rotation.
- Movement: free 8-direction, normalised diagonals. Sprites face 4 ways (left mirrors right).
- **Wick is the mature form only** (`art/reference/wick/mature/`, `art/reference/wick/wick_v2.png`). Never the baby form.
- No procedural sprites in anything shown to Vic. Placeholder textures are
  allowed only until Sol's art lands, and only in the `placeholder/` folder.
- Game and brief text: no em or en dashes. Rook is gender-neutral.
- Follow the current [branch and commit rules](../../../AGENTS.md#code-and-git).

## Review Focus

1. **Texture import:** Godot re-imports textures it sees used in 3D with VRAM
   compression, which smears pixel art. Every world PNG must import lossless.
   Pinned in Task 1.
2. **Falling into the sea or getting stuck:** walking off the quay edge,
   into the pier posts, into a building corner, or at the pier's far end.
   The player should stop at a solid edge and never fall or jam. Pinned in Task 4.
3. **Pixel crawl as the camera moves:** nearest sampling without mipmaps
   shimmers at distance. Expect stable texels. Pinned by the material test
   (Task 2) and checked by eye on the 1920×1080 captures (Task 8).
4. **First-frame hitch:** shader compilation the first time fog or a light
   appears. Expect no spike after the first second. The benchmark counts
   every frame after a 1 s warm-up (Task 8).
5. **16:10 and Retina windows:** the 3D fills the scaled 16:9 area and the
   320×180 UI keeps square pixels at whole-number scale. Pinned by the display
   test (Task 1).

---

## File Structure

| Path | Responsibility |
| --- | --- |
| `game/project.godot` | Renderer, physics, vsync, import defaults |
| `game/world/world_scale.gd` | `WorldScale`: texel density constants, material and sprite factories |
| `game/world/walker.gd` | `Walker` (CharacterBody3D): input, acceleration, facing, sprite frames |
| `game/world/follower.gd` | `Follower`: trail-following companion (Wick) |
| `game/world/camera_rig.gd` | `CameraRig`: pitch, FOV, smoothing, limits, depth of field |
| `game/world/flicker_light.gd` | `FlickerLight` (OmniLight3D): lamp and flame flicker |
| `game/world/shaders/water.gdshader` | Night water with pixel-quantised wave normals |
| `game/world/harbour_layout.gd` | `HarbourLayout`: the block, facade, prop and light tables (data only) |
| `game/tools/build_harbour.gd` | Builds `maps/harbour.tscn` from `HarbourLayout` |
| `game/maps/harbour.tscn` | Generated. Do not hand-edit except for tuning trials |
| `game/art/world/{textures,facades,props,chars}/` | Native-size game art (Sol) |
| `game/art/world/placeholder/` | Temporary checker textures, deleted in Task 7 |
| `art/palette/` | Master palette, restored from history |
| `tools/art/check_world_art.py` | Size, palette and naming checks for `game/art/world` |
| `tools/capture.sh`, `tools/bench.sh` | 1920×1080 captures and the frame-time benchmark |
| `game/tests/unit/test_world_scale.gd`, `test_project_settings.gd` | Unit tests |
| `game/tests/integration/test_harbour3d.gd`, `test_walker.gd`, `test_follower.gd`, `test_camera_rig.gd` | Scene tests |

---

### Task 1: Project settings for 3D and the palette

**Files:**
- Modify: `game/project.godot`, `game/tests/unit/test_project_settings.gd`
- Create: `art/palette/master_palette.txt`, `.png` and `_x16.png`, restored with
  `git show bc4ca44~1:art/tiles/work/<file>`

**Interfaces:**
- Produces: project settings used by every later task.

- [ ] **Step 1: Write the failing tests in `test_project_settings.gd`**

Keep `test_input_actions` unchanged. Keep `test_display`'s existing 320×180,
`canvas_items` and `integer` assertions. Add:

```gdscript
func test_display_3d():
	T.eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	T.eq(ProjectSettings.get_setting("display/window/size/window_width_override"), 1920)
	T.eq(ProjectSettings.get_setting("display/window/size/window_height_override"), 1080)
	T.eq(ProjectSettings.get_setting("rendering/scaling_3d/scale"), 1.0)

func test_renderer_and_pacing():
	T.eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus")
	T.eq(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"), 60)
	T.eq(ProjectSettings.get_setting("physics/common/physics_interpolation"), true)
	T.eq(ProjectSettings.get_setting("display/window/vsync/vsync_mode"), 1)

func test_world_art_imports_lossless():
	# Every PNG under res://art/world has an .import with lossless mode and no 3D VRAM compression.
	for path in _pngs("res://art/world"):
		var cfg := ConfigFile.new()
		T.eq(cfg.load(path + ".import"), OK, path)
		T.eq(cfg.get_value("params", "compress/mode"), 0, path)
		T.eq(cfg.get_value("params", "detect_3d/compress_to"), 0, path)
		T.eq(cfg.get_value("params", "mipmaps/generate"), true, path)
```

`_pngs(dir) -> Array[String]` walks the directory recursively.

- [ ] **Step 2: Run and see them fail**

Run: `godot --headless --path game --script res://tests/run_tests.gd -- --only=test_project_settings`
Expected: FAIL on the window override (1280), physics interpolation (false)
and the missing `res://art/world`.

- [ ] **Step 3: Set the settings**

- Window override to 1920×1080.
- `physics/common/physics_interpolation=true`.
- Remove the two `2d/snap` lines.
- Add the import defaults:

```
[importer_defaults]
texture={
"compress/mode": 0,
"detect_3d/compress_to": 0,
"mipmaps/generate": true
}
```

Create `game/art/world/placeholder/checker_64.png`: a 64×64 two-tone checker,
32 px squares, in two palette slates. Restore the three palette files into
`art/palette/`.

`Options.apply` stays as is: x4 and x6 still mean 1280×720 and 1920×1080.

- [ ] **Step 4: Import and run**

Run: `godot --headless --path game --import && godot --headless --path game --script res://tests/run_tests.gd`
Expected: `PASS n / FAIL 0`.

- [ ] **Step 5: Commit** `Set up Forward+ 3D, 60 Hz interpolated physics and lossless imports`

---

### Task 2: WorldScale, the texel-density contract

**Files:**
- Create: `game/world/world_scale.gd`, `game/tests/unit/test_world_scale.gd`

**Interfaces:**
- Produces:
  - `class_name WorldScale`
  - `const TEXELS_PER_METRE := 32.0`
  - `static func px(n: float) -> float` (pixels to metres)
  - `static func block_material(tex: Texture2D, roughness := 0.85) -> StandardMaterial3D`
  - `static func facade_material(tex: Texture2D, glow: Texture2D = null) -> StandardMaterial3D`
  - `static func facade_size(tex: Texture2D) -> Vector2` (metres)
  - `static func sprite(tex: Texture2D) -> Sprite3D`

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_px():
	T.eq(WorldScale.px(32), 1.0)
	T.eq(WorldScale.px(56), 1.75)

func test_block_material_is_world_triplanar_at_density():
	var tex := load("res://art/world/placeholder/checker_64.png")
	var m := WorldScale.block_material(tex)
	T.ok(m.uv1_triplanar and m.uv1_world_triplanar)
	T.eq(m.uv1_scale, Vector3(0.5, 0.5, 0.5))  # 64 px repeats every 2 m
	T.eq(m.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
	T.eq(m.roughness, 0.85)

func test_facade_size_and_glow():
	var tex := load("res://art/world/placeholder/checker_64.png")
	T.eq(WorldScale.facade_size(tex), Vector2(2, 2))
	var m := WorldScale.facade_material(tex, tex)
	T.ok(m.emission_enabled)
	T.eq(m.emission_texture, tex)
	T.eq(m.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
	T.eq(m.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)

func test_sprite_setup():
	var s := WorldScale.sprite(load("res://art/world/placeholder/checker_64.png"))
	T.eq(s.pixel_size, 1.0 / 32.0)
	T.eq(s.billboard, BaseMaterial3D.BILLBOARD_FIXED_Y)
	T.ok(s.shaded)
	T.eq(s.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	T.eq(s.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	T.eq(s.offset.y, 32.0)  # feet at the node origin: offset = texture height / 2
	s.free()
```

- [ ] **Step 2: Run and see them fail**

Run: `... -- --only=test_world_scale`
Expected: FAIL, `WorldScale` not found.

- [ ] **Step 3: Implement `world_scale.gd`**

- The triplanar scale is `TEXELS_PER_METRE / tex.get_width()` on all three axes.
- `facade_material` sets emission energy 1.0 when a glow texture is given.
- `sprite` sets `cast_shadow = SHADOW_CASTING_SETTING_ON` and
  `offset = Vector2(0, tex.get_height() / 2.0)`.

- [ ] **Step 4: Run and see them pass**

Run: `... -- --only=test_world_scale`
Expected: PASS.

- [ ] **Step 5: Commit** `Add WorldScale texel-density contract`

---

### Task 3: Harbour layout and builder

**Files:**
- Create: `game/world/harbour_layout.gd`, `game/tools/build_harbour.gd`,
  `game/world/flicker_light.gd`, generated `game/maps/harbour.tscn`,
  `game/tests/integration/test_harbour3d.gd`

**Interfaces:**
- Consumes: `WorldScale` (Task 2).
- Produces:
  - `harbour.tscn`, root `Node3D` named `Harbour`
  - children: `World` (geometry, static bodies), `Props`, `Lights`,
    `Environment` (`WorldEnvironment`), `Fog`, `Spawn` (`Marker3D` at (0, 0, 1))
  - `class_name FlickerLight extends OmniLight3D` with `@export var flicker := 0.0`
    and `@export var base_energy := 1.0`
  - geometry node names under `World`: `QuaySlab`, `QuayWet` (the strip
    z 0..2.6), `QuayWall`, `Water`, `PierDeck`, `Inn`, `Cottage`, `Hill*`, `Steps*`
  - `HarbourLayout.QUAY_TOP_Y := 0.0`, `QUAY_EDGE_Z := 2.6`, `PIER_X := Vector2(3.0, 5.0)`, `PIER_END_Z := 14.0`

Coordinates: x is east, z is toward the camera, y is up, and the quay top is
y = 0. Starting layout, from the render; tune by eye in Task 8:

| Piece | Box (min to max, metres) | Material |
| --- | --- | --- |
| Quay slab | x -16..16, y -0.2..0, z -4..2.6 | cobbles (wet strip z 0..2.6) |
| Quay wall | x -16..16, y -2.4..-0.2, z 2.2..2.6 | quay_wall |
| Water | plane y -1.6, x -40..40, z 2.6..30 | water shader (Task 6) |
| Pier deck | x 3..5, y -0.25..-0.05, z 2.6..14 | planks |
| Pier posts | 0.25 m square, every 2.5 m on both sides, y -3..0.6 | planks |
| Inn | x -14..-4, y 0..6, z -8..-4, wedge roof y 6..9 | plaster_wall, slate_roof, inn facades |
| Cottage | x 5..12, y 0..4.5, z -8..-4.5, wedge roof y 4.5..7 | stone_wall, slate_roof, cottage facades |
| Hill | grass and rock blocks rising from z -4 to z -16, y 0 to 4 | grass, rock |
| Path steps | x -1.5..1.5, 0.25 m risers from z -4 up the hill | steps |

Colliders:
- every building, slab and hill block
- an invisible wall along `QUAY_EDGE_Z`, except across the pier mouth
- invisible walls along the pier sides and its far end
- world bounds at x ±16

Lights:
- one per inn and cottage window (warm, about 0.8, no shadow)
- 2 lamp posts (warm 1.4, shadows on)
- Tobias's lantern spot, left for milestone 2

Environment:
- black-blue background
- ambient light blue, energy 0.25
- tonemap AgX
- glow on
- volumetric fog on (density 0.02, blue albedo)
- screen-space reflections on
- 2 `FogVolume` banks at the far left and right

Until Sol's art lands, every material uses `placeholder/checker_64.png`, and
facades use a placeholder sized to the spec's facade dimensions (Task 7 table).

- [ ] **Step 1: Write the failing tests**

```gdscript
func _scene() -> Node3D:
	var h: Node3D = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	return h

func test_loads_with_parts():
	var h := _scene()
	for n in ["World", "Props", "Lights", "Environment", "Fog", "Spawn"]:
		T.ok(h.has_node(n), n)
	T.eq(h.get_node("Spawn").position, Vector3(0, 0, 1))
	h.free()

func test_every_block_material_is_at_density():
	var h := _scene()
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		if m is StandardMaterial3D and m.uv1_triplanar:
			T.eq(m.uv1_scale.x * m.albedo_texture.get_width(), 32.0, mi.name)
	h.free()

func test_environment_features():
	var e: Environment = _scene().get_node("Environment").environment
	T.ok(e.volumetric_fog_enabled and e.glow_enabled and e.ssr_enabled)
	T.eq(e.tonemap_mode, Environment.TONE_MAPPER_AGX)

func test_shadow_light_budget():
	# Perf budget: at most 4 shadow-casting lights in the harbour.
	var h := _scene()
	var n := 0
	for l in h.find_children("*", "Light3D", true, false):
		n += int(l.shadow_enabled)
	T.ok(n <= 4, "shadow lights %d" % n)
	h.free()

func test_sprites_use_world_scale():
	var h := _scene()
	for s in h.find_children("*", "Sprite3D", true, false):
		T.eq(s.pixel_size, 1.0 / 32.0, s.name)
	h.free()
```

Free the scene from `test_environment_features` too.

- [ ] **Step 2: Run and see them fail**

Run: `... -- --only=test_harbour3d`
Expected: FAIL, `harbour.tscn` missing.

- [ ] **Step 3: Implement**

- `HarbourLayout` holds the tables above as constant arrays of dictionaries
  (`{name, min, max, material}` for blocks, `{name, tex, pos, facing}` for
  facades, `{name, tex, pos}` for props, `{name, pos, color, energy, radius,
  shadow, flicker}` for lights). It has no logic.
- `build_harbour.gd` (an `extends SceneTree` tool):
  - builds nodes from the tables with `WorldScale`
  - sets every node's owner
  - packs and saves `res://maps/harbour.tscn`
  - prints `harbour.tscn: OK`
- Wedge roofs use `PrismMesh`.
- `FlickerLight._process` sets
  `light_energy = base_energy * (1 + flicker * (noise sampled at time))`,
  using one `FastNoiseLite` per light.

- [ ] **Step 4: Build, then run**

Run: `godot --headless --path game --script res://tools/build_harbour.gd && godot --headless --path game --script res://tests/run_tests.gd -- --only=test_harbour3d`
Expected: `harbour.tscn: OK`, then PASS.

- [ ] **Step 5: Commit** `Generate the 3D harbour from a layout table`

---

### Task 4: Walker (Rook)

**Files:**
- Create: `game/world/walker.gd`, `game/tests/integration/test_walker.gd`
- Modify: `game/tools/build_harbour.gd`, so it instances a `Walker` named
  `Rook` at `Spawn`, with a capsule collider (radius 0.3, height 1.6)

**Interfaces:**
- Consumes: `WorldScale.sprite`, `HarbourLayout` constants.
- Produces:
  - `class_name Walker extends CharacterBody3D`
  - `@export var walk_speed := 3.2`, `run_speed := 5.6`, `accel := 28.0`, `decel := 36.0`
  - `@export var frames_dir := ""` (for example `res://art/world/chars/rook`)
  - `var facing := "down"` (one of `down`, `up`, `left`, `right`)
  - `var input_override = null` (a `Vector2` replaces keyboard input when not
    null; tests and dev walks use it)
  - `var running := false`
  - `signal moved(pos: Vector3)`, emitted each physics tick it moves
  - Frames load from `<frames_dir>/<idle|walk>_<down|up|right>_<n>.png`.
    `left` uses the `right` frames flipped. Walk frames step at 10 fps.
  - Debug `--dev-walk=<steps>`, for example `R40,D20,U10`: direction letter
    plus physics ticks. Read in `_ready` only when `OS.is_debug_build()`.

- [ ] **Step 1: Write the failing tests** (each instances `harbour.tscn` and
  gets `h.get_node("Rook")`; `_ticks(n)` awaits n physics frames)

```gdscript
func test_walks_right_at_speed():
	# start at spawn, input (1,0) for 60 ticks: moved 2.6 to 3.3 m in x, facing right
func test_diagonal_not_faster():
	# input (1,1) for 60 ticks: horizontal speed <= walk_speed + 0.01
func test_run_is_faster():
	# running = true, 60 ticks right: moved >= 4.5 m
func test_stops_at_quay_edge():
	# from (-8,0,1), input (0,1) for 120 ticks: z <= QUAY_EDGE_Z, y within 0.05 of 0
func test_can_walk_to_pier_end():
	# from spawn: right to x 4.0, then down 300 ticks: z >= PIER_END_Z - 1.0, y > -0.3
func test_blocked_by_inn():
	# from (-9,0,-3), input (0,-1) for 120 ticks: z >= -4.0 - 0.35
func test_facing_follows_dominant_axis():
	# input (0.3,-1): facing "up"; input (-1,0.2): facing "left"
```

Write each as full GDScript with `T.ok` and `T.eq`, using the numbers in the
comments. Set `input_override` before awaiting, and free the scene at the end.

- [ ] **Step 2: Run and see them fail**

Run: `... -- --only=test_walker`
Expected: FAIL, no node `Rook`.

- [ ] **Step 3: Implement `walker.gd` and the builder change**

- Keyboard input is `Input.get_vector("move_left", "move_right", "move_up", "move_down")`, normalised.
- Velocity moves toward the target with `move_toward` at `accel` or `decel`.
- Facing changes only when input length > 0.2, by the dominant axis.
- Missing frame files fall back to `placeholder/checker_64.png`. Rook's
  placeholder sprite is used until Task 7.

- [ ] **Step 4: Rebuild and run**

Run: `godot --headless --path game --script res://tools/build_harbour.gd && godot --headless --path game --script res://tests/run_tests.gd -- --only=test_walker`
Expected: PASS.

- [ ] **Step 5: Commit** `Add free-moving Walker for Rook`

---

### Task 5: Follower (Wick), flame light and camera rig

**Files:**
- Create: `game/world/follower.gd`, `game/world/camera_rig.gd`,
  `game/tests/integration/test_follower.gd`, `game/tests/integration/test_camera_rig.gd`
- Modify: `game/tools/build_harbour.gd`, which adds:
  - `Wick` (Follower) at Spawn + (-1, 0, 0), with a child `FlickerLight`
    named `Flame` (warm orange, energy 0.6, radius 2.5, flicker 0.25, no shadow)
  - `CameraRig` targeting `Rook`

**Interfaces:**
- Consumes: `Walker` (Task 4).
- Produces:
  - `class_name Follower extends CharacterBody3D`, with
    `@export var target_path: NodePath`, `follow_distance := 1.1`, `frames_dir := ""`
    and `var facing`. It reuses Walker's frame naming.
  - `class_name CameraRig extends Node3D`, with
    `@export var target_path: NodePath`, `pitch_deg := 32.0`, `fov := 28.0`,
    `distance := 22.0`, `smoothing := 6.0`, `limits_x := Vector2(-10, 10)`,
    and a child `Camera3D` named `Camera`.
  - The camera's `CameraAttributesPractical` has:
    - far blur on: distance = `distance + 8`, transition 10
    - near blur on: distance = `distance - 10`, transition 4
    - amount 0.06

Follower algorithm, the one non-obvious piece:
- Record the target's position in a trail whenever it moves more than 0.05 m.
  Keep at most 200 points.
- Each tick, find the trail point whose path length back from the target
  exceeds `follow_distance`, and steer toward it at up to the target's speed.
- Stop when within 0.05 m of that point.
- Face by velocity, as the Walker does. Moving `Flame` to the tail by facing
  is a Task 7 tuning detail.

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_follower.gd
func test_trails_behind():
	# Rook input (1,0) for 90 ticks, then 30 ticks with no input: distance Wick to Rook in 0.8..1.5
func test_follows_round_a_corner():
	# right 60 ticks, then down 60, then 30 still: Wick z > spawn z + 0.5 (it took the corner)
func test_flame_light_exists():
	# Wick has a FlickerLight child "Flame" with shadow_enabled == false

# test_camera_rig.gd
func test_framing():
	# Camera rotation.x within deg_to_rad(-35..-30), fov 25..30
func test_follows_and_clamps():
	# Rook moves to x 14 over time: rig x converges to limits_x.y (10) within 0.1 after 180 ticks
func test_dof_enabled():
	# camera attributes are CameraAttributesPractical with far and near blur enabled
```

Write them as full GDScript with these numbers.

- [ ] **Step 2: Run and see them fail**

Run: `... -- --only=test_follower` and `--only=test_camera_rig`
Expected: FAIL.

- [ ] **Step 3: Implement**

The camera rig smooths in `_physics_process` with
`lerp(pos, goal, 1 - exp(-smoothing * delta))`. Its goal is the target's x,
clamped to the limits, and the target's z. Physics interpolation handles
in-between frames.

- [ ] **Step 4: Rebuild and run all tests**

Run: build, then the full suite.
Expected: `FAIL 0`.

- [ ] **Step 5: Commit** `Add Wick follower with flame light and fixed-pitch camera rig`

---

### Task 6: Water and wet stone

**Files:**
- Create: `game/world/shaders/water.gdshader`
- Modify: `game/tools/build_harbour.gd` (the water material; wet cobble roughness 0.3, dry 0.85),
  `game/tests/integration/test_harbour3d.gd`

**Interfaces:**
- Produces: `water.gdshader` uniforms:
  - `albedo : source_color`
  - `roughness = 0.08`
  - `wave_speed = 0.35`
  - `texel_density = 32.0`
  - `normal_a`, `normal_b : hint_normal` (two `NoiseTexture2D` normal maps, seamless)

- [ ] **Step 1: Write the failing test**

```gdscript
func test_water_and_wet_stone():
	var h := _scene()
	var water: MeshInstance3D = h.get_node("World/Water")
	var m := water.get_active_material(0) as ShaderMaterial
	T.ok(m != null and m.shader.resource_path.ends_with("water.gdshader"))
	T.eq(m.get_shader_parameter("texel_density"), 32.0)
	var wet: MeshInstance3D = h.get_node("World/QuayWet")
	T.eq(wet.get_active_material(0).roughness, 0.3)
	h.free()
```

- [ ] **Step 2: Run and see it fail**

Run: `... -- --only=test_water_and_wet_stone`
Expected: FAIL.

- [ ] **Step 3: Implement the shader**

- A spatial shader with a dark blue-black albedo.
- Normals blend two scrolling noise maps, sampled at UVs snapped to the
  texel grid, `floor(world_xz * texel_density) / texel_density`, so glints read as pixels.
- Low roughness, so screen-space reflections and specular pick up lamps and windows.
- World xz comes from `(MODEL_MATRIX * vec4(VERTEX, 1)).xz` in `vertex()`, passed as a varying.

- [ ] **Step 4: Rebuild, run the suite, capture**

Run: build, the suite, then `tools/capture.sh water 60 /tmp/dusk3d` (Task 8's script;
until then, call `godot --path game --write-movie ... --resolution 1920x1080` directly).
Expected:
- `FAIL 0`
- frames where the lamp columns on the water break into pixel glints and shimmer

- [ ] **Step 5: Commit** `Add pixel-glint night water and wet cobbles`

---

### Task 7: Sol's art (parallel art track, then integrated)

Sol works from the start of the plan, alongside Tasks 1 to 6. Claude
integrates when each batch lands.

**Files:**
- Create: `tools/art/check_world_art.py`, written by Claude before Sol starts
  (Step 1). PNGs land under `game/art/world/` (Sol), with working files and
  4× sheets under `art/world/`.
- Modify: `game/world/harbour_layout.gd` (texture names), delete `game/art/world/placeholder/`.

**Interfaces:**
- Consumes: the folder and naming contract below, which the checker enforces.
- Produces: final art paths that `HarbourLayout` references.

**Art contract (exact sizes, 32 texels per metre, master palette, transparent background):**

| Folder | Files |
| --- | --- |
| `textures/` (64×64, tileable) | `cobbles`, `cobbles_wet`, `quay_wall`, `steps`, `planks`, `grass`, `rock`, `slate_roof`, `plaster_wall`, `stone_wall` |
| `facades/` | `inn_front` 320×192 + `inn_front_glow`, `inn_side` 128×192 + `inn_side_glow`, `cottage_front` 224×144 + `cottage_front_glow`, `cottage_side` 112×144 |
| `props/` (feet on the bottom row) | `barrel` 32×32, `barrels` 64×40, `crates` 64×48, `net` 48×40, `inn_sign` 48×80, `lamp_post` 24×112, `bollard` 16×24, `boat` 112×48, `fence` 64×32, `rock_small` 32×24, `bush` 48×32 |
| `chars/rook/` (64×64 canvas, feet at row 60, figure about 56 px) | `idle_{down,up,right}_0`, `walk_{down,up,right}_{0..3}` |
| `chars/wick/` (48×48 canvas, feet at row 44, mature form about 36 px) | `idle_{down,up,right}_0`, `walk_{down,up,right}_{0..3}` |

Glow layers are black except the lit window panes and lamps.

The inn front is the render's Drowned Lantern. The cottage is Ada's: boarded,
with police tape. Rook is from the approved sheet (`art/rook/portraits`, the
old overworld at history `bc4ca44~1`). Wick is the mature hound only, from
`art/reference/wick/mature/` and `wick_v2.png`.

- [ ] **Step 1: Write `check_world_art.py`, test it, commit**

The checker:
- takes `--root game/art/world --palette art/palette/master_palette.txt`
- prints one line per violation (wrong size, colour outside the palette at
  alpha > 0, missing file from the contract) and exits 1 on any
- skips `placeholder/`

Test it on a temporary folder with one good and one off-palette PNG.
Expected: exit 1 naming only the bad file. Then commit
`Add world art checker and contract`.

- [ ] **Step 2: Brief Sol** with the contract table, the references, the
  texel rule, "no dashes", and "mature Wick only". Batches:
  - A: textures and facades
  - B: props
  - C: Rook and Wick

  Sol runs the checker before handing back.

- [ ] **Step 3: For each batch, check and integrate**

Run: `.../venv/bin/python -I tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt`
Expected: exit 0.

Then point `HarbourLayout` at the new files, rebuild, and run the suite.
Expected: `FAIL 0`.

- [ ] **Step 4: Remove placeholders**

Delete `game/art/world/placeholder/`. Change the Task 1 to 4 tests that loaded
`checker_64.png` to use `textures/cobbles.png`. Rebuild and run.
Expected: `FAIL 0`.

- [ ] **Step 5: Commit** `Integrate Sol's harbour kit, props, Rook and mature Wick`

---

### Task 8: Benchmark, captures and the look pass

**Files:**
- Create: `tools/bench.sh`, `game/world/bench.gd` (debug-only autostart via `--dev-bench`)
- Modify: `tools/capture.sh` (1920×1080, 60 fps, dev args passed through),
  `game/ui/title_screen.gd` (any `--dev-` flag skips straight to `maps/harbour.tscn`; already the behaviour, confirm)

**Interfaces:**
- Consumes: Walker `--dev-walk` (Task 4).
- Produces:
  - `tools/bench.sh [resolution]`, default `native`. It runs the game windowed
    or fullscreen with `--dev-bench`.
  - `bench.gd` does the following:
    - sets vsync off
    - walks the route `R120,D200,U200,L300,R180`
    - records `delta` for every frame after the first 60
    - prints `BENCH avg_fps=<n> low1_fps=<n> frames=<n>`
    - quits

  The 1% low is the fps at the 99th-percentile frame time.

- [ ] **Step 1: Write and run the bench**

Run: `tools/bench.sh native` on the dev Mac.
Expected: `BENCH avg_fps>=60 low1_fps>=60`, at true native fullscreen
(3024×1964 shows as 2880×1620 inside the 16:9 integer area).

- [ ] **Step 2: If below 60, tune in this order and rerun**

1. Volumetric fog quality.
2. Screen-space reflection steps.
3. Shadow-casting light count.
4. Depth-of-field quality.

Ledger each change. Expected: the floor is met. Leave
`rendering/scaling_3d/scale` at 1.0.

- [ ] **Step 3: Capture and score**

Run: `tools/capture.sh look 240 /tmp/dusk3d --dev-walk=R120,D200,U200` at 1920×1080.

Compare frames at the same framing as the render, side by side, and score:
- window glow
- wet-stone light pools
- water glints
- fog
- depth blur
- pixel crispness, with no crawl in motion
- character scale against the buildings

Tune layout, lights and environment values in `HarbourLayout` and
`build_harbour.gd` until each scores close to the render. Note any gaps that
need art.

- [ ] **Step 4: Full suite and commit**

Run: the full suite.
Expected: `FAIL 0`.

Commit `Look pass: harbour tuned against the render, 60 fps bench`.

- [ ] **Step 5: Show Vic.** Send:
  - a short 1920×1080 clip (frames to mp4 with `ffmpeg` if present, or a frame strip)
  - a side-by-side with the render
  - the bench numbers

  Ask for go or no-go. Stop here. Milestone 2 waits on that answer.
