extends RefCounted

var _h: Node3D


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _load() -> void:
	_h = load("res://maps/harbour.tscn").instantiate()
	_h.run_dialogue = false
	_tree().root.add_child(_h)


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func test_trails_behind():
	_load()
	var rook: Walker = _h.get_node("Rook")
	var wick: Follower = _h.get_node("Wick")
	rook.input_override = Vector2(1, 0)
	await _ticks(90)
	rook.input_override = Vector2.ZERO
	await _ticks(30)
	var d := Vector2(wick.global_position.x - rook.global_position.x, wick.global_position.z - rook.global_position.z).length()
	T.ok(d >= 0.8 and d <= 1.5, "distance %.2f" % d)
	T.eq(wick.facing, "right")
	_h.free()


func test_follows_round_a_corner():
	_load()
	var rook: Walker = _h.get_node("Rook")
	var wick: Follower = _h.get_node("Wick")
	rook.global_position = Vector3(-4, 0, -2)
	wick.global_position = Vector3(-5, 0, -2)
	await _ticks(2)
	rook.input_override = Vector2(1, 0)
	await _ticks(60)
	var corner_x := rook.global_position.x
	rook.input_override = Vector2(0, 1)
	await _ticks(60)
	# Mid second leg: down the trail, shifted to one side, not cutting the corner.
	T.ok(wick.global_position.z > -1.5, "wick went down the second leg, z %.2f" % wick.global_position.z)
	var off := absf(wick.global_position.x - corner_x)
	T.ok(off > 0.3 and off < 1.0, "wick a little to the side of the trail: %.2f" % off)
	rook.input_override = Vector2.ZERO
	await _ticks(90)
	_assert_beside(rook, wick)
	_h.free()


func test_stands_beside_when_stopped_walking_down():
	_load()
	var rook: Walker = _h.get_node("Rook")
	var wick: Follower = _h.get_node("Wick")
	rook.input_override = Vector2(0, 1)
	await _ticks(60)
	# Walking down, Wick must not be hidden straight behind Rook.
	T.ok(absf(wick.global_position.x - rook.global_position.x) > 0.4, "wick off to the side while walking down")
	rook.input_override = Vector2.ZERO
	await _ticks(90)
	_assert_beside(rook, wick)
	T.eq(wick.facing, rook.facing)
	_h.free()


func _assert_beside(rook: Walker, wick: Follower) -> void:
	var dx := absf(wick.global_position.x - rook.global_position.x)
	var dz := absf(wick.global_position.z - rook.global_position.z)
	T.ok(dx > 0.7 and dx < 1.3 and dz < 0.35, "wick beside rook: dx %.2f dz %.2f" % [dx, dz])


func test_flame_light_exists():
	_load()
	var flame = _h.get_node_or_null("Wick/Flame")
	T.ok(flame is FlickerLight)
	T.ok(flame != null and not flame.shadow_enabled)
	_h.free()
