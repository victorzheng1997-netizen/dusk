extends RefCounted
## Scene 1 littermates helper: staggered paths, floor skids, stair climb,
## safe skip landing, custom anchor clamping and cleanup in Ada's kitchen.

const SAVE := "user://test_littermates.json"
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var path := Game.save_path
var busy := Game.busy


func _near(a: float, b: float, eps := 0.002, msg := "") -> void:
	T.ok(absf(a - b) <= eps, "%s: %s != %s" % [msg, a, b])


func _enter_kitchen() -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	T.eq(Game.travel("cottage", Vector3(3.2, 0.0, 1.6), Vector2.LEFT), OK)
	await tree.scene_changed
	await tree.physics_frame
	return tree.current_scene as Harbour


func _done() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func test_five_littermates_spawn_with_supplied_sprites_and_no_colliders():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	h.add_child(litter)
	var pups := litter.spawn()
	T.eq(pups.size(), Littermates.COUNT)
	T.eq(litter.state, "idle")
	for i in Littermates.COUNT:
		var p := pups[i]
		T.eq(String(p.name), "Litter%d" % i)
		T.ok(not p.visible, "hidden before whistle")
		T.eq(p.texture.resource_path, "res://art/world/chars/litter_%d/idle_down_0.png" % i)
		T.eq(p.layers, 1 | Walker.CHAR_LAYER)
		T.eq(p.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		T.eq(p.find_children("*", "CollisionObject3D", true, false), [])
		T.ok(not h.npcs().has(p))
		var shadow := p.get_node_or_null("Shadow") as MeshInstance3D
		T.ok(shadow != null, "contact shadow present")
		_near(shadow.position.y, 0.02, 0.001, "shadow on floor")
		T.ok(p.get_node_or_null("Flame") is OmniLight3D, "tail flame light present")
	_done()


func test_each_pose_lights_its_own_tail_on_both_sides():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	h.add_child(litter)
	var pups := litter.spawn()
	for i in pups.size():
		var p := pups[i]
		var light := p.get_node("Flame") as OmniLight3D
		for frame in Littermates.FRAME_FILES:
			for left in [false, true]:
				litter._set_frame(p, frame, left)
				var tex := p.texture
				T.eq(tex.resource_path, "%s/%s" % [Littermates.PUP_DIR % i, Littermates.FRAME_FILES[frame]])
				T.eq(tex, p.material_override.get_shader_parameter("tex"))
				T.eq(p.flip_h, left)
				var tip := light.position * WorldScale.TEXELS_PER_METRE
				var x := floori(tex.get_width() * 0.5 + (-tip.x if left else tip.x))
				var y := floori(tex.get_height() - Littermates.FOOT_PX - tip.y)
				var color := tex.get_image().get_pixel(x, y).to_html()
				T.ok(color in ["f8c786ff", "eea964ff"], "%s %s left=%s light at %d,%d on %s" % [p.name, frame, left, x, y, color])
	_done()


func test_staggered_entrances_distinct_paths_and_skid_overshoot():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	var cues: Array[String] = []
	litter.sound_callback = func(cue: String): cues.append(cue)
	litter.idle_fidgets = false
	h.add_child(litter)
	var gathered_count := [0]
	litter.gathered.connect(func(): gathered_count[0] += 1)

	litter.call_in()
	T.eq(litter.state, "entering")
	T.ok(litter.is_moving())
	# Staggered visibility checks.
	litter.step(0.05)
	T.ok(litter.pups[0].visible and not litter.pups[1].visible and not litter.pups[4].visible)
	litter.step(0.15)  # t = 0.20
	T.ok(litter.pups[1].visible and not litter.pups[2].visible)
	litter.step(0.10)  # t = 0.30: pup 2 starts on stair tread 3
	T.ok(litter.pups[2].visible)
	T.ok(litter.pups[2].position.y > 0.7, "pup 2 enters down the stairs")

	# Track skid overshoot, whole-texel lift and shadow grounding across the full entrance.
	var saw_skid := [false, false, false, false, false]
	var saw_hop := [false, false, false, false, false]
	for _tick in 150:
		litter.step(1.0 / 60.0)
		for i in Littermates.COUNT:
			var p := litter.pups[i]
			if not p.visible:
				continue
			var shadow := p.get_node("Shadow") as Node3D
			var feet_y: float = litter._tracks[i]["feet"].y
			_near(shadow.global_position.y, feet_y + 0.02, 0.002, "shadow grounded pup %d" % i)
			if litter.state == "entering":
				var lift_m := p.position.y - feet_y
				var lift_px := lift_m * WorldScale.TEXELS_PER_METRE
				_near(lift_px, roundf(lift_px), 0.01, "whole-texel hop")
				if lift_px >= 1.5:
					saw_hop[i] = true
				var spot := Littermates.DEFAULT_SPOTS[i]
				var skid_dir: Vector3 = Littermates.PROFILES[i]["skid_offset"].normalized()
				var overshoot := (p.position - spot).dot(skid_dir)
				if overshoot > 0.15 and p.get_meta("frame") == "paw" and absf(lift_m) < 0.001:
					saw_skid[i] = true
		if litter.state == "gathered":
			break

	T.eq(litter.state, "gathered")
	T.eq(gathered_count[0], 1)
	T.ok(not cues.is_empty(), "paw foley played during entrance")
	for i in Littermates.COUNT:
		T.ok(saw_hop[i], "pup %d hopped during run" % i)
		T.ok(saw_skid[i], "pup %d visibly skidded past its mark" % i)
		var p := litter.pups[i]
		T.ok(p.visible)
		T.ok(p.position.is_equal_approx(Littermates.DEFAULT_SPOTS[i]), "pup %d landed on spot" % i)
		T.eq(p.get_meta("frame"), Littermates.PROFILES[i]["settle_frame"])
		T.eq(p.flip_h, Littermates.PROFILES[i]["settle_left"])

	# All five spots stay countable (>= 0.6 m apart) and above dialogue shade on screen.
	var cam := h.rig.get_node("Camera") as Camera3D
	h.rig.global_position = h.rig._goal()
	for i in Littermates.COUNT:
		for j in range(i + 1, Littermates.COUNT):
			T.ok(litter.pups[i].position.distance_to(litter.pups[j].position) >= 0.6, "pups %d and %d distinct" % [i, j])
		var local := cam.global_transform.affine_inverse() * litter.pups[i].global_position
		var scale := 180.0 / (tan(deg_to_rad(cam.fov) * 0.5) * -local.z)
		var screen := Vector2(320.0 + local.x * scale, 180.0 - local.y * scale)
		T.ok(screen.x > 60.0 and screen.x < 580.0, "pup %d on screen x=%d" % [i, screen.x])
		T.ok(screen.y > 40.0 and screen.y < 262.0, "pup %d clears dialogue shade y=%d" % [i, screen.y])
	_done()


func test_safe_skip_lands_cleanly_without_audio_or_late_motion():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	var cues: Array[String] = []
	litter.sound_callback = func(cue: String): cues.append(cue)
	h.add_child(litter)
	var gathered_count := [0]
	var scattered_count := [0]
	litter.gathered.connect(func(): gathered_count[0] += 1)
	litter.scattered.connect(func(): scattered_count[0] += 1)

	# Interrupt call_in mid-flight when some pups are airborne and some are still hidden.
	litter.call_in()
	litter.step(0.32)
	var cues_before := cues.size()
	litter.land()
	T.eq(cues.size(), cues_before, "land() plays no audio")
	T.eq(litter.state, "gathered")
	T.eq(gathered_count[0], 1)
	for i in Littermates.COUNT:
		var p := litter.pups[i]
		T.ok(p.visible)
		T.ok(p.position.is_equal_approx(Littermates.DEFAULT_SPOTS[i]))
		T.eq(p.get_meta("frame"), Littermates.PROFILES[i]["settle_frame"])
		_near(p.get_node("Shadow").global_position.y, 0.02, 0.001)

	# Repeated land() is idempotent and does not re-emit gathered.
	litter.land()
	T.eq(gathered_count[0], 1)

	# Step into an idle fidget, then land() snaps it cleanly back to the resting pose.
	for _t in 105:
		litter.step(1.0 / 60.0)
	litter.land()
	for i in Littermates.COUNT:
		T.ok(litter.pups[i].position.is_equal_approx(Littermates.DEFAULT_SPOTS[i]))
		T.eq(litter.pups[i].get_meta("frame"), Littermates.PROFILES[i]["settle_frame"])

	# Interrupt scatter mid-flight with land().
	litter.scatter()
	litter.step(0.20)
	cues_before = cues.size()
	litter.land()
	T.eq(cues.size(), cues_before, "scatter land() plays no audio")
	T.eq(litter.state, "scattered")
	T.eq(scattered_count[0], 1)
	for p in litter.pups:
		T.ok(not p.visible, "hidden after landed stair exit")
	# Subsequent ticks never revive a skipped entrance or scatter.
	litter.step(1.0)
	T.eq(litter.state, "scattered")
	for p in litter.pups:
		T.ok(not p.visible)
	_done()


func test_scatter_climbs_stairs_clear_of_bannister_and_hides():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	litter.idle_fidgets = false
	h.add_child(litter)
	var scattered_count := [0]
	litter.scattered.connect(func(): scattered_count[0] += 1)

	litter.call_in()
	litter.land()
	litter.scatter()
	T.eq(litter.state, "scattering")
	var climbed := [false, false, false, false, false]
	for _tick in 150:
		litter.step(1.0 / 60.0)
		for i in Littermates.COUNT:
			var p := litter.pups[i]
			if not p.visible:
				continue
			var feet: Vector3 = litter._tracks[i]["feet"]
			if feet.y < 0.05:
				# On the floor, never clip into the stairs solid (x >= 3.925 and z <= 0.44).
				T.ok(feet.x < 3.925 or feet.z > 0.44, "pup %d clears stairs bannister at %s" % [i, feet])
			elif feet.y > 0.5:
				climbed[i] = true
		if litter.state == "scattered":
			break

	T.eq(litter.state, "scattered")
	T.eq(scattered_count[0], 1)
	for i in Littermates.COUNT:
		T.ok(climbed[i], "pup %d climbed the stairs" % i)
		T.ok(not litter.pups[i].visible, "pup %d hid at top of stairs" % i)
	_done()


func test_custom_anchor_clamps_clear_of_furniture_and_stays_countable():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	h.add_child(litter)
	# Rook's bottles position by the hutch, pinched between hutch, desk and table.
	litter.call_in(Vector3(-4.6, 0.0, -2.1))
	litter.land()
	for i in Littermates.COUNT:
		var pos := litter.pups[i].position
		T.ok(Littermates.ROOM_BOUNDS.has_point(Vector2(pos.x, pos.z)), "pup %d inside room: %s" % [i, pos])
		for box in Littermates.OBSTACLES:
			T.ok(not box.grow(-0.01).has_point(Vector2(pos.x, pos.z)), "pup %d clear of %s at %s" % [i, box, pos])
		for j in range(i + 1, Littermates.COUNT):
			T.ok(pos.distance_to(litter.pups[j].position) >= 0.50, "custom spots %d and %d spaced" % [i, j])
	_done()


func test_cleanup_removes_all_nodes_and_is_idempotent():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	h.add_child(litter)
	litter.call_in()
	litter.step(0.4)
	litter.cleanup()
	T.eq(litter.pups, [])
	T.eq(litter.get_child_count(), 0)
	T.eq(litter.state, "idle")
	# Safe to step and call cleanup/land again after cleanup.
	litter.step(0.5)
	litter.land()
	litter.cleanup()
	T.eq(litter.state, "idle")
	_done()


func test_face_toward_and_rapid_retrigger_stay_consistent():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	litter.idle_fidgets = false
	h.add_child(litter)
	# Retrigger call_in mid-flight, then scatter mid-flight before all pups appear.
	litter.call_in()
	litter.step(0.20)
	litter.call_in()
	litter.step(0.10)
	litter.scatter()
	litter.land()
	T.eq(litter.state, "scattered")
	for p in litter.pups:
		T.ok(not p.visible)

	# Gather again, turn toward east wall, verify all side-profile pups flip right.
	litter.call_in()
	litter.land()
	litter.face_toward(Vector3(5.0, 0.0, -0.3))
	for p in litter.pups:
		T.ok(not p.flip_h, "faces east toward point")
	# Custom visible scatter stays inside room and visible.
	litter.scatter(Vector3(3.2, 0.0, 1.4), false)
	litter.land()
	T.eq(litter.state, "scattered")
	for p in litter.pups:
		T.ok(p.visible)
		T.ok(Littermates.ROOM_BOUNDS.has_point(Vector2(p.position.x, p.position.z)))
	_done()
