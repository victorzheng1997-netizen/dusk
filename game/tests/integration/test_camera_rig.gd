extends RefCounted

var _h: Node3D


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func _rig() -> CameraRig:
	_h = load("res://maps/harbour.tscn").instantiate()
	_h.run_dialogue = false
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
	_clear_npcs()
	rook.running = true
	rook.input_override = Vector2(1, 0)
	await _ticks(260)
	rook.input_override = Vector2.ZERO
	await _ticks(180)
	T.ok(rook.global_position.x > 19.0, "rook x %.2f" % rook.global_position.x)
	T.ok(absf(rig.global_position.x - rig.limits_x.y) < 0.1, "rig x %.2f" % rig.global_position.x)
	_h.free()


func test_camera_settles_after_a_stop():
	var rig := _rig()
	var goal := rig.global_position
	rig.position.x += 0.0005
	rig._physics_process(1.0 / 60.0)
	T.eq(rig.global_position, goal)
	_h.free()


func test_dof_enabled():
	var rig := _rig()
	var attrs = rig.get_node("Camera").attributes
	T.ok(attrs is CameraAttributesPractical)
	T.ok(attrs.dof_blur_far_enabled and attrs.dof_blur_near_enabled)
	_h.free()


# Final review: Rook stays in frame at the east and west walk bounds.
func test_rook_in_frame_at_bounds():
	for dir in [1.0, -1.0]:
		var rig := _rig()
		var rook: Walker = _h.get_node("Rook")
		_clear_npcs()
		rook.running = true
		rook.input_override = Vector2(dir, 0)
		await _ticks(360)
		rook.input_override = Vector2.ZERO
		await _ticks(120)
		var cam: Camera3D = rig.get_node("Camera")
		var p := cam.unproject_position(rook.global_position + Vector3(0, 0.9, 0))
		var w := cam.get_viewport().get_visible_rect().size.x
		T.ok(p.x > 0.05 * w and p.x < 0.95 * w, "dir %d: rook at %.0f%% of width (x %.1f)" % [dir, 100.0 * p.x / w, rook.global_position.x])
		_h.free()


## Tobias stands in the spawn lane and the lad shuts the east quay; these
## tests are about the camera, so clear the way.
func _clear_npcs() -> void:
	for n in _h.get_node("Npcs").get_children():
		n.set_present(false)


# Look pass 3: a clear tilt-shift, Octopath's diorama look.
# Tilt-shift reads as a miniature without making the whole frame soft
# (Vic, 12-11: 0.12 was too soft).
func test_tilt_shift_is_visible_but_not_soft():
	var rig := _rig()
	var a: CameraAttributesPractical = rig.get_node("Camera").attributes
	T.ok(a.dof_blur_amount >= 0.06 and a.dof_blur_amount <= 0.1, "blur %.2f" % a.dof_blur_amount)
	_h.free()
