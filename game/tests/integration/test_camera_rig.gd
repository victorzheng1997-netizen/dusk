extends RefCounted

var _h: Node3D


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func _rig() -> CameraRig:
	_h = load("res://maps/harbour.tscn").instantiate()
	_tree().root.add_child(_h)
	return _h.get_node("CameraRig")


func test_framing():
	var rig := _rig()
	var cam: Camera3D = rig.get_node("Camera")
	var pitch := rad_to_deg(cam.global_rotation.x)
	T.ok(pitch <= -30.0 and pitch >= -35.0, "pitch %.1f" % pitch)
	T.ok(cam.fov >= 25.0 and cam.fov <= 30.0, "fov %.1f" % cam.fov)
	T.ok(cam.current)
	_h.free()


func test_follows_and_clamps():
	var rig := _rig()
	var rook: Walker = _h.get_node("Rook")
	rook.running = true
	rook.input_override = Vector2(1, 0)
	await _ticks(200)
	rook.input_override = Vector2.ZERO
	await _ticks(180)
	T.ok(rook.global_position.x > 12.0, "rook x %.2f" % rook.global_position.x)
	T.ok(absf(rig.global_position.x - rig.limits_x.y) < 0.1, "rig x %.2f" % rig.global_position.x)
	_h.free()


func test_dof_enabled():
	var rig := _rig()
	var attrs = rig.get_node("Camera").attributes
	T.ok(attrs is CameraAttributesPractical)
	T.ok(attrs.dof_blur_far_enabled and attrs.dof_blur_near_enabled)
	_h.free()
