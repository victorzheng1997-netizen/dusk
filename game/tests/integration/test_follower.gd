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


# Talking to Tobias from the west put Wick right behind the east lamp post,
# which stands nearer the camera. She now stands clear of it.
func test_stands_clear_of_a_lamp_post():
	_load()
	var rook: Walker = _h.get_node("Rook")
	var wick: Follower = _h.get_node("Wick")
	rook.global_position = Vector3(5.0, 0, 1.0)
	wick.global_position = Vector3(4.0, 0, 1.0)
	await _ticks(2)
	rook.input_override = Vector2(1, 0)
	while rook.global_position.x < HarbourLayout.EAST_LAMP_X + 0.6:
		await _ticks(1)
	rook.input_override = Vector2.ZERO
	await _ticks(120)
	var gap := absf(wick.global_position.x - HarbourLayout.EAST_LAMP_X)
	T.ok(gap >= Follower.POST_CLEAR - 0.1, "wick clear of the post: %.2f" % gap)
	var reach := absf(wick.global_position.x - rook.global_position.x)
	T.ok(reach >= 0.7 and reach <= Follower.POST_REACH + 0.1, "still near Rook: %.2f" % reach)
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


func test_embers_follow_the_tail_when_wick_turns():
	_load()
	var wick := _h.get_node("Wick") as Follower
	var sparks := wick.get_node("Embers") as GPUParticles3D
	T.ok(sparks.local_coords, "no detached spark trail")
	for dir in ["right", "left", "up", "down"]:
		wick.facing = dir
		for frame in range(-1, 4):
			if frame == -1:
				wick._animate(0.0, 0.0)
			else:
				wick._animate(0.05 if frame == 0 else 0.1, wick.walk_speed)
			var sprite := wick.get_node("Sprite") as Sprite3D
			var image := sprite.texture.get_image()
			var x := sparks.position.x * WorldScale.TEXELS_PER_METRE
			var y := sparks.position.y * WorldScale.TEXELS_PER_METRE
			var tx := floori(image.get_width() * 0.5 + (-x if sprite.flip_h else x))
			var ty := floori(image.get_height() - wick.foot_inset_px - y)
			var pixel := image.get_pixel(tx, ty)
			T.ok(pixel.a == 1.0 and pixel.r > 0.85 and pixel.b < 0.6, "%s %d embers start on gold" % [dir, frame])
	_h.free()


func test_story_pose_embers_follow_mirrored_flame():
	_load()
	var wick := _h.get_node("Wick") as Follower
	var sparks := wick.get_node("Embers") as GPUParticles3D
	for dir in ["right", "left"]:
		wick.facing = dir
		for frame in Follower.POSE_FLAMES:
			wick.set_pose(frame)
			var sprite := wick._sprite
			T.eq(sprite.texture.resource_path.get_file(), "pose_%s.png" % frame)
			var image := sprite.texture.get_image()
			var x := sparks.position.x * WorldScale.TEXELS_PER_METRE
			var y := sparks.position.y * WorldScale.TEXELS_PER_METRE
			var tx := floori(image.get_width() * 0.5 + (-x if dir == "left" else x))
			var ty := floori(image.get_height() - wick.foot_inset_px - y)
			var pixel := image.get_pixel(tx, ty)
			T.ok(pixel.a == 1.0 and pixel.r > 0.85 and pixel.b < 0.6, "%s %s flame" % [dir, frame])
	_h.free()


func test_city_and_adult_flames_follow_their_own_art():
	_load()
	var wick := _h.get_node("Wick") as Follower
	var light := wick.get_node("Flame") as OmniLight3D
	var sparks := wick.get_node("Embers") as GPUParticles3D
	for age in ["wick_city", "wick"]:
		wick.set_pose("")
		wick.use_frames("res://art/world/chars/" + age)
		T.eq(wick._lighting.get_shader_parameter("coat"), Walker.WICK_COATS["chars/%s/" % age], age + " fur tint")
		for name in ["", "sit", "sit_blink", "sit_breathe", "sprawl", "happy", "chin", "paws", "sniff"]:
			wick.facing = "up"
			wick.pose_facing = "left"
			wick.set_pose(name)
			var art := wick._sprite.texture.get_image()
			var x := floori(art.get_width() * 0.5 - sparks.position.x * WorldScale.TEXELS_PER_METRE)
			var y := floori(art.get_height() - wick.foot_inset_px - sparks.position.y * WorldScale.TEXELS_PER_METRE)
			var pixel := art.get_pixel(x, y)
			T.ok(pixel.a == 1.0 and pixel.r > 0.85 and pixel.b < 0.6, "%s %s" % [age, name])
			T.eq(light.position, sparks.position + Vector3.UP * 0.04)
	_h.free()
