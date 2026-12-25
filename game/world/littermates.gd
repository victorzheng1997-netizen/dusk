class_name Littermates
extends Node3D
## Five littermates for Scene 1 (The five o'clock feed) in Ada's kitchen.
## Each sibling keeps its own coat through every pose and turn.
## No colliders or prompts. Calling land() finishes a skipped entrance.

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
}
const FRAME_FILES := {
	"idle_down_0": "idle_down_0.png",
	"idle_right_0": "idle_right_0.png",
	"paw": "pose_paw.png",
	"peek": "pose_peek.png",
	"held": "pose_held.png",
}

## Kitchen stairs geometry from game/tools/build_interior.gd and prologue.gd.
const STAIR_FOOT := Vector3(5.0, 0.263, 0.31)
const STAIR_STEP := Vector3(0.0, 0.23, -0.32)
const STAIR_EXIT_TREAD := 5

## Marks around the point in front of Rook in director.gd.
const CENTRE := Vector3(0.18, 0, -0.35)
const MARKS: Array[Vector3] = [
	Vector3(-0.55, 0, -0.50),
	Vector3(0.15, 0, -0.82),
	Vector3(0.85, 0, -0.55),
	Vector3(-0.20, 0, 0.12),
	Vector3(0.62, 0, 0.05),
]

## Five distinct kitchen entrances: east wall, front door mat, down the stairs,
## north coat wall and south-east corner. Total entrance finishes in ~2.08 s.
const PROFILES := [
	{
		"waypoints": [Vector3(6.20, 0.0, 1.40)],
		"delay": 0.00,
		"run_time": 0.92,
		"skid_offset": Vector3(-0.42, 0.0, -0.10),
		"skid_time": 0.26,
		"recover_time": 0.20,
		"hop_px": 4.0,
		"hop_hz": 4.2,
		"settle_frame": "paw",
		"fidget_frame": "idle_right_0",
		"fidget_hop": 2.0,
		"fidget_rest": 1.6,
		"scatter_delay": 0.00,
		"scatter_mid_z": 0.68,
	},
	{
		"waypoints": [Vector3(0.32, 0.0, 3.18)],
		"delay": 0.14,
		"run_time": 0.88,
		"skid_offset": Vector3(0.14, 0.0, -0.34),
		"skid_time": 0.24,
		"recover_time": 0.18,
		"hop_px": 3.0,
		"hop_hz": 4.8,
		"settle_frame": "idle_down_0",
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
		],
		"delay": 0.24,
		"run_time": 1.12,
		"skid_offset": Vector3(-0.36, 0.0, -0.14),
		"skid_time": 0.28,
		"recover_time": 0.22,
		"hop_px": 5.0,
		"hop_hz": 4.5,
		"settle_frame": "peek",
		"fidget_frame": "paw",
		"fidget_hop": 2.0,
		"fidget_rest": 1.9,
		"scatter_delay": 0.17,
		"scatter_mid_z": 0.78,
	},
	{
		"waypoints": [Vector3(0.25, 0.0, -2.90)],
		"delay": 0.36,
		"run_time": 0.84,
		"skid_offset": Vector3(0.22, 0.0, 0.34),
		"skid_time": 0.24,
		"recover_time": 0.20,
		"hop_px": 3.0,
		"hop_hz": 5.0,
		"settle_frame": "idle_right_0",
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
		],
		"delay": 0.50,
		"run_time": 1.04,
		"skid_offset": Vector3(-0.46, 0.0, -0.26),
		"skid_time": 0.32,
		"recover_time": 0.22,
		"hop_px": 4.0,
		"hop_hz": 4.0,
		"settle_frame": "paw",
		"fidget_frame": "peek",
		"fidget_hop": 2.0,
		"fidget_rest": 2.2,
		"scatter_delay": 0.36,
		"scatter_mid_z": 1.38,
	},
]

const FIDGET_DURATION := 0.26
const PAW_COOLDOWN := 0.14

var pups: Array[Sprite3D] = []
## Current lifecycle state: "idle", "entering", "gathered", "scattering", "scattered".
var state := "idle"
var sound_callback: Callable

var _tracks: Array[Dictionary] = []
var _tex_cache := {}
var _elapsed := 0.0
var _paw_clock := 0.0
var _last_paw := -1.0


func _physics_process(delta: float) -> void:
	step(delta)


## Each pup runs to its mark, skids past it and hops back.
func call_in(anchor: Vector3) -> void:
	anchor.y = 0
	for i in COUNT:
		var prof: Dictionary = PROFILES[i]
		var spot := anchor + (MARKS[i] - CENTRE)
		var route: Array[Vector3] = []
		route.assign(prof.waypoints)
		var mid := route[-1].lerp(spot, 0.55)
		mid.y = 0
		route.append(mid)
		route.append(spot)
		var peak: Vector3 = spot + (spot - mid).normalized() * prof.skid_offset.length()
		var track := prof.duplicate()
		track.route = route
		track.lengths = _segment_lengths(route)
		track.spot = spot
		track.skid_offset = peak - spot
		track.settle_left = prof.settle_frame != "idle_down_0" and anchor.x < spot.x
		track.facing_left = false
		track.started = false
		track.skidded = false
		track.finished = false
		track.feet = route[0]
		track.fidget_wait = prof.fidget_rest
		track.fidget_left = 0.0
		_tracks.append(track)
		var p := _make_pup(i, PUP_DIR % i, route[0])
		pups.append(p)
		p.hide()
		_set_frame(p, "idle_right_0", route[1].x < route[0].x)
		p.reset_physics_interpolation()
	state = "entering"
	_update_entering()


## Stay south of the bannister before turning up the stairs.
func scatter() -> void:
	_elapsed = 0.0
	for i in COUNT:
		var track := _tracks[i]
		var start: Vector3 = track.spot
		var stair_x := 4.76 + float(i % 3) * 0.22
		var mid := Vector3(lerpf(start.x, 3.35, 0.75), 0, track.scatter_mid_z)
		var foot := Vector3(stair_x, 0, 0.82 + float(i % 2) * 0.16)
		var tread := Vector3(stair_x, STAIR_FOOT.y, STAIR_FOOT.z)
		var route: Array[Vector3] = [start, mid, foot, tread, tread + STAIR_STEP * STAIR_EXIT_TREAD]
		var lengths := _segment_lengths(route)
		track.route = route
		track.lengths = lengths
		track.delay = track.scatter_delay
		track.run_time = clampf(lengths[-1] / 5.4, 0.45, 1.25)
		track.started = false
		track.finished = false
		_place(pups[i], start, 0.0)
	state = "scattering"
	_update_scattering()


## Confirm during the entrance lands even the pups still waiting offscreen.
func land() -> void:
	for i in COUNT:
		_snap_gathered(i)
	state = "gathered"


func is_moving() -> bool:
	return state == "entering" or state == "scattering"


## Deterministic timeline step (also called automatically in _physics_process).
func step(delta: float) -> void:
	_paw_clock += delta
	match state:
		"entering":
			_elapsed += delta
			_update_entering()
		"gathered":
			_update_fidgets(delta)
		"scattering":
			_elapsed += delta
			_update_scattering()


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
	s.add_child(WorldScale.contact_shadow(SHADOW_TEX))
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


func _run(p: Sprite3D, track: Dictionary, local: float) -> void:
	var u := clampf(local / track.run_time, 0.0, 1.0)
	var sample := _sample_path(track["route"], track["lengths"], u)
	var feet: Vector3 = sample["pos"]
	var dir: Vector3 = sample["dir"]
	var lift_px := absf(sin(local * float(track["hop_hz"]) * PI)) * float(track["hop_px"])
	if absf(dir.x) > 0.05:
		track["facing_left"] = dir.x < 0.0
	var frame := "held" if lift_px >= 2.0 else "idle_right_0"
	track["feet"] = feet
	_set_frame(p, frame, track["facing_left"])
	_place(p, feet, lift_px)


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
			_run(p, track, local)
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
				_set_frame(p, pause_frame, track["settle_left"])
				_place(p, peak, 0.0)
			else:
				var hop_u := clampf((rec_u - 0.35) / 0.65, 0.0, 1.0)
				var feet := peak.lerp(spot, hop_u)
				var lift_px := sin(hop_u * PI) * 2.5
				track["feet"] = feet
				_set_frame(p, track["settle_frame"], track["settle_left"])
				_place(p, feet, lift_px)
		else:
			if not track["finished"]:
				_snap_gathered(i)
	if all_done:
		state = "gathered"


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
		if local < run_time:
			all_done = false
			_run(p, track, local)
		else:
			_snap_scattered(i)
	if all_done:
		state = "scattered"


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


func _snap_gathered(i: int) -> void:
	var track := _tracks[i]
	var p := pups[i]
	var spot: Vector3 = track["spot"]
	track["started"] = true
	track["skidded"] = true
	track["finished"] = true
	track["feet"] = spot
	p.show()
	_set_frame(p, track["settle_frame"], track["settle_left"])
	_place(p, spot, 0.0)
	p.reset_physics_interpolation()


func _snap_scattered(i: int) -> void:
	var track := _tracks[i]
	var p := pups[i]
	var goal: Vector3 = track.route[-1]
	track["started"] = true
	track["finished"] = true
	track["feet"] = goal
	_set_frame(p, "idle_down_0", false)
	_place(p, goal, 0.0)
	p.hide()
	p.reset_physics_interpolation()


func _set_frame(who: Sprite3D, frame: String, left: bool) -> void:
	var index: int = who.get_meta("sibling")
	var dir := PUP_DIR % index
	var tex := _frame_tex(dir, frame)
	if who.texture != tex:
		who.texture = tex
		who.material_override.set_shader_parameter("tex", tex)
	who.flip_h = left
	who.set_meta("frame", frame)
	var flame := who.get_node("Flame") as OmniLight3D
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
	who.get_node("Shadow").position.y = 0.02 - lift


func _play_paw() -> void:
	if _paw_clock - _last_paw < PAW_COOLDOWN:
		return
	_last_paw = _paw_clock
	if sound_callback.is_valid():
		sound_callback.call("paw")


static func _segment_lengths(points: Array[Vector3]) -> Array[float]:
	var out: Array[float] = [0.0]
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
		out.append(total)
	return out


static func _sample_path(points: Array[Vector3], lengths: Array[float], u: float) -> Dictionary:
	var n := points.size()
	var total := lengths[n - 1]
	var target := clampf(u, 0.0, 1.0) * total
	for i in range(1, n):
		if target <= lengths[i] or i == n - 1:
			var seg_len := maxf(0.0001, lengths[i] - lengths[i - 1])
			var w := clampf((target - lengths[i - 1]) / seg_len, 0.0, 1.0)
			var seg := points[i] - points[i - 1]
			return {"pos": points[i - 1].lerp(points[i], w), "dir": seg.normalized()}
	return {"pos": points[n - 1], "dir": Vector3.RIGHT}
