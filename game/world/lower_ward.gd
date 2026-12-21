extends "res://world/paper_fixtures.gd"
## A local stage beside the cannery. The real walkers and follow camera stay
## at the interaction point for the return, even on a skipped conversation.
const Yard := preload("res://world/ward_set.gd")
const Motion := preload("res://world/ward_motion.gd")
const POST := -3.4

var camera := Camera3D.new()
var cast := Motion.new()
var gate := Node3D.new()
var yard := Yard.new()
var _sound: HarbourSound
var _previous: Camera3D
var _move: Tween
var _swing: Tween


func begin(walk: bool) -> void:
	# A shadow-only ceiling cannot block the exterior sun on Low.
	var exterior := get_parent().get_node_or_null("Lights/Moon") as DirectionalLight3D
	if exterior and exterior.visible:
		exterior.hide()
		tree_exiting.connect(exterior.show, CONNECT_ONE_SHOT)
	position = Vector3(96, 0, 0)
	scenery = self
	_previous = get_viewport().get_camera_3d()
	_sound = get_parent().get_node_or_null("HarbourSound") as HarbourSound
	add_child(yard)
	yard.build()
	yard.audio_active = false
	_build_gate()
	cast.foley = _sound.foley if _sound else null
	add_child(cast)
	cast.build(walk)
	if walk:
		_hold_score(true)
	camera.name = "WardCamera"
	camera.cull_mask = _previous.cull_mask
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = Game.options.graphics != "low"
	focus.dof_blur_far_distance = 17.8
	focus.dof_blur_far_transition = 5.0
	focus.dof_blur_amount = 0.045
	camera.set_meta("preset_focus", 1)
	camera.attributes = focus
	add_child(camera)
	_shot(Vector3(-4.45, 0.28, 0.44), 23, -13, 19)
	camera.make_current()


func _build_gate() -> void:
	# The wall turns out towards the quay. From the bend it hides the pen.
	_box(Vector3(-7.55, 1.32, -1.2), Vector3(2.25, 2.64, 3.75), "quay_wall", "938782")
	_box(Vector3(-7.55, 2.7, -1.2), Vector3(2.42, 0.16, 3.9), "stone_wall", "b3a493")
	_box(Vector3(-5.02, 1.1, -2.28), Vector3(3.18, 2.2, 0.34), "quay_wall", "898386")
	_box(Vector3(-5.02, 2.23, -2.28), Vector3(3.3, 0.15, 0.43), "stone_wall", "a99c89")
	_prop("barrel", -5.98, 0, -1.72)
	_prop("towline", -5.33, 0, -1.46)
	_prop("lead_hooks", -4.62, 1.2, -2.05)
	for z in [-0.72, 1.72]:
		_box(Vector3(POST, 0.76, z), Vector3(0.2, 1.52, 0.2), "planks_quiet", "866453")
		for h in [0.14, 1.35, 1.52]:
			_box(Vector3(POST, h, z), Vector3(0.23, 0.085, 0.23), "repairs", "4b5054")
	_box(Vector3(POST, 0.8, -1.47), Vector3(0.22, 1.6, 1.45), "planks", "78665b")
	_lamp(POST, 1.58, -0.72, 2.1, "storm_lantern")
	gate.name = "YardGate"
	gate.position = Vector3(POST, 0, -0.6)
	add_child(gate)
	scenery = gate
	for z in [0.07, 2.13]:
		_box(Vector3(0, 0.68, z), Vector3(0.1, 1.25, 0.13), "planks", "856c55")
	for h in [0.23, 0.82, 1.2]:
		_box(Vector3(0, h, 1.1), Vector3(0.11, 0.13, 2.18), "planks", "958067")
	for i in 9:
		_box(Vector3(0, 0.68, 0.24 + i * 0.215), Vector3(0.044, 1.07, 0.044), "repairs", "42454d")
	_prop("ward_latch", 0, 0.82, 2.12)
	scenery = self


func _shot(aim: Vector3, pitch: float, yaw: float, lens: float, seconds := 0.0) -> void:
	if _move and _move.is_valid():
		_move.kill()
	var angles := Vector3(-pitch, yaw, 0)
	var eye := aim + Basis.from_euler(angles * PI / 180.0).z * 16.0
	if seconds <= 0:
		camera.position = eye
		camera.rotation_degrees = angles
		camera.fov = lens
		camera.reset_physics_interpolation()
		return
	_move = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(camera, "position", eye, seconds)
	_move.tween_property(camera, "rotation_degrees", angles, seconds)
	_move.tween_property(camera, "fov", lens, seconds)


func cue(id: String) -> void:
	cast.settle()
	match id:
		"open":
			_hold_score(true)
			_swing = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_swing.tween_property(gate, "rotation:y", -1.65, 0.68)
			return
		"enter":
			if _swing and _swing.is_valid():
				_swing.custom_step(1.0)
			_set_under_roof(true)
			yard.audio_active = true
			_shot(Vector3(-0.55, 0.42, 0.3), 25, -5, 22, 1.55)
		"bell":
			_shot(Vector3(1.14, 1.47, -0.36), 20, -4, 24, 0.65)
			yard.ring_bell()
		"drip":
			yard.drip(Vector3(0.4, 0.0, -1.45), 4.84)
			return
		"yard":
			_shot(Vector3(-0.65, 0.16, 0.45), 24, -6, 18, 0.7)
			return
		"stairs":
			_shot(Vector3(0.76, 0.24, -0.28), 24, 8, 19, 0.85)
		"papers":
			_shot(Vector3(-0.56, 0.33, -0.44), 20, 8, 14, 0.6)
		"sightline":
			_shot(Vector3(-1.25, 0.75, -1.18), 36, 39, 19)
			return
		"account":
			_shot(Vector3(-0.56, 0.2, -0.18), 21, 5, 17)
		"point":
			_shot(Vector3(-1.1, 0.48, 0.15), 24, 12, 22, 0.85)
		"bend":
			_shot(Vector3(-4.83, 0.36, 0.33), 23, -9, 17, 0.75)
		"gate":
			_shot(Vector3(-4.12, 0.22, 0.48), 24, -18, 17, 0.8)
		"map":
			_shot(Vector3(-4.36, 0.31, 0.55), 24, -14, 14, 0.65)
		"return":
			_restore_audio()
			return
	cast.cue(id)


func _set_under_roof(on: bool) -> void:
	if is_instance_valid(_sound):
		_sound.set_under_roof(on)


func _hold_score(on: bool) -> void:
	if is_instance_valid(_sound) and is_instance_valid(_sound.score) and _sound.score.has_method("hold"):
		_sound.score.hold(&"ward", on)


func _restore_audio() -> void:
	if is_instance_valid(yard):
		yard.stop_audio()
	_set_under_roof(false)
	_hold_score(false)


func _exit_tree() -> void:
	_restore_audio()


func close() -> void:
	cast.settle()
	_restore_audio()
	if is_instance_valid(_previous):
		_previous.make_current()
	if get_parent():
		get_parent().remove_child(self)
	queue_free()
