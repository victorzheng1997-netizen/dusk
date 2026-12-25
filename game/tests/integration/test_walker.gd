extends RefCounted

var _h: Node3D


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _rook(at = null) -> Walker:
	_h = load("res://maps/harbour.tscn").instantiate()
	_h.run_dialogue = false
	_tree().root.add_child(_h)
	var r: Walker = _h.get_node("Rook")
	if at != null:
		r.global_position = at
		r.reset_physics_interpolation()
	return r


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func _done() -> void:
	_h.free()


func test_walks_right_at_speed():
	var r := _rook()
	var x0 := r.global_position.x
	r.input_override = Vector2(1, 0)
	await _ticks(60)
	var dx := r.global_position.x - x0
	T.ok(dx > 2.6 and dx < 3.3, "moved %.2f" % dx)
	T.eq(r.facing, "right")
	_done()


func test_diagonal_not_faster():
	var r := _rook()
	r.input_override = Vector2(1, 1)
	await _ticks(60)
	var v := Vector2(r.velocity.x, r.velocity.z).length()
	T.ok(v <= r.walk_speed + 0.01, "speed %.2f" % v)
	_done()


func test_run_is_faster():
	var r := _rook()
	var x0 := r.global_position.x
	r.running = true
	r.input_override = Vector2(1, 0)
	await _ticks(60)
	T.ok(r.global_position.x - x0 >= 4.5, "ran %.2f" % (r.global_position.x - x0))
	_done()


func test_stops_at_quay_edge():
	var r := _rook(Vector3(-8, 0, 1))
	r.input_override = Vector2(0, 1)
	await _ticks(120)
	T.ok(r.global_position.z <= HarbourLayout.QUAY_EDGE_Z, "z %.2f" % r.global_position.z)
	T.ok(absf(r.global_position.y) < 0.05, "y %.2f" % r.global_position.y)
	_done()


func test_can_walk_to_pier_end():
	var r := _rook()
	r.input_override = Vector2(1, 0)
	while r.global_position.x < 4.0:
		await _ticks(1)
	r.input_override = Vector2(0, 1)
	await _ticks(300)
	T.ok(r.global_position.z >= HarbourLayout.PIER_END_Z - 1.0, "z %.2f" % r.global_position.z)
	T.ok(r.global_position.y > -0.3, "y %.2f" % r.global_position.y)
	_done()


func test_blocked_by_inn():
	var r := _rook(Vector3(-9, 0, -3))
	r.input_override = Vector2(0, -1)
	await _ticks(120)
	T.ok(r.global_position.z >= -4.0 - 0.35, "z %.2f" % r.global_position.z)
	_done()


func test_facing_follows_dominant_axis():
	var r := _rook()
	r.input_override = Vector2(0.3, -1)
	await _ticks(5)
	T.eq(r.facing, "up")
	r.input_override = Vector2(-1, 0.2)
	await _ticks(5)
	T.eq(r.facing, "left")
	_done()


func test_dev_walk_parses():
	T.eq(Walker.parse_walk("R40,D20,U10"), [[Vector2(1, 0), 40], [Vector2(0, 1), 20], [Vector2(0, -1), 10]])
	T.eq(Walker.parse_walk("bad"), [])


func test_missing_frames_fall_back_to_idle():
	var w := Walker.new()
	w.frames_dir = "res://art/world/chars/rook"
	w.player_controlled = false
	_tree().root.add_child(w)
	var idle: Texture2D = load("res://art/world/chars/rook/idle_right_0.png")
	T.eq(w._frame("run", "right", 2), idle, "unknown frame uses idle of that direction")
	var bare := Walker.new()
	bare.player_controlled = false
	_tree().root.add_child(bare)
	T.ok(bare.get_node("Sprite").texture != null, "no frames at all still shows something")
	w.free()
	bare.free()


# Final review: the hill must be sealed at the back.
func test_cannot_fall_off_the_hill():
	var r := _rook(Vector3(-20, 0, -3))
	r.input_override = Vector2(0, -1)
	await _ticks(900)
	T.ok(r.global_position.y > -0.1, "y %.2f" % r.global_position.y)
	T.ok(r.global_position.z > -22.0, "z %.2f" % r.global_position.z)
	_done()


# Final review: the path stairs are climbable from the front.
func test_can_climb_the_stairs():
	var r := _rook(Vector3(0, 0, -3))
	r.input_override = Vector2(0, -1)
	await _ticks(600)
	T.ok(r.global_position.y > 3.0, "y %.2f z %.2f" % [r.global_position.y, r.global_position.z])
	_done()


# Final review: no walk cycle while pressing into a wall.
func test_idle_frame_when_pushing_a_wall():
	var r := _rook(Vector3(-8, 0, 1))
	r.input_override = Vector2(0, 1)
	await _ticks(120)
	var idle: Texture2D = load("res://art/world/chars/rook/idle_down_0.png")
	T.eq(r.get_node("Sprite").texture, idle)
	_done()


# Terraces: the retaining wall stops you; only the stairs go up.
func test_terrace_wall_blocks():
	var r := _rook(Vector3(-20, 0, -6))
	r.input_override = Vector2(0, -1)
	await _ticks(180)
	T.ok(r.global_position.y < 0.2 and r.global_position.z > -9.5, "y %.2f z %.2f" % [r.global_position.y, r.global_position.z])
	_done()


func test_climbs_to_the_top_terrace():
	var r := _rook(Vector3(0, 0, -3))
	r.input_override = Vector2(0, -1)
	await _ticks(600)
	T.ok(r.global_position.y > 3.9 and r.global_position.z < -16.0, "y %.2f z %.2f" % [r.global_position.y, r.global_position.z])
	_done()


func test_busy_ignores_keyboard():
	var r := _rook()
	var x0 := r.global_position.x
	Game.busy = true
	Input.action_press("move_right")
	await _ticks(30)
	Input.action_release("move_right")
	Game.busy = false
	T.ok(absf(r.global_position.x - x0) < 0.05, "moved %.2f while busy" % (r.global_position.x - x0))
	_done()


func test_keyboard_moves_when_not_busy():
	Game.busy = false  # An earlier test may have left it on.
	var r := _rook()
	var x0 := r.global_position.x
	Input.action_press("move_right")
	await _ticks(30)
	Input.action_release("move_right")
	T.ok(r.global_position.x - x0 > 0.5, "moved %.2f" % (r.global_position.x - x0))
	_done()


func test_facing_vec_follows_diagonal():
	var r := _rook()
	r.input_override = Vector2(1, -1)
	await _ticks(20)
	T.ok(r.facing_vec.is_equal_approx(Vector2(1, -1).normalized()), "facing_vec %s" % r.facing_vec)
	T.ok(r.facing == "right" or r.facing == "up", r.facing)
	_done()


func test_face_toward():
	var r := _rook()
	r.face_toward(r.global_position + Vector3(0, 0, -3))
	T.eq(r.facing, "up")
	T.ok(r.facing_vec.is_equal_approx(Vector2(0, -1)), "facing_vec %s" % r.facing_vec)
	r.face_toward(r.global_position + Vector3(-2, 0, 0.5))
	T.eq(r.facing, "left")
	_done()


# A conversation or menu stops Rook where they stand. Easing off would carry
# a running Rook almost half a metre into whoever they spoke to.
func test_stops_dead_when_a_dialogue_opens():
	var r := _rook()
	Input.action_press("move_right")
	Input.action_press("run")
	await _ticks(40)
	Game.busy = true
	var x0 := r.global_position.x
	await _ticks(30)
	var slid := r.global_position.x - x0
	Input.action_release("move_right")
	Input.action_release("run")
	Game.busy = false
	T.ok(slid < 0.02, "slid %.2f m" % slid)
	_done()


func test_still_eases_to_a_stop_when_the_key_is_let_go():
	var r := _rook()
	Input.action_press("move_right")
	await _ticks(40)
	Input.action_release("move_right")
	var x0 := r.global_position.x
	await _ticks(30)
	T.ok(r.global_position.x - x0 > 0.05, "eased %.2f m" % (r.global_position.x - x0))
	_done()


## Holding Run as a scene opens used to carry Rook past the mark and back.
func test_a_staged_step_walks_even_while_run_is_held():
	var r := _rook(Vector3(0, 0.05, 2.0))
	r.running = true
	var from := r.position
	var t := r.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	r.step_to(t, from + Vector3(1.5, 0, 0))
	var furthest := 0.0
	while t.is_running():
		await _tree().physics_frame
		furthest = maxf(furthest, r.position.x - from.x)
	T.ok(furthest < 1.55, "went %.2f of 1.5" % furthest)
	T.ok(absf(r.position.x - from.x - 1.5) < 0.01)
	_done()
