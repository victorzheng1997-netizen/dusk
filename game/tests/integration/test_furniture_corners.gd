extends RefCounted
## Rook stood still at the end of Ada's kitchen table on a real playthrough,
## turning to every press. The capsule rested on the floor with the table's
## corner inside it by the physics safe margin (x -3.275, z 2.029).

var tree := Engine.get_main_loop() as SceneTree


func _walk(rook: Walker, action: String, frames: int) -> float:
	var from := rook.position
	Input.action_press(action)
	for i in frames:
		await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame
	return rook.position.distance_to(from)


func _open_cottage() -> Harbour:
	Game.save_path = "user://test_furniture_corners.json"
	Game.busy = false
	Game.new_game()
	for f in ["prologue_pending", "funeral_pending", LongOpening.FLAG, LongOpening.FED, "morning_began", "packed_ticket"]:
		Game.state.set_flag(f)
	T.eq(Game.travel("cottage", Vector3(0, 0, 0.25), Vector2.DOWN), OK)
	await tree.scene_changed
	return tree.current_scene as Harbour


func _close() -> void:
	tree.current_scene.free()
	DirAccess.remove_absolute(Game.save_path)


func test_rook_walks_off_the_kitchen_table_corner():
	var h := await _open_cottage()
	for action in ["move_right", "move_down", "move_left"]:
		h.rook.position = Vector3(-3.274987, 0.00094, 2.028974)
		h.rook.velocity = Vector3.ZERO
		await tree.physics_frame
		T.ok(await _walk(h.rook, action, 20) > 0.5, action)
	_close()

