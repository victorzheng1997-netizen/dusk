extends "res://world/paper_fixtures.gd"
## A filmed set beside a walkable map. Leave the walkers and follow camera
## where they are, and restore the map light even if the scene is skipped.
const Motion := preload("res://world/ward_motion.gd")

var cast: Motion
var camera := Camera3D.new()
var _previous: Camera3D
var _move: Tween


func _enter(x: float) -> void:
	var exterior := get_parent().get_node_or_null("Lights/Moon") as DirectionalLight3D
	if exterior and exterior.visible:
		exterior.hide()
		tree_exiting.connect(exterior.show, CONNECT_ONE_SHOT)
	position = Vector3(x, 0, 0)
	scenery = self
	_previous = get_viewport().get_camera_3d()


func _camera(camera_name: String, distance: float, transition: float, amount: float) -> CameraAttributesPractical:
	camera.name = camera_name
	if _previous:
		camera.cull_mask = _previous.cull_mask
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = Game.options.graphics != "low"
	focus.dof_blur_far_distance = distance
	focus.dof_blur_far_transition = transition
	focus.dof_blur_amount = amount
	camera.set_meta("preset_focus", 1)
	camera.attributes = focus
	add_child(camera)
	return focus


func close() -> void:
	_finish_move()
	cast.settle()
	if is_instance_valid(_previous):
		_previous.make_current()
	if get_parent():
		get_parent().remove_child(self)
	queue_free()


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
	_move = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_move.set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(camera, "position", eye, seconds)
	_move.tween_property(camera, "rotation_degrees", angles, seconds)
	_move.tween_property(camera, "fov", lens, seconds)


func _finish_move() -> void:
	if _move and _move.is_valid():
		_move.custom_step(60.0)
		_move.kill()
	camera.reset_physics_interpolation()
