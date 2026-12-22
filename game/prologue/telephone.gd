extends Node3D
## The phone on Rook's worktop, and who has hold of the receiver.
## It also stages what Wick does with the slippers.
##
## Every movement goes on the draft's own gesture tween, so a quick Confirm
## lands it. The receiver and the slippers then follow whoever has them.

const BASE := Vector3(3.25, 0.93, -2.12)
const CRADLE := Vector3(0, 0.25, 0.02)
## Where Rook stands to use it. The same spot is where they slide down.
const STAND := Vector3(2.72, 0, -1.5)
const BESIDE := Vector3(1.3, 0, -1.2)
const DOOR := Vector3(3.33, 0, 0.75)
const MAT := Vector3(2.3, 0, 0.95)

# The receiver in painted pixels from Rook's feet, with its tilt. Frames
# face right. Mirror the seated grip when Pike calls back.
const EAR := [Vector2(1, 82), -62.0]
const REACH := [Vector2(32, 57), 0.0]
const AT_SIDE := [Vector2(-6, 31), -80.0]
const TO_WICK := [Vector2(34, 57), -28.0]
const SAT_EAR := [Vector2(-5, 52), -63.0]
const SHOULDER := [Vector2(11, 81), -68.0]

# Wick's nose, from her feet.
const NOSE_DOWN := Vector2(40, 1)
const NOSE_LOW := Vector2(44, 27)
const NOSE_UP := Vector2(40, 42)
const NOSE_FRONT := Vector2(0, 34)
const SLIPPERS := [Vector3(-1.35, 0, -0.55), Vector3(-1.1, 0, 0.4)]
const DROPS := [Vector3(1.95, 0, -1.02), Vector3(2.3, 0, -0.92)]
## Dunmore's, from the bus shelter, in another colour. Eight empty rows
## sit under the sole.
const SLIPPER := "res://art/world/props/city_slipper.png"
const RED := Color(1.9, 0.85, 0.8)
const Handset := preload("res://prologue/corded_handset.gd")

var draft: Node
var receiver := Handset.new("flat_handset", BASE + Vector3(-0.17, 0.05, 0.05), true)
## Receiver from Rook's feet, in metres, while it's off the hook.
var grip := Vector3.ZERO
var off_hook := false
var slippers: Array[Sprite3D] = []
var carried: Sprite3D
var _body := Handset.prop("flat_phone")
var _light: Tween


func _ready() -> void:
	position = BASE
	add_child(_body)
	add_child(receiver)
	_follow()


func _physics_process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	# The bell shakes it, for anyone playing without sound.
	var shake := 0.0
	if draft and draft.bell_shaking():
		shake = sin(draft._clock * 70.0) * 0.035
	_body.rotation.z = shake
	if off_hook:
		receiver.global_position = draft.room.rook.global_position + grip
	else:
		receiver.global_position = BASE + CRADLE + Vector3(0, absf(shake), 0)
		receiver.rotation.z = -shake
	receiver.holder = draft.room.rook if draft else null
	receiver.hang(off_hook)
	if carrying_lead:
		var dog: Walker = draft.room.wick
		var nose := Vector2(31, 54) if dog.pose == "sit" else NOSE_UP
		if dog.pose == "" and dog.facing_vec.y > 0.7:
			nose = NOSE_FRONT
		var grip_at := _painted(nose, dog._sprite.flip_h)
		lead.global_position = dog.global_position + grip_at + Vector3(0, -0.21, 0.09)
	if carried:
		var wick: Walker = draft.room.wick
		var nose := NOSE_UP
		if wick.pose == "search":
			nose = NOSE_DOWN
		elif wick.pose == "lower":
			nose = NOSE_LOW
		elif wick.pose_facing == "down":
			nose = NOSE_FRONT
		carried.flip_h = wick._sprite.flip_h
		carried.global_position = wick.global_position + _painted(nose, wick._sprite.flip_h) + Vector3(0, 0, 0.07)


func _painted(at: Vector2, left := false) -> Vector3:
	return Vector3(WorldScale.px(-at.x if left else at.x), WorldScale.px(at.y), 0)


# ---------------------------------------------------------------- gestures

## Receiver to a painted hold, over `time` seconds.
func _to(t: Tween, hold: Array, time: float, left := false) -> void:
	t.tween_property(self, "grip", _painted(hold[0], left) + Vector3(0, 0, 0.1), time).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(receiver, "rotation:z", deg_to_rad(-hold[1] if left else hold[1]), time)


func _lift() -> void:
	draft._ringing = false
	draft.tune.stop()
	grip = receiver.global_position - draft.room.rook.global_position
	receiver.rotation.z = 0.0
	off_hook = true
	draft._gesture_sound("timber")


func hang_up() -> void:
	off_hook = false
	receiver.rotation.z = 0.0
	_follow()
	receiver.reset_physics_interpolation()


func _pose(t: Tween, who: Walker, pose: String, look: String) -> void:
	t.tween_callback(func():
		who.velocity = Vector3.ZERO
		draft._pose(who, pose, look))


## Walk there and stop facing `look`.
func _walk(t: Tween, who: Walker, to: Vector3, time: float, look: Vector3) -> void:
	var from := [who.position]
	t.tween_callback(func():
		who.velocity = Vector3.ZERO
		who.pose_facing = ""
		from[0] = who.position
		if who.position.distance_to(to) > 0.05:
			who.face_toward(to))
	t.tween_method(func(w: float):
		who.position = (from[0] as Vector3).lerp(to, w)
		who._animate(draft._dt(), 3.0)
	, 0.0, 1.0, time)
	t.tween_callback(func():
		who.set_pose("")
		who.face_toward(to + look))


func _steps_to(who: Walker, to: Vector3, speed: float) -> float:
	return maxf(0.12, who.position.distance_to(to) / speed)


## Pick up. On the Sunday, Wick comes over to listen in.
func answer(night: bool) -> void:
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture()
	draft._close_up(Vector3(1.95, 0.72, -1.1), 22, 18)
	_walk(t, r, STAND, _steps_to(r, STAND, 3.6), Vector3.RIGHT)
	_pose(t, r, "reach", "right")
	t.tween_interval(0.16)
	t.tween_callback(_lift)
	_to(t, REACH, 0.06)
	_to(t, EAR, 0.08)
	_pose(t, r, "phone", "right")
	if not night:
		_walk(t, wick, BESIDE, 0.55, Vector3.RIGHT)
		_pose(t, wick, "sit", "right")


## The outstretched hand meets the ear as Wick steps under the receiver.
func to_wick() -> void:
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture()
	_pose(t, r, "reach", "left")
	_to(t, TO_WICK, 0.16, true)
	_walk(t, wick, STAND + Vector3(-0.88, 0, 0.04), 0.21, Vector3.RIGHT)
	_pose(t, wick, "listen", "right")
	t.tween_interval(0.25)
	t.tween_callback(draft._gesture_sound.bind("whistle"))
	t.tween_interval(1.25)
	_pose(t, wick, "alert", "right")


func to_the_door() -> void:
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	draft.tune.stop()
	draft._close_up(Vector3(2.45, 0.62, -0.3), 24, 20)
	var t: Tween = draft._begin_gesture()
	t.tween_callback(draft._gesture_sound.bind("paw"))
	# Take the receiver back as Wick turns, then tuck it against the collar
	# for the walk. Rook can follow her without leaving the phone behind.
	_to(t, EAR, 0.18, true)
	_pose(t, r, "phone", "left")
	_walk(t, wick, DOOR, 0.8, Vector3.RIGHT)
	_pose(t, wick, "paws", "right")
	t.tween_callback(draft._gesture_sound.bind("timber"))
	_pose(t, r, "phone", "right")
	_to(t, EAR, 0.12)


## Laughing too hard to stay up.
func on_the_mat() -> void:
	var r: Walker = draft.room.rook
	var t: Tween = draft._begin_gesture()
	_to(t, SHOULDER, 0.10)
	_walk(t, r, MAT, 0.6, Vector3.RIGHT)
	_pose(t, r, "bend", "right")
	_to(t, [Vector2(16, 73), -52.0], 0.09)
	t.tween_interval(0.12)
	_pose(t, r, "phone_sit", "right")
	_to(t, SAT_EAR, 0.08)
	t.tween_callback(draft._gesture_sound.bind("bedding"))


## The second call. Rook reaches it down without getting up.
func from_the_floor() -> void:
	var t: Tween = draft._begin_gesture()
	t.tween_callback(_lift)
	_to(t, SAT_EAR, 0.55, true)
	_pose(t, draft.room.rook, "phone_sit", "left")


# ---------------------------------------------------------------- the floor

func lay_slippers() -> void:
	var art: Texture2D = load(SLIPPER)
	for at: Vector3 in SLIPPERS:
		var s := WorldScale.sprite(art)
		s.offset.y -= 8
		s.modulate = RED
		s.top_level = true
		add_child(s)
		s.global_position = at
		slippers.append(s)


## One stage of the scene. Confirm finishes it, once it's been seen.
func _stage(build: Callable, hold := 0.0) -> void:
	var t: Tween = draft._begin_gesture()
	build.call(t)
	if hold > 0.0:
		t.tween_interval(hold)
	var since := 0.0
	while t.is_valid():
		await get_tree().physics_frame
		since += draft._dt()
		if since > 0.35 and t.is_valid() and ((draft.auto and draft.fast) or Input.is_action_just_pressed("confirm")):
			draft._finish_gesture()


## Rook puts the phone down and goes down after it. Nothing asks the player
## to do anything. Wick brings one slipper, then goes back for the other.
func vigil() -> void:
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	Game.busy = true
	# The arm drops first.
	await _stage(func(t: Tween):
		_pose(t, r, "ready", "right")
		_to(t, AT_SIDE, 0.6)
	, 1.1)
	# It goes back on the hook, or Pike couldn't ring again at twenty past
	# six. Rook won't remember doing it.
	await _stage(func(t: Tween):
		_pose(t, r, "reach", "right")
		t.tween_property(self, "grip", BASE + CRADLE - STAND, 0.45).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(receiver, "rotation:z", 0.0, 0.45)
		t.tween_callback(hang_up)
		_pose(t, r, "ready", "right")
		t.tween_callback(draft._gesture_sound.bind("timber"))
	, 0.9)
	draft._close_up(Vector3(0.75, 0.5, -0.75), 25, 19)
	await _stage(func(t: Tween):
		t.tween_callback(func():
			draft._pose(r, "", "")
			r.face_toward(r.position + Vector3.BACK))
		t.tween_interval(0.45)
		_pose(t, r, "lower", "left")
		t.tween_interval(0.16)
		_pose(t, r, "crouch", "left")
		t.tween_interval(0.16)
		_pose(t, r, "sit", "left")
		t.tween_callback(draft._gesture_sound.bind("bedding"))
	, 2.0)
	# Off the bed.
	wick.set_physics_process(false)
	await _stage(func(t: Tween):
		var from := wick.position
		var floor_by_bed := SLIPPERS[0] + Vector3(-0.6, 0, 0.02)
		t.tween_method(func(w: float):
			wick.position = from.lerp(floor_by_bed, w) + Vector3.UP * sin(w * PI) * 0.18
		, 0.0, 1.0, 0.36)
		t.tween_callback(draft._gesture_sound.bind("paw"))
		_pose(t, wick, "listen", "right")
	, 0.6)
	await _fetch(0, 1.0)
	# She's done what she could think of. Rook hasn't moved.
	await _stage(func(t: Tween):
		_pose(t, wick, "listen", "right")
		t.tween_interval(1.2)
		_pose(t, wick, "", "")
		t.tween_callback(wick.face_toward.bind(wick.position + Vector3.LEFT))
	, 0.7)
	_daybreak(9.5)
	await _stage(func(t: Tween):
		t.tween_callback(draft._gesture_sound.bind("paw"))
		_walk(t, wick, SLIPPERS[1] + Vector3(0.62, 0, 0), 0.95, Vector3.LEFT))
	await _fetch(1, 1.05)
	await _stage(func(t: Tween):
		_pose(t, wick, "listen", "right")
	, 0.7)
	draft._close_up(Vector3(2.15, 0.45, -1.15), 21, 14)
	await _stage(func(t: Tween):
		_walk(t, wick, STAND + Vector3(-0.86, 0, 0.06), 0.4, Vector3.RIGHT)
		_pose(t, wick, "chin", "right")
		t.tween_callback(draft._gesture_sound.bind("bedding"))
	, 4.0)
	# Hurrying through the slippers doesn't skip the morning.
	if _light.is_valid():
		_light.set_speed_scale(8.0)
		while _light.is_valid():
			await get_tree().physics_frame
	Game.busy = false


## Nose down, up with it in her mouth, over to Rook, and put it down.
func _fetch(which: int, time: float) -> void:
	var wick: Walker = draft.room.wick
	var slipper := slippers[which]
	var side := "left" if slipper.global_position.x < wick.position.x else "right"
	await _stage(func(t: Tween):
		_pose(t, wick, "search", side)
		t.tween_interval(0.26)
		t.tween_callback(func(): carried = slipper)
		t.tween_interval(0.1)
		_pose(t, wick, "lower", side)
		t.tween_interval(0.14)
		# On the return trip she turns through front view with the slipper.
		if side == "left":
			t.tween_callback(func():
				wick.pose_facing = "down"
				wick.set_pose(""))
			t.tween_interval(0.12)
		_pose(t, wick, "", ""))
	await _stage(func(t: Tween):
		t.tween_callback(draft._gesture_sound.bind("paw"))
		_walk(t, wick, DROPS[which] + Vector3(-0.62, 0, -0.05), time, Vector3.RIGHT))
	await _stage(func(t: Tween):
		_pose(t, wick, "lower", "right")
		t.tween_interval(0.12)
		_pose(t, wick, "search", "right")
		t.tween_interval(0.18)
		t.tween_callback(func():
			carried = null
			slipper.flip_h = false
			slipper.global_position = DROPS[which])
		t.tween_callback(draft._gesture_sound.bind("bedding"))
	, 0.3)


## Ten past four to twenty past six, while she's busy.
func _daybreak(time: float) -> void:
	var room: Node3D = draft.room
	var air: Environment = draft._air()
	var pane := (room.get_node("World/Pane") as MeshInstance3D).material_override
	var window := room.get_node("Lights/Window") as OmniLight3D
	_light = room.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# Blue first, then grey. No sunrise.
	for step in [[0.45, "#3E5488", "#8C9AC8", 0.65, 2.0], [0.55, "#A9AFC4", "#A4A9BC", 0.95, 3.0]]:
		_light.tween_property(pane, "albedo_color", Color(step[1]), time * step[0])
		_light.parallel().tween_property(air, "ambient_light_color", Color(step[2]), time * step[0])
		_light.parallel().tween_property(air, "ambient_light_energy", step[3], time * step[0])
		_light.parallel().tween_property(window, "light_energy", step[4], time * step[0])
	_light.parallel().tween_property(window, "light_color", Color("#C3CBE0"), time * 0.55)


## The travelling lead is folded into a loop, with the brass clip at the low end.
var lead: Node3D
var carrying_lead := false


func lay_lead() -> void:
	lead = Node3D.new()
	add_child(lead)
	var loop := MeshInstance3D.new()
	var leather := TorusMesh.new()
	leather.inner_radius = 0.116
	leather.outer_radius = 0.16
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#BD5252")
	leather.material = red
	loop.mesh = leather
	loop.rotation.x = PI / 2
	loop.scale.z = 1.66
	lead.add_child(loop)
	var clasp := MeshInstance3D.new()
	var clip := BoxMesh.new()
	clip.size = Vector3(0.065, 0.14, 0.05)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#FAC388")
	clip.material = brass
	clasp.mesh = clip
	clasp.position.y = -0.29
	lead.add_child(clasp)
	lead.global_position = Vector3(3.5, 0.05, 0.74)
	lead.rotation.x = -PI / 2


func fetch_lead() -> void:
	hang_up()
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture()
	draft._close_up(Vector3(2.2, 0.52, -0.58), 26, 18)
	_pose(t, r, "", "down")
	_walk(t, wick, Vector3(2.87, 0, 0.74), 0.86, Vector3.RIGHT)
	_pose(t, wick, "search", "right")
	t.tween_interval(0.23)
	t.tween_callback(func():
		carrying_lead = true
		lead.rotation.x = 0
		draft._gesture_sound("chain"))
	_pose(t, wick, "alert", "right")
	t.tween_interval(0.3)
	_walk(t, wick, Vector3(1.83, 0, -0.82), 0.82, Vector3.RIGHT)
	_pose(t, wick, "sit", "right")
	_pose(t, r, "", "left")
	t.tween_callback(r.face_toward.bind(BESIDE))


func take_lead() -> void:
	var t: Tween = draft._begin_gesture()
	_pose(t, draft.room.rook, "reach", "left")
	t.tween_callback(func(): carrying_lead = false)
	t.tween_property(lead, "global_position", STAND + Vector3(-0.44, 0.62, 0.15), 0.45)
