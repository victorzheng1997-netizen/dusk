class_name Littermates
extends Node3D
## Five littermates for Scene 1 (The five o'clock feed) in Ada's kitchen.
## Each sibling keeps its own coat through every pose and turn.
## No colliders or prompts. Calling land() finishes a skipped movement.

signal gathered
signal scattered

const COUNT := 5
const PUP_DIR := "res://art/world/chars/litter_%d"
const SHADOW_TEX := preload("res://art/world/fx/shadow_small.png")
const FOOT_PX := 8
## One painted candle texel per sibling, in movement profile order.
const FLAME_TEXELS := {
	"idle_down_0": [Vector2(16, 36), Vector2(17, 37), Vector2(16, 34), Vector2(18, 36), Vector2(16, 40)],
	"idle_right_0": [Vector2(12, 27), Vector2(15, 26), Vector2(17, 24), Vector2(16, 24), Vector2(14, 29)],
	"paw": [Vector2(13, 34), Vector2(13, 34), Vector2(14, 35), Vector2(13, 35), Vector2(13, 34)],
	"peek": [Vector2(17, 38), Vector2(17, 39), Vector2(17, 36), Vector2(18, 38), Vector2(17, 38)],
	"held": [Vector2(13, 36), Vector2(13, 36), Vector2(14, 37), Vector2(14, 37), Vector2(13, 36)],
	"sleep": [Vector2(8, 43), Vector2(8, 43), Vector2(14, 46), Vector2(10, 44), Vector2(9, 44)],
}
const FRAME_FILES := {
	"idle_down_0": "idle_down_0.png",
	"idle_right_0": "idle_right_0.png",
	"paw": "pose_paw.png",
	"peek": "pose_peek.png",
	"held": "pose_held.png",
	"sleep": "pose_sleep.png",
}

## Kitchen stairs geometry from game/tools/build_interior.gd and prologue.gd.
const STAIR_FOOT := Vector3(5.0, 0.263, 0.31)
const STAIR_STEP := Vector3(0.0, 0.23, -0.32)
const STAIR_EXIT_TREAD := 5

## Default gather cluster matching the open kitchen centre in draft.gd.
const DEFAULT_ANCHOR := Vector3(0.18, 0.0, -0.35)
const DEFAULT_SPOTS: Array[Vector3] = [
	Vector3(-0.55, 0.0, -0.50),
	Vector3(0.15, 0.0, -0.82),
	Vector3(0.85, 0.0, -0.55),
	Vector3(-0.20, 0.0, 0.12),
	Vector3(0.62, 0.0, 0.05),
]
## Default exit aim at the foot of the stairs (matches draft.gd's stair side).
const DEFAULT_EXIT := Vector3(5.0, 0.0, 0.72)

## Kitchen solid footprints (x_min, z_min, x_max, z_max) from build_cottage.gd,
## expanded for puppy clearance when callers pass a custom gather anchor.
const ROOM_BOUNDS := Rect2(-6.1, -2.5, 12.2, 5.4)
const OBSTACLES: Array[Rect2] = [
	Rect2(-6.54, -3.91, 3.08, 1.46),  # Hutch
	Rect2(-3.49, -3.64, 3.08, 1.66),  # Desk
	Rect2(1.20, -3.66, 1.86, 1.80),   # Armchair
	Rect2(3.62, -3.88, 3.48, 4.62),   # Stairs flight
	Rect2(-6.11, -0.01, 3.14, 2.04),  # Kitchen table (Wick hides under here)
]

## Five distinct kitchen entrances: east wall, front door mat, down the stairs,
## north coat wall and south-east corner. Total entrance finishes in ~2.08 s.
const PROFILES := [
	{
		"waypoints": [Vector3(6.20, 0.0, 1.40), Vector3(2.85, 0.0, 0.45)],
		"delay": 0.00,
		"run_time": 0.92,
		"skid_offset": Vector3(-0.42, 0.0, -0.10),
		"skid_time": 0.26,
		"recover_time": 0.20,
		"hop_px": 4.0,
		"hop_hz": 4.2,
		"settle_frame": "paw",
		"settle_left": true,
		"fidget_frame": "idle_right_0",
		"fidget_hop": 2.0,
		"fidget_rest": 1.6,
		"scatter_delay": 0.00,
		"scatter_mid_z": 0.68,
	},
	{
		"waypoints": [Vector3(0.32, 0.0, 3.18), Vector3(-0.60, 0.0, 1.25)],
		"delay": 0.14,
		"run_time": 0.88,
		"skid_offset": Vector3(0.14, 0.0, -0.34),
		"skid_time": 0.24,
		"recover_time": 0.18,
		"hop_px": 3.0,
		"hop_hz": 4.8,
		"settle_frame": "idle_down_0",
		"settle_left": false,
		"fidget_frame": "peek",
		"fidget_hop": 1.0,
		"fidget_rest": 2.4,
		"scatter_delay": 0.09,
		"scatter_mid_z": 0.92,
	},
	{
		"waypoints": [
			Vector3(4.85, 0.953, -0.65),
			Vector3(4.90, 0.263, 0.31),
			Vector3(4.25, 0.0, 0.78),
			Vector3(2.40, 0.0, -0.15),
		],
		"delay": 0.24,
		"run_time": 1.12,
		"skid_offset": Vector3(-0.36, 0.0, -0.14),
		"skid_time": 0.28,
		"recover_time": 0.22,
		"hop_px": 5.0,
		"hop_hz": 4.5,
		"settle_frame": "peek",
		"settle_left": true,
		"fidget_frame": "paw",
		"fidget_hop": 2.0,
		"fidget_rest": 1.9,
		"scatter_delay": 0.17,
		"scatter_mid_z": 0.78,
	},
	{
		"waypoints": [Vector3(0.25, 0.0, -2.90), Vector3(-0.95, 0.0, -1.45)],
		"delay": 0.36,
		"run_time": 0.84,
		"skid_offset": Vector3(0.22, 0.0, 0.34),
		"skid_time": 0.24,
		"recover_time": 0.20,
		"hop_px": 3.0,
		"hop_hz": 5.0,
		"settle_frame": "idle_right_0",
		"settle_left": true,
		"fidget_frame": "paw",
		"fidget_hop": 2.0,
		"fidget_rest": 2.9,
		"scatter_delay": 0.26,
		"scatter_mid_z": 1.18,
	},
	{
		"waypoints": [
			Vector3(5.60, 0.0, 2.40),
			Vector3(3.10, 0.0, 1.75),
			Vector3(1.55, 0.0, 0.72),
		],
		"delay": 0.50,
		"run_time": 1.04,
		"skid_offset": Vector3(-0.46, 0.0, -0.26),
		"skid_time": 0.32,
		"recover_time": 0.22,
		"hop_px": 4.0,
		"hop_hz": 4.0,
		"settle_frame": "paw",
		"settle_left": true,
		"fidget_frame": "peek",
		"fidget_hop": 2.0,
		"fidget_rest": 2.2,
		"scatter_delay": 0.36,
		"scatter_mid_z": 1.38,
	},
]

const SCATTER_FAN: Array[Vector3] = [
	Vector3(-0.55, 0.0, -0.35),
	Vector3(0.10, 0.0, -0.50),
	Vector3(0.55, 0.0, -0.15),
	Vector3(-0.30, 0.0, 0.40),
	Vector3(0.40, 0.0, 0.35),
]
const FIDGET_DURATION := 0.26
const PAW_COOLDOWN := 0.14

## The five spawned Sprite3D nodes (Litter0..Litter4). Empty before spawn() or
## after cleanup().
var pups: Array[Sprite3D] = []
## Current lifecycle state: "idle", "entering", "gathered", "scattering", "scattered".
var state := "idle"
## Optional `func(cue: String)` callback for paw foley. Auto-discovers HarbourSound if unset.
var sound_callback: Callable
## Adds a subtle tail-candle OmniLight3D to each puppy (matches draft.gd).
var enable_lights := true
## Gentle staggered idle hops and glances while gathered.
var idle_fidgets := true

var _tracks: Array[Dictionary] = []
var _tex_cache := {}
var _elapsed := 0.0
var _paw_clock := 0.0
var _last_paw := -1.0
var _landing := false
var _hide_on_scatter := true


func _ready() -> void:
	set_physics_process(true)


func _exit_tree() -> void:
	_stop_motion()


func _physics_process(delta: float) -> void:
	step(delta)


## Spawns the five siblings hidden at their starting marks.
## Safe to call multiple times; returns the existing array if already spawned.
func spawn() -> Array[Sprite3D]:
	if pups.size() == COUNT and _all_valid():
		return pups
	cleanup()
	for i in COUNT:
		var dir := PUP_DIR % i
		var start: Vector3 = PROFILES[i]["waypoints"][0]
		var s := _make_pup(i, dir, start)
		s.hide()
		pups.append(s)
		_tracks.append(_default_track(i))
	state = "idle"
	return pups


## Calls all five littermates into the kitchen on staggered, curved paths with
## floorboards skids and corrective settle hops.
## Pass `Vector3.INF` (default) to match draft.gd's kitchen centre cluster, or a
## world position (such as Rook's feet) to gather safely around that point.
func call_in(anchor := Vector3.INF) -> void:
	spawn()
	_stop_motion()
	_elapsed = 0.0
	var spots := _resolve_gather_spots(anchor)
	var custom := anchor.is_finite()
	var look_at := Vector3(anchor.x, 0.0, anchor.z) if custom else Vector3(-2.35, 0.0, 0.9)
	for i in COUNT:
		var prof: Dictionary = PROFILES[i]
		var spot: Vector3 = spots[i]
		var route: Array[Vector3] = []
		for wp: Vector3 in prof["waypoints"]:
			route.append(wp)
		if custom and route.size() >= 2:
			# Bend the final approach waypoint cleanly toward the custom anchor.
			var mid := route[route.size() - 2].lerp(spot, 0.55)
			route[route.size() - 1] = _safe_floor(Vector3(mid.x, 0.0, mid.z))
		route.append(spot)
		var skid_offset: Vector3 = prof["skid_offset"]
		if custom:
			var prev: Vector3 = route[route.size() - 2]
			var flat := Vector3(spot.x - prev.x, 0.0, spot.z - prev.z)
			var dir := flat.normalized() if flat.length() > 0.05 else Vector3.LEFT
			var peak := _safe_floor(spot + dir * skid_offset.length())
			skid_offset = peak - spot
		var settle_frame: String = prof["settle_frame"]
		var settle_left: bool = prof["settle_left"]
		if custom and settle_frame != "idle_down_0":
			settle_left = look_at.x < spot.x
		var track := _default_track(i)
		track["route"] = route
		track["lengths"] = _segment_lengths(route)
		track["spot"] = spot
		track["skid_offset"] = skid_offset
		track["delay"] = float(prof["delay"])
		track["run_time"] = float(prof["run_time"])
		track["skid_time"] = float(prof["skid_time"])
		track["recover_time"] = float(prof["recover_time"])
		track["hop_px"] = float(prof["hop_px"])
		track["hop_hz"] = float(prof["hop_hz"])
		track["settle_frame"] = settle_frame
		track["settle_left"] = settle_left
		track["started"] = false
		track["skidded"] = false
		track["finished"] = false
		track["feet"] = route[0]
		track["lift_px"] = 0.0
		_tracks[i] = track
		var p := pups[i]
		p.hide()
		_set_frame(p, "idle_right_0", route[1].x < route[0].x)
		_place(p, route[0], 0.0)
		p.reset_physics_interpolation()
	state = "entering"
	_update_entering()


## Sends all five littermates out on distinct staggered routes.
## Default (`exit_target == Vector3.INF`) sends them to the foot of the stairs
## and up the kitchen treads, hiding cleanly as each puppy crests out of frame.
func scatter(exit_target := Vector3.INF, hide_on_arrive := true) -> void:
	if pups.is_empty() or not _all_valid():
		state = "scattered"
		scattered.emit()
		return
	_stop_motion()
	_elapsed = 0.0
	_hide_on_scatter = hide_on_arrive
	var use_stairs := not exit_target.is_finite()
	for i in COUNT:
		var prof: Dictionary = PROFILES[i]
		var p := pups[i]
		var track := _tracks[i]
		var start_feet: Vector3 = track["feet"]
		if not p.visible:
			if hide_on_arrive:
				track["route"] = [start_feet]
				track["lengths"] = [0.0]
				track["delay"] = 0.0
				track["run_time"] = 0.0
				track["started"] = true
				track["finished"] = true
				track["exit_feet"] = start_feet
				p.hide()
				continue
			start_feet = track["spot"]
			p.show()
		var route: Array[Vector3] = [start_feet]
		if use_stairs:
			var stair_x := 4.76 + float(i % 3) * 0.22
			# Keep the approach south of the stairs bannister (z > 0.44) before
			# turning north onto the bottom tread.
			var mid_x := minf(3.35, maxf(start_feet.x + 0.8, lerpf(start_feet.x, 3.35, 0.75)))
			var mid := _safe_floor(Vector3(mid_x, 0.0, float(prof["scatter_mid_z"])))
			var foot := Vector3(stair_x, 0.0, 0.82 + float(i % 2) * 0.16)
			var tread_0 := STAIR_FOOT + Vector3(stair_x - STAIR_FOOT.x, 0.0, 0.0)
			var tread_top := tread_0 + STAIR_STEP * STAIR_EXIT_TREAD
			route.append(mid)
			route.append(foot)
			route.append(tread_0)
			route.append(tread_top)
		else:
			var goal := _safe_floor(Vector3(exit_target.x, 0.0, exit_target.z) + SCATTER_FAN[i])
			var mid := start_feet.lerp(goal, 0.5) + Vector3(0.0, 0.0, (float(i) - 2.0) * 0.22)
			route.append(_safe_floor(Vector3(mid.x, 0.0, mid.z)))
			route.append(goal)
		var lengths := _segment_lengths(route)
		var dist: float = lengths[lengths.size() - 1]
		track["route"] = route
		track["lengths"] = lengths
		track["exit_feet"] = route[route.size() - 1]
		track["delay"] = float(prof["scatter_delay"])
		track["run_time"] = clampf(dist / 5.4, 0.45, 1.25)
		track["hop_px"] = float(prof["hop_px"])
		track["hop_hz"] = float(prof["hop_hz"])
		track["started"] = false
		track["finished"] = false
		track["feet"] = start_feet
		track["lift_px"] = 0.0
		_place(p, start_feet, 0.0)
	state = "scattering"
	_update_scattering()


## Finishes the current entrance or scatter immediately so rapid Confirm or a
## skipped beat never leaves a puppy mid-air, mid-skid or firing late cues.
func land() -> void:
	if pups.is_empty() or not _all_valid():
		return
	_landing = true
	match state:
		"entering":
			for i in COUNT:
				_snap_gathered(i)
			state = "gathered"
			_reset_fidgets()
			_landing = false
			gathered.emit()
			return
		"gathered":
			for i in COUNT:
				_snap_gathered(i)
			_reset_fidgets()
		"scattering":
			for i in COUNT:
				_snap_scattered(i)
			state = "scattered"
			_landing = false
			scattered.emit()
			return
		"scattered":
			for i in COUNT:
				_snap_scattered(i)
	_landing = false


## Turns gathered littermates to watch a world point (e.g. Rook or Ada).
func face_toward(world_point: Vector3) -> void:
	if pups.is_empty() or not _all_valid():
		return
	for i in COUNT:
		var track := _tracks[i]
		var spot: Vector3 = track["spot"]
		var dx := world_point.x - spot.x
		var dz := world_point.z - spot.z
		if absf(dx) < 0.35 and dz > 0.0:
			track["settle_frame"] = "idle_down_0"
			track["settle_left"] = false
		else:
			track["settle_left"] = dx < 0.0
			if track["settle_frame"] == "idle_down_0":
				track["settle_frame"] = "idle_right_0"
		if state == "gathered":
			_set_frame(pups[i], track["settle_frame"], track["settle_left"])


func is_moving() -> bool:
	return state == "entering" or state == "scattering"


## Deterministic timeline step (also called automatically in _physics_process).
func step(delta: float) -> void:
	if delta <= 0.0 or pups.is_empty() or not _all_valid():
		return
	_paw_clock += delta
	match state:
		"entering":
			_elapsed += delta
			_update_entering()
		"gathered":
			if idle_fidgets:
				_update_fidgets(delta)
		"scattering":
			_elapsed += delta
			_update_scattering()


## Removes and frees all spawned puppies, shadows and lights. Idempotent.
func cleanup() -> void:
	_stop_motion()
	for p in pups:
		if is_instance_valid(p):
			if p.get_parent() == self:
				remove_child(p)
			p.free()
	pups.clear()
	_tracks.clear()
	state = "idle"


# ---------------------------------------------------------------- internal

func _stop_motion() -> void:
	_elapsed = 0.0


func _all_valid() -> bool:
	if pups.size() != COUNT:
		return false
	for p in pups:
		if not is_instance_valid(p):
			return false
	return true


func _make_pup(index: int, dir: String, at: Vector3) -> Sprite3D:
	var tex := _frame_tex(dir, "idle_down_0")
	var s := WorldScale.sprite(tex)
	s.name = "Litter%d" % index
	s.offset.y -= FOOT_PX
	s.layers = 1 | Walker.CHAR_LAYER
	s.material_override = Walker.actor_material(tex, true)
	s.material_override.set_shader_parameter("candle_energy", 0.45)
	s.set_meta("sibling", index)
	s.set_meta("frame", "idle_down_0")
	var shadow := _make_shadow()
	s.add_child(shadow)
	if enable_lights:
		var flame := OmniLight3D.new()
		flame.name = "Flame"
		flame.light_color = Color("#F8C786")
		flame.light_energy = 0.22
		flame.omni_range = 1.1
		flame.light_specular = 0.0
		s.add_child(flame)
	add_child(s)
	_set_frame(s, "idle_down_0", false)
	_place(s, at, 0.0)
	return s


func _make_shadow() -> MeshInstance3D:
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = WorldScale.facade_size(SHADOW_TEX)
	var m := StandardMaterial3D.new()
	m.albedo_texture = SHADOW_TEX
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mi := MeshInstance3D.new()
	mi.name = "Shadow"
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.02, 0.0)
	return mi


func _default_track(index: int) -> Dictionary:
	var prof: Dictionary = PROFILES[index]
	return {
		"route": [prof["waypoints"][0]],
		"lengths": [0.0],
		"spot": DEFAULT_SPOTS[index],
		"exit_feet": DEFAULT_EXIT,
		"skid_offset": prof["skid_offset"],
		"delay": float(prof["delay"]),
		"run_time": float(prof["run_time"]),
		"skid_time": float(prof["skid_time"]),
		"recover_time": float(prof["recover_time"]),
		"hop_px": float(prof["hop_px"]),
		"hop_hz": float(prof["hop_hz"]),
		"settle_frame": prof["settle_frame"],
		"settle_left": prof["settle_left"],
		"fidget_frame": prof["fidget_frame"],
		"fidget_hop": float(prof["fidget_hop"]),
		"fidget_wait": float(prof["fidget_rest"]),
		"fidget_left": 0.0,
		"feet": prof["waypoints"][0],
		"lift_px": 0.0,
		"started": false,
		"skidded": false,
		"finished": false,
		"facing_left": false,
	}


func _update_entering() -> void:
	var all_done := true
	for i in COUNT:
		var track := _tracks[i]
		var p := pups[i]
		var delay: float = track["delay"]
		if _elapsed < delay:
			all_done = false
			continue
		var local := _elapsed - delay
		var run_time: float = track["run_time"]
		var skid_time: float = track["skid_time"]
		var recover_time: float = track["recover_time"]
		var spot: Vector3 = track["spot"]
		var skid_offset: Vector3 = track["skid_offset"]
		if not track["started"]:
			track["started"] = true
			p.show()
			p.reset_physics_interpolation()
			_play_paw()
		if local < run_time:
			all_done = false
			var u := clampf(local / run_time, 0.0, 1.0)
			var sample := _sample_path(track["route"], track["lengths"], u)
			var feet: Vector3 = sample["pos"]
			var dir: Vector3 = sample["dir"]
			var lift_px := absf(sin(local * float(track["hop_hz"]) * PI)) * float(track["hop_px"])
			if absf(dir.x) > 0.05:
				track["facing_left"] = dir.x < 0.0
			var frame := "held" if lift_px >= 2.0 else "idle_right_0"
			track["feet"] = feet
			track["lift_px"] = lift_px
			_set_frame(p, frame, track["facing_left"])
			_place(p, feet, lift_px)
		elif local < run_time + skid_time:
			all_done = false
			if not track["skidded"]:
				track["skidded"] = true
				_play_paw()
			var s := clampf((local - run_time) / skid_time, 0.0, 1.0)
			var slide := 1.0 - pow(1.0 - s, 3.0)
			var feet := spot + skid_offset * slide
			var skid_left: bool = skid_offset.x < 0.0 if absf(skid_offset.x) > 0.05 else track["facing_left"]
			track["facing_left"] = skid_left
			track["feet"] = feet
			track["lift_px"] = 0.0
			_set_frame(p, "paw", skid_left)
			_place(p, feet, 0.0)
		elif local < run_time + skid_time + recover_time:
			all_done = false
			var rec_u := clampf((local - run_time - skid_time) / recover_time, 0.0, 1.0)
			var peak := spot + skid_offset
			if rec_u < 0.35:
				# Beat caught at the end of the slide before hopping back.
				var pause_frame := "peek" if track["settle_frame"] != "peek" else "idle_down_0"
				track["feet"] = peak
				track["lift_px"] = 0.0
				_set_frame(p, pause_frame, track["settle_left"])
				_place(p, peak, 0.0)
			else:
				var hop_u := clampf((rec_u - 0.35) / 0.65, 0.0, 1.0)
				var feet := peak.lerp(spot, hop_u)
				var lift_px := sin(hop_u * PI) * 2.5
				track["feet"] = feet
				track["lift_px"] = lift_px
				_set_frame(p, track["settle_frame"], track["settle_left"])
				_place(p, feet, lift_px)
		else:
			if not track["finished"]:
				_snap_gathered(i)
	if all_done:
		state = "gathered"
		_reset_fidgets()
		gathered.emit()


func _update_scattering() -> void:
	var all_done := true
	for i in COUNT:
		var track := _tracks[i]
		if track["finished"]:
			continue
		var p := pups[i]
		var delay: float = track["delay"]
		if _elapsed < delay:
			all_done = false
			continue
		var local := _elapsed - delay
		var run_time: float = track["run_time"]
		if not track["started"]:
			track["started"] = true
			_play_paw()
		if run_time > 0.0 and local < run_time:
			all_done = false
			var u := clampf(local / run_time, 0.0, 1.0)
			var sample := _sample_path(track["route"], track["lengths"], u)
			var feet: Vector3 = sample["pos"]
			var dir: Vector3 = sample["dir"]
			var lift_px := absf(sin(local * float(track["hop_hz"]) * PI)) * float(track["hop_px"])
			if absf(dir.x) > 0.05:
				track["facing_left"] = dir.x < 0.0
			var frame := "held" if lift_px >= 2.0 else "idle_right_0"
			track["feet"] = feet
			track["lift_px"] = lift_px
			_set_frame(p, frame, track["facing_left"])
			_place(p, feet, lift_px)
		else:
			_snap_scattered(i)
	if all_done:
		state = "scattered"
		scattered.emit()


func _update_fidgets(delta: float) -> void:
	for i in COUNT:
		var track := _tracks[i]
		var p := pups[i]
		if float(track["fidget_left"]) > 0.0:
			track["fidget_left"] = maxf(0.0, float(track["fidget_left"]) - delta)
			var rem: float = track["fidget_left"]
			if rem <= 0.0:
				_set_frame(p, track["settle_frame"], track["settle_left"])
				_place(p, track["spot"], 0.0)
			else:
				var u := 1.0 - rem / FIDGET_DURATION
				var lift_px := sin(u * PI) * float(track["fidget_hop"])
				_set_frame(p, track["fidget_frame"], track["settle_left"])
				_place(p, track["spot"], lift_px)
		else:
			track["fidget_wait"] = float(track["fidget_wait"]) - delta
			if float(track["fidget_wait"]) <= 0.0:
				track["fidget_left"] = FIDGET_DURATION
				track["fidget_wait"] = float(PROFILES[i]["fidget_rest"]) + 0.9


func _reset_fidgets() -> void:
	for i in COUNT:
		_tracks[i]["fidget_left"] = 0.0
		_tracks[i]["fidget_wait"] = float(PROFILES[i]["fidget_rest"])


func _snap_gathered(i: int) -> void:
	var track := _tracks[i]
	var p := pups[i]
	var spot: Vector3 = track["spot"]
	track["started"] = true
	track["skidded"] = true
	track["finished"] = true
	track["feet"] = spot
	track["lift_px"] = 0.0
	p.show()
	_set_frame(p, track["settle_frame"], track["settle_left"])
	_place(p, spot, 0.0)
	p.reset_physics_interpolation()


func _snap_scattered(i: int) -> void:
	var track := _tracks[i]
	var p := pups[i]
	var goal: Vector3 = track["exit_feet"]
	track["started"] = true
	track["finished"] = true
	track["feet"] = goal
	track["lift_px"] = 0.0
	_set_frame(p, "idle_down_0", false)
	_place(p, goal, 0.0)
	p.visible = not _hide_on_scatter
	p.reset_physics_interpolation()


func _set_frame(who: Sprite3D, frame: String, left: bool) -> void:
	var index: int = who.get_meta("sibling")
	var dir := PUP_DIR % index
	var tex := _frame_tex(dir, frame)
	if who.texture != tex:
		who.texture = tex
		if who.material_override:
			who.material_override.set_shader_parameter("tex", tex)
	who.flip_h = left
	who.set_meta("frame", frame)
	var flame := who.get_node_or_null("Flame") as OmniLight3D
	if flame:
		var tip: Vector2 = FLAME_TEXELS[frame][index]
		var x := tip.x + 0.5 - tex.get_width() * 0.5
		var y := tex.get_height() - FOOT_PX - tip.y - 0.5
		flame.position = Vector3(WorldScale.px(-x if left else x), WorldScale.px(y), 0.1)


func _frame_tex(dir: String, frame: String) -> Texture2D:
	var key := "%s/%s" % [dir, frame]
	if not _tex_cache.has(key):
		var file: String = FRAME_FILES[frame]
		var path := "%s/%s" % [dir, file]
		_tex_cache[key] = load(path)
	return _tex_cache[key]


## Height moves in whole texels. Contact shadow stays pinned on the floor/tread.
func _place(who: Sprite3D, feet: Vector3, lift_px: float) -> void:
	var lift := WorldScale.px(roundf(lift_px))
	who.position = feet + Vector3.UP * lift
	var shadow := who.get_node_or_null("Shadow") as Node3D
	if shadow:
		shadow.position.y = 0.02 - lift


func _play_paw() -> void:
	if _landing or _paw_clock - _last_paw < PAW_COOLDOWN:
		return
	_last_paw = _paw_clock
	if sound_callback.is_valid():
		sound_callback.call("paw")
		return
	var sound := _find_sound()
	if sound:
		sound.play_cue("paw")


func _find_sound() -> HarbourSound:
	var cur := get_parent()
	for _depth in 3:
		if cur == null:
			break
		var s := cur.get_node_or_null("HarbourSound") as HarbourSound
		if s:
			return s
		cur = cur.get_parent()
	return null


func _resolve_gather_spots(anchor: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not anchor.is_finite():
		for s in DEFAULT_SPOTS:
			out.append(s)
		return out
	var base := Vector3(anchor.x, 0.0, anchor.z)
	for i in COUNT:
		var raw := base + (DEFAULT_SPOTS[i] - DEFAULT_ANCHOR)
		out.append(_safe_floor(raw))
	# Keep custom spots countable even when an anchor hugs a wall or table.
	for _pass in 3:
		for i in COUNT:
			for j in range(i + 1, COUNT):
				var d := out[j] - out[i]
				d.y = 0.0
				var dist := d.length()
				if dist < 0.55:
					var push := (d.normalized() if dist > 0.001 else Vector3(1.0, 0.0, 0.0)) * (0.55 - dist) * 0.5
					out[i] = _safe_floor(out[i] - push)
					out[j] = _safe_floor(out[j] + push)
	return out


static func _safe_floor(p: Vector3) -> Vector3:
	var x := clampf(p.x, ROOM_BOUNDS.position.x, ROOM_BOUNDS.end.x)
	var z := clampf(p.z, ROOM_BOUNDS.position.y, ROOM_BOUNDS.end.y)
	for box in OBSTACLES:
		if box.has_point(Vector2(x, z)):
			var dx_left := absf(x - box.position.x)
			var dx_right := absf(box.end.x - x)
			var dz_top := absf(z - box.position.y)
			var dz_bot := absf(box.end.y - z)
			var best := minf(minf(dx_left, dx_right), minf(dz_top, dz_bot))
			if best == dx_left:
				x = box.position.x
			elif best == dx_right:
				x = box.end.x
			elif best == dz_top:
				z = box.position.y
			else:
				z = box.end.y
	x = clampf(x, ROOM_BOUNDS.position.x, ROOM_BOUNDS.end.x)
	z = clampf(z, ROOM_BOUNDS.position.y, ROOM_BOUNDS.end.y)
	return Vector3(x, 0.0, z)


static func _segment_lengths(points: Array[Vector3]) -> Array[float]:
	var out: Array[float] = [0.0]
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
		out.append(total)
	return out


static func _sample_path(points: Array[Vector3], lengths: Array[float], u: float) -> Dictionary:
	var n := points.size()
	if n == 0:
		return {"pos": Vector3.ZERO, "dir": Vector3.RIGHT}
	if n == 1:
		return {"pos": points[0], "dir": Vector3.RIGHT}
	var total := lengths[n - 1]
	if total <= 0.0001:
		return {"pos": points[n - 1], "dir": Vector3.RIGHT}
	var target := clampf(u, 0.0, 1.0) * total
	for i in range(1, n):
		if target <= lengths[i] or i == n - 1:
			var seg_len := maxf(0.0001, lengths[i] - lengths[i - 1])
			var w := clampf((target - lengths[i - 1]) / seg_len, 0.0, 1.0)
			var seg := points[i] - points[i - 1]
			return {"pos": points[i - 1].lerp(points[i], w), "dir": seg.normalized()}
	return {"pos": points[n - 1], "dir": Vector3.RIGHT}
