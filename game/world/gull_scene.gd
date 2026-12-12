class_name GullScene
extends Node
## Story blocking on the east quay. The NPC keeps its interaction point
## at ground level. Its companion double has no collision or talk prompt.

const BOAT := HarbourLayout.GULL_PERCH
const STEPS := HarbourLayout.LANDING
const PERCH := BOAT + Vector3.UP * 1.19
const WAIT := STEPS + Vector3(0.31, 0, 0.39)
const BELOW := STEPS + Vector3(0.22, -0.28, 1.22)
const AWAY := BOAT + Vector3(1.8, 1.7, 3.8)
const WING_BEAT := ["wings_up", "wings_out", "wings_down", "wings_out"]
const BEAT_SECONDS := 0.36

@onready var _wick: Follower = $"../Wick"
@onready var _npc: Npc = $"../Npcs/Gull"
@onready var _boards: Node3D = $"../World/Landing/PlankEnds"
@onready var _rig: CameraRig = $"../CameraRig"
var _bird: Walker
var _shadow: Node3D
var _motion: Tween
var _approach: Tween
var _active := false
var _wick_start: Vector3


func _ready() -> void:
	_npc.get_node("Sprite").position.y += PERCH.y
	_npc.get_node("Shadow").hide()
	_bird = Walker.new()
	_bird.name = "Guide"
	_bird.frames_dir = _npc.frames_dir
	_bird.foot_inset_px = _npc.foot_inset_px
	_bird.player_controlled = false
	_bird.collision_layer = 0
	_bird.collision_mask = 0
	add_child(_bird)
	_bird.set_physics_process(false)
	_shadow = _npc.get_node("Shadow").duplicate() as Node3D
	_bird.add_child(_shadow)
	restore()


func restore() -> void:
	if _active:
		return
	_boards.visible = Game.state.has_flag("quay_steps_searched")
	_boards.position = Vector3.ZERO
	_bird.visible = Game.state.has_flag("gull_befriended") and not _boards.visible
	if _bird.visible:
		_place(WAIT)
		_bird.face_toward(BOAT)
	_bird.set_pose("perch")
	_npc.face_toward(BOAT + Vector3.LEFT)
	_npc.set_pose("perch")
	_npc.get_node("Sprite").show()


func _place(at: Vector3) -> void:
	_bird.global_position = at
	_bird.reset_physics_interpolation()
	_shadow.visible = at.y == 0.0


func cue(action: String) -> void:
	match action:
		"watch":
			_active = true
			_rig.frame_story(BOAT + Vector3(0, -0.08, 0.21), 22, 17.0)
			_npc.face_toward(BOAT + Vector3.LEFT)
			_npc.set_pose("crouch")
			_wick_start = _wick.global_position
			_wick.set_physics_process(false)
			_wick.velocity = Vector3.ZERO
			_wick.face_toward(BOAT)
		"flee":
			_take_off()
			_hop(AWAY, 0.94, 0.48)
		"return":
			_hop(PERCH, 0.86, 0.42)
		"approach":
			_npc.set_pose("perch")
			_start_motion()
			_motion.tween_interval(0.43)
			_motion.tween_callback(_npc.set_pose.bind("search"))
			_motion.tween_interval(0.63)
			_motion.tween_callback(_npc.set_pose.bind("perch"))
			# Wick comes around Rook on the water side.
			var destination := BOAT + Vector3(-0.29, 0, 0.61)
			_wick.face_toward(destination)
			_approach = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_approach.tween_property(_wick, "global_position", destination, 0.74).set_trans(Tween.TRANS_SINE)
			_approach.parallel().tween_method(func(t: float):
				_wick._animate(t - _wick._walk_time, _wick.walk_speed)
			, 0.0, 0.74, 0.74)
			_approach.tween_callback(_wick.face_toward.bind(destination + Vector3.RIGHT))
		"hop":
			_take_off()
			_hop(BOAT + Vector3(0.73, 0, 0.6), 0.54, 0.41)
		"lead":
			_hop(WAIT, 0.77, 0.39)
		"search":
			_active = true
			_rig.frame_story(STEPS + Vector3(-0.16, -0.17, 0.78), 30, 20.5)
			_hop(BELOW, 0.62, 0.17)
			_motion.tween_interval(0.14)
			_motion.tween_callback(_bird.set_pose.bind("peck"))
			_motion.tween_interval(0.17)
			_motion.tween_callback(_bird.set_pose.bind("search"))
			_motion.tween_interval(0.24)
			_motion.tween_callback(_bird.set_pose.bind("peck"))
		"retrieve":
			_retrieve()


func _take_off() -> void:
	_npc.get_node("Sprite").hide()
	_bird.show()
	_place(PERCH)


func _start_motion() -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _beat(seconds: float) -> void:
	var frame := int(seconds / BEAT_SECONDS * WING_BEAT.size()) % WING_BEAT.size()
	if _bird.pose != WING_BEAT[frame]:
		_bird.set_pose(WING_BEAT[frame])


func _hop(to: Vector3, duration: float, lift: float) -> void:
	_start_motion()
	var start := _bird.global_position
	# All acting frames are profiles, even on the routes mostly in depth.
	var profile := Vector3.LEFT if to == PERCH else Vector3.RIGHT
	_bird.face_toward(start + profile)
	# Rapid advance may start the next leg before the first hop lands.
	var airborne := to == PERCH or (to == WAIT and start.y > 0.0)
	var load_time := 0.0 if airborne else 0.08
	if load_time > 0:
		_bird.set_pose("crouch")
		_motion.tween_interval(load_time)
	_motion.tween_callback(_shadow.hide)
	var air_time := duration - load_time
	_motion.tween_method(func(t: float):
		_bird.global_position = start.lerp(to, t) + Vector3.UP * 4.0 * lift * t * (1.0 - t)
		if to != AWAY and t > 0.78:
			if _bird.pose != "land":
				_bird.set_pose("land")
		else:
			_beat(t * air_time)
	, 0.0, 1.0, air_time)
	if to == AWAY:
		# Keep beating over the water for as long as the player reads.
		_motion.tween_callback(_hover.bind(air_time))
		return
	_motion.tween_callback(func():
		_shadow.visible = to.y == 0.0
		_bird.set_pose("crouch")
	)
	_motion.tween_interval(0.10)
	_motion.tween_callback(func():
		_bird.face_toward(to + (Vector3.RIGHT if to == BELOW else Vector3.LEFT))
		_bird.set_pose("search" if to == BELOW else "perch")
	)


func _hover(seconds: float) -> void:
	_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_loops()
	_motion.tween_method(func(t: float):
		_beat(seconds + t * BEAT_SECONDS)
		_bird.global_position = AWAY + Vector3.UP * WorldScale.px(roundi(sin(TAU * t) * 4.0))
	, 0.0, 1.0, BEAT_SECONDS)


func _retrieve() -> void:
	_start_motion()
	# A quick advance can interrupt the descent. Start with the beak down
	# on the boards, then back up the steps with the wood in tow.
	_place(BELOW)
	_bird.face_toward(BELOW + Vector3.RIGHT)
	_bird.set_pose("peck")
	var wood_start := Vector3(0, -0.48, 1.39)
	var end := STEPS + Vector3(-0.54, 0, -0.05)
	_boards.position = wood_start
	_boards.show()
	# Two pulls, with a short pause to find purchase between them.
	var pull := func(t: float):
		_boards.position = wood_start.lerp(Vector3.ZERO, t)
		_bird.global_position = BELOW.lerp(end, t)
	_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(pull, 0.0, 0.41, 0.32)
	_motion.tween_callback(_bird.set_pose.bind("search"))
	_motion.tween_interval(0.11)
	_motion.tween_callback(_bird.set_pose.bind("peck"))
	_motion.tween_method(pull, 0.41, 1.0, 0.38)
	_motion.tween_callback(_shadow.show)
	_motion.tween_callback(_bird.set_pose.bind("search"))
	_motion.tween_interval(0.24)
	_motion.tween_callback(_bird.set_pose.bind("perch"))


func finish() -> void:
	if not _active:
		return
	_active = false
	if _motion:
		_motion.kill()
		_motion = null
	if _approach:
		_approach.kill()
		_approach = null
		# Return Wick behind Rook if the full party prevented a join.
		if not Game.state.has_flag("gull_befriended"):
			_wick.global_position = _wick_start
			_wick.reset_physics_interpolation()
	_wick.set_physics_process(true)
	_rig.release()
	restore()
