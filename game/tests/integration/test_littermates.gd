extends RefCounted
## Scene 1 littermates helper: staggered paths, floor skids, stair climb,
## and safe skip landing in Ada's kitchen.

# The mark in director._feed, just in front of Rook.
const ANCHOR := Vector3(-0.85, 0, -0.85) + Vector3(0, 0, 0.95)
const SPOTS: Array[Vector3] = [
	Vector3(-1.58, 0, -0.05), Vector3(-0.88, 0, -0.37), Vector3(-0.18, 0, -0.1),
	Vector3(-1.23, 0, 0.57), Vector3(-0.41, 0, 0.5),
]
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
	litter.call_in(ANCHOR)
	var pups := litter.pups
	T.eq(pups.size(), Littermates.COUNT)
	T.eq(litter.state, "entering")
	for i in Littermates.COUNT:
		var p := pups[i]
		T.eq(String(p.name), "Litter%d" % i)
		T.eq(p.visible, i == 0, "the first pup leads")
		T.eq(p.texture.resource_path, "res://art/world/chars/litter_%d/idle_right_0.png" % i)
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
	litter.call_in(ANCHOR)
	var pups := litter.pups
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
	h.add_child(litter)

	litter.call_in(ANCHOR)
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
				var spot := SPOTS[i]
				var skid_dir: Vector3 = litter._tracks[i].skid_offset.normalized()
				var overshoot := (p.position - spot).dot(skid_dir)
				if overshoot > 0.15 and p.get_meta("frame") == "paw" and absf(lift_m) < 0.001:
					saw_skid[i] = true
		if litter.state == "gathered":
			break

	T.eq(litter.state, "gathered")
	T.ok(not cues.is_empty(), "paw foley played during entrance")
	for i in Littermates.COUNT:
		T.ok(saw_hop[i], "pup %d hopped during run" % i)
		T.ok(saw_skid[i], "pup %d visibly skidded past its mark" % i)
		var p := litter.pups[i]
		T.ok(p.visible)
		T.ok(p.position.is_equal_approx(SPOTS[i]), "pup %d landed on spot" % i)
		T.eq(p.get_meta("frame"), Littermates.PROFILES[i]["settle_frame"])
		T.eq(p.flip_h, i in [2, 4])

	# All five spots stay countable (>= 0.6 m apart) and above dialogue shade on screen.
	var cam := h.rig.get_node("Camera") as Camera3D
	h.rig.cut_story(Vector3(-1.08, 0.22, 0.35), 32, 18)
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

	# Interrupt call_in mid-flight when some pups are airborne and some are still hidden.
	litter.call_in(ANCHOR)
	litter.step(0.32)
	var cues_before := cues.size()
	litter.land()
	T.eq(cues.size(), cues_before, "land() plays no audio")
	T.eq(litter.state, "gathered")
	for i in Littermates.COUNT:
		var p := litter.pups[i]
		T.ok(p.visible)
		T.ok(p.position.is_equal_approx(SPOTS[i]))
		T.eq(p.get_meta("frame"), Littermates.PROFILES[i]["settle_frame"])
		_near(p.get_node("Shadow").global_position.y, 0.02, 0.001)

	# Idle hops resume without another paw sound or a change of mark.
	for _t in 105:
		litter.step(1.0 / 60.0)
	T.ok(litter.pups[0].position.y > 0)
	T.eq(cues.size(), cues_before)
	for _t in 10:
		litter.step(1.0 / 60.0)
	T.ok(litter.pups[0].position.is_equal_approx(SPOTS[0]))
	_done()


func test_scatter_climbs_stairs_clear_of_bannister_and_hides():
	var h := await _enter_kitchen()
	var litter := Littermates.new()
	h.add_child(litter)

	litter.call_in(ANCHOR)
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
	for i in Littermates.COUNT:
		T.ok(climbed[i], "pup %d climbed the stairs" % i)
		T.ok(not litter.pups[i].visible, "pup %d hid at top of stairs" % i)
	_done()
