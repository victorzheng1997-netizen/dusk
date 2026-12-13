extends Node3D
## THROWAWAY. The phone on Rook's worktop, and who has hold of the receiver.
## It also stages what Wick does with the slippers.
##
## Every movement goes on the draft's own gesture tween, so a quick Confirm
## lands it. The receiver and the slippers then follow whoever has them.

const BASE := Vector3(3.25, 0.93, -2.12)
const CRADLE := Vector3(0, 0.2, 0.02)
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
const HELD_DOWN := [Vector2(38, 25), -25.0]
const SAT_EAR := [Vector2(-8, 50), -62.0]

# Wick's nose, from her feet.
const NOSE_DOWN := Vector2(40, 1)
const NOSE_UP := Vector2(38, 42)
const SLIPPERS := [Vector3(-1.35, 0, -0.55), Vector3(-1.1, 0, 0.4)]
const DROPS := [Vector3(1.95, 0, -1.02), Vector3(2.3, 0, -0.92)]
## Dunmore's, from the bus shelter, in another colour. Eight empty rows
## sit under the sole.
const SLIPPER := "res://art/world/props/city_slipper.png"
const RED := Color(1.9, 0.85, 0.8)
const CORD := 22

var draft: Node
var receiver := Node3D.new()
## Receiver from Rook's feet, in metres, while it's off the hook.
var grip := Vector3.ZERO
var off_hook := false
var slippers: Array[Sprite3D] = []
var carried: Sprite3D
var _body := Node3D.new()
var _cord: Array[MeshInstance3D] = []
var _light: Tween


func _ready() -> void:
	position = BASE
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#C8452F")
	red.roughness = 0.8
	var dark := red.duplicate() as StandardMaterial3D
	dark.albedo_color = Color("#443748")
	add_child(_body)
	_part(_body, Vector3(0, 0.06, 0), Vector3(0.36, 0.12, 0.26), red)
	_part(_body, Vector3(0, 0.1, 0.1), Vector3(0.17, 0.1, 0.1), dark)
	for side in [-1, 1]:
		_part(_body, Vector3(side * 0.11, 0.15, 0), Vector3(0.05, 0.07, 0.1), dark)
	receiver.top_level = true
	add_child(receiver)
	_part(receiver, Vector3.ZERO, Vector3(0.3, 0.055, 0.07), red)
	for side in [-1, 1]:
		_part(receiver, Vector3(side * 0.125, -0.045, 0), Vector3(0.085, 0.075, 0.085), red)
	for i in CORD:
		var bit := _part(self, Vector3.ZERO, Vector3(0.025, 0.025, 1), dark)
		bit.top_level = true
		_cord.append(bit)
	_follow()


func _part(parent: Node, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.layers = 1 | Walker.CHAR_LAYER
	m.position = at
	parent.add_child(m)
	return m


func _physics_process(_delta: float) -> void:
	_follow()


func _follow() -> void:
	# The bell shakes it, for anyone playing without sound.
	var shake := 0.0
	if draft and draft._ringing and draft._next_ring - draft._clock > 1.3:
		shake = sin(draft._clock * 70.0) * 0.035
	_body.rotation.z = shake
	if off_hook:
		receiver.global_position = draft.room.rook.global_position + grip
	else:
		receiver.global_position = BASE + CRADLE + Vector3(0, absf(shake), 0)
		receiver.rotation.z = -shake
	_hang_cord()
	if carried:
		var wick: Walker = draft.room.wick
		var nose := NOSE_DOWN if wick.pose == "search" else NOSE_UP
		carried.global_position = wick.global_position + _painted(nose, wick._sprite.flip_h) + Vector3(0, 0, 0.07)


func _hang_cord() -> void:
	var from := BASE + Vector3(-0.17, 0.05, 0.05)
	var to := receiver.to_global(Vector3(0.13, -0.08, 0))
	var slack := clampf(0.75 - from.distance_to(to) * 0.2, 0.12, 0.5) if off_hook else 0.06
	var last := from
	for i in CORD:
		var w := (i + 1.0) / CORD
		var p := from.lerp(to, w) + Vector3.DOWN * sin(w * PI) * slack
		# Over the edge of the worktop, and no lower than the floor.
		if p.z < -1.94:
			p.y = maxf(p.y, 0.95)
		p.y = maxf(p.y, 0.02)
		var d := p - last
		if d.length() > 0.002:
			_cord[i].global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(1, 1, d.length())), last + d * 0.5)
		last = p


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
	_pose(t, r, "phone", "right")
	_to(t, EAR, 0.22)
	if not night:
		_walk(t, wick, BESIDE, 0.55, Vector3.RIGHT)
		_pose(t, wick, "sit", "right")


## Rook kneels and holds it to her ear. Ada whistles.
func to_wick() -> void:
	var r: Walker = draft.room.rook
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture()
	_pose(t, r, "offer", "left")
	_to(t, HELD_DOWN, 0.3, true)
	_walk(t, wick, STAND + Vector3(-1.24, 0, 0.04), 0.15, Vector3.RIGHT)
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
	_walk(t, wick, DOOR, 0.8, Vector3.RIGHT)
	_pose(t, wick, "paws", "right")
	t.tween_callback(draft._gesture_sound.bind("timber"))
	_pose(t, r, "ready", "right")
	_to(t, AT_SIDE, 0.2)


## Laughing too hard to stay up.
func on_the_mat() -> void:
	var r: Walker = draft.room.rook
	var t: Tween = draft._begin_gesture()
	_walk(t, r, MAT, 0.6, Vector3.RIGHT)
	_pose(t, r, "bend", "right")
	t.tween_interval(0.22)
	_pose(t, r, "sit", "right")
	t.tween_callback(draft._gesture_sound.bind("bedding"))
	_to(t, SAT_EAR, 0.25)
	_pose(t, r, "phone_sit", "right")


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
	_daybreak(13.0)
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
	, 7.5)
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
	await _stage(func(t: Tween):
		_pose(t, wick, "search", "left" if slipper.global_position.x < wick.position.x else "right")
		t.tween_interval(0.35)
		t.tween_callback(func(): carried = slipper)
		t.tween_interval(0.15)
		_pose(t, wick, "", ""))
	await _stage(func(t: Tween):
		t.tween_callback(draft._gesture_sound.bind("paw"))
		_walk(t, wick, DROPS[which] + Vector3(-0.62, 0, -0.05), time, Vector3.RIGHT))
	await _stage(func(t: Tween):
		_pose(t, wick, "search", "right")
		t.tween_interval(0.3)
		t.tween_callback(func():
			carried = null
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
