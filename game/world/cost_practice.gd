extends "res://world/paper_fixtures.gd"
## Chapter 7 ending cutaway (Follow the van): evening at Greyhallow Practice.
## Dedicated 3D set added directly under Harbour, keeping the walkable map
## and follow camera untouched. Opens on Kit setting the 2 am alarm beside
## two open carriers at the radiator, plays the eye-drop bottle branches,
## and closes on Wick resting her chin in Kit's hand.

const FOOT_Y := -8.0 / WorldScale.TEXELS_PER_METRE
const WALK_STEP_S := 1.0 / Walker.WALK_FPS
const TABLE_Y := 0.83
const CLOCK_AT := Vector3(0.49, TABLE_Y, -1.42)
const BOTTLE_DESK := Vector3(1.04, TABLE_Y, -1.10)
const BOTTLE_LAMP := Vector3(0.26, TABLE_Y + 0.05, -0.22)

var camera := Camera3D.new()
var actors := {}

var _sprites := {}
var _cast_materials := {}
var _previous: Camera3D
var _move: Tween
var _tweens: Array[Tween] = []
var _clock: Sprite3D
var _chair: Sprite3D
var _bottle: Node3D
var _bottle_cap: MeshInstance3D
var _bottle_seal: MeshInstance3D
var _wick_light: OmniLight3D
var _wick_idle := "sit"
var _wick_flip := false
var _elapsed := 0.0
var _built := false


func begin() -> void:
	# A shadow-only ceiling cannot block the exterior sun on Low.
	var exterior := get_parent().get_node_or_null("Lights/Moon") as DirectionalLight3D
	if exterior and exterior.visible:
		exterior.hide()
		tree_exiting.connect(exterior.show, CONNECT_ONE_SHOT)
	position = Vector3(132, 0, 0)
	scenery = self
	var vp := get_viewport()
	_previous = vp.get_camera_3d() if vp else null
	if not _built:
		_build_room()
		_build_radiator_and_carriers()
		_build_desk_and_props()
		_build_cast()
		_build_sun_block()
		_build_camera()
		_built = true
	_reset_initial_state()
	_shot(Vector3(-0.32, 0.34, -0.82), 23.0, -6.0, 20.5)
	camera.make_current()
	set_process(true)


func cue(id: String) -> void:
	if not _built:
		return
	settle()
	match id:
		"drops":
			_cue_drops()
		"watch":
			_cue_watch()
		"pass":
			_cue_pass()
		"seal":
			_cue_seal()
		"chair":
			_cue_chair()
		"chin":
			_cue_chin()


func settle() -> void:
	if _move and _move.is_valid():
		_move.custom_step(60.0)
		_move.kill()
		_move = null
	var active := _tweens.duplicate()
	_tweens.clear()
	for t in active:
		if is_instance_valid(t) and t.is_valid():
			t.custom_step(60.0)
			t.kill()
	for id in actors:
		var holder: Node3D = actors[id]
		if is_instance_valid(holder):
			holder.position.y = 0.0
			holder.reset_physics_interpolation()
		var sp: Sprite3D = _sprites.get(id)
		if is_instance_valid(sp):
			sp.position.y = FOOT_Y
			sp.reset_physics_interpolation()
	for node in [camera, _chair, _clock, _bottle, _bottle_cap, _bottle_seal]:
		if is_instance_valid(node):
			node.reset_physics_interpolation()


func close() -> void:
	settle()
	set_process(false)
	if is_instance_valid(_previous):
		_previous.make_current()
	if get_parent():
		get_parent().remove_child(self)
	queue_free()


func _process(delta: float) -> void:
	for i in range(_tweens.size() - 1, -1, -1):
		var t := _tweens[i]
		if not is_instance_valid(t) or not t.is_valid():
			_tweens.remove_at(i)
	if _wick_idle == "" or not _tweens.is_empty() or not _sprites.has("wick"):
		return
	_elapsed += delta
	if _wick_idle == "sit":
		var cycle := fmod(_elapsed, 4.6)
		var frame := "pose_sit_blink" if cycle < 0.12 else ("pose_sit_breathe" if cycle < 2.2 else "pose_sit")
		_set_frame("wick", frame, _wick_flip)


# --- Cues -------------------------------------------------------------------


func _cue_drops() -> void:
	_wick_idle = ""
	_shot(Vector3(0.54, 0.56, -0.92), 20.0, -3.0, 15.0, 0.65)
	_set_frame("kit", "pose_take", true)
	_set_frame("rook", "pose_ready", false)
	var base := Vector3(0.82, TABLE_Y + 0.22, -0.44)
	_bottle.position = base
	_bottle.rotation = Vector3.ZERO
	_bottle_cap.position = Vector3(0, 0.155, 0)
	_bottle_seal.visible = true
	_bottle_seal.position = Vector3(0, 0.125, 0)
	var bt := _new_tween()
	bt.tween_property(_bottle, "rotation:z", 0.18, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", -0.16, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", 0.14, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	var wt := _new_tween()
	wt.tween_callback(_set_frame.bind("wick", "pose_alert", false))
	wt.tween_interval(0.36)
	wt.tween_callback(func():
		_wick_flip = false
		_wick_idle = "sit"
		_elapsed = 0.6
		_set_frame("wick", "pose_listen", false))


func _cue_watch() -> void:
	_shot(Vector3(0.42, 0.44, -0.78), 21.0, -4.0, 16.5, 0.55)
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	t.tween_property(_bottle, "position", BOTTLE_DESK, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.25)
	t.tween_interval(0.14)
	t.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	_set_frame("rook", "idle_right_0", false)


func _cue_pass() -> void:
	_shot(Vector3(0.32, 0.58, -0.94), 19.0, 2.0, 14.5, 0.55)
	_walk_actor("rook", Vector3(-0.08, 0.0, -0.34), 0.34, "pose_reach", false)
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("kit", "pose_take", true))
	t.tween_interval(0.18)
	t.tween_property(_bottle, "position", BOTTLE_LAMP, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	t.tween_callback(_set_frame.bind("rook", "pose_study_0", false))
	t.tween_property(_bottle, "rotation:z", 0.24, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle, "rotation:z", -0.18, 0.24).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle, "rotation:z", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func _cue_seal() -> void:
	_shot(Vector3(0.28, 0.58, -0.94), 19.0, 3.0, 13.8, 0.42)
	_bottle.position = BOTTLE_LAMP
	_bottle.rotation = Vector3.ZERO
	_bottle_seal.visible = true
	_bottle_seal.position = Vector3(0, 0.125, 0)
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("rook", "pose_study_1", false))
	t.tween_property(_bottle, "rotation:z", -0.14, 0.14).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle_cap, "position:y", 0.185, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bottle_seal, "position", Vector3(0.07, 0.05, 0.05), 0.16)
	t.tween_callback(_bottle_seal.hide)
	t.tween_property(_bottle_cap, "position:y", 0.16, 0.12).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.14)
	t.tween_callback(_set_frame.bind("rook", "pose_reach", false))
	t.tween_property(_bottle, "position", BOTTLE_DESK, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_set_frame.bind("rook", "idle_right_0", false))


func _cue_chair() -> void:
	_wick_idle = ""
	_shot(Vector3(0.42, 0.34, -0.52), 22.0, -5.0, 18.5, 0.72)
	# Kit checks the alarm clock once more.
	var kt := _new_tween()
	kt.tween_callback(_set_frame.bind("kit", "pose_take", true))
	kt.tween_property(_clock, "rotation:z", 0.06, 0.14).set_trans(Tween.TRANS_SINE)
	kt.tween_property(_clock, "rotation:z", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	kt.tween_interval(0.18)
	kt.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	# Rook steps to the ladder-back chair and pulls it up beside the desk.
	var rook: Node3D = actors.rook
	var grab := Vector3(2.15, 0.0, 0.24)
	var seat := Vector3(-1.03, 0.0, -0.02)
	var chair_to := Vector3(-0.62, 0.0, -0.36)
	var rt := _new_tween()
	rt.tween_property(rook, "position", grab, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rt.tween_interval(0.08)
	rt.tween_property(_chair, "position", chair_to, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rt.parallel().tween_property(rook, "position", seat, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var anim := _new_tween()
	for i in 4:
		anim.tween_callback(_set_frame.bind("rook", "walk_right_%d" % (i % 4), false))
		anim.tween_interval(0.11)
	anim.tween_callback(_set_frame.bind("rook", "pose_reach", false))
	anim.tween_interval(0.08)
	for i in 5:
		anim.tween_callback(_set_frame.bind("rook", "walk_right_%d" % (i % 4), true))
		anim.tween_interval(0.112)
	anim.tween_callback(_set_frame.bind("rook", "pose_ready", false))
	var wt := _new_tween()
	wt.tween_interval(0.42)
	wt.tween_callback(func():
		_wick_flip = false
		_wick_idle = "sit"
		_elapsed = 0.8
		_set_frame("wick", "pose_listen", false))


func _cue_chin() -> void:
	_wick_idle = ""
	_shot(Vector3(0.24, 0.44, -0.44), 20.5, -7.5, 15.2, 0.88)
	# Kit reaches a hand down without turning her head.
	var kt := _new_tween()
	kt.tween_interval(0.18)
	kt.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	var ks: Sprite3D = _sprites.kit
	kt.tween_property(ks, "position:y", FOOT_Y - 0.025, 0.26).set_trans(Tween.TRANS_SINE)
	# Wick crosses to Kit's side and rests her chin in Kit's hand.
	_walk_actor("wick", Vector3(0.68, 0.0, -0.42), 0.72, "pose_lower", false, 0.14)
	var wt := _new_tween()
	wt.tween_interval(0.92)
	wt.tween_callback(func():
		_wick_flip = false
		_set_frame("wick", "pose_chin", false))
	_set_frame("rook", "idle_right_0", false)


# --- Set construction -------------------------------------------------------


func _build_room() -> void:
	# Evening practice room: cool sage whitewash, timber floor and trim.
	_box(Vector3(0, -0.21, 0), Vector3(10.6, 0.42, 8.4), "planks_quiet", "b5977a").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0, 2.05, -3.26), Vector3(11.1, 4.1, 0.32), "whitewash", "8ea89c")
	for side in [-1, 1]:
		var x: float = side * 5.25
		_box(Vector3(x + side * 0.14, 1.9, 0), Vector3(0.28, 3.8, 6.8), "whitewash", "86a095")
		for y in [0.1, 1.0, 3.5]:
			_box(Vector3(x, y, 0), Vector3(0.16, 0.14, 6.8), "planks", "6a4a3c")
		for z in [-3.05, 0.0, 3.0]:
			_box(Vector3(x, 1.85, z), Vector3(0.22, 3.7, 0.24), "planks", "583c32")
	for y in [0.1, 1.0, 3.48, 3.82]:
		_box(Vector3(0, y, -3.08), Vector3(10.6, 0.14, 0.2), "planks", "724e3e")
	for x in [-4.8, -1.6, 1.6, 4.8]:
		_box(Vector3(x, 1.92, -3.04), Vector3(0.2, 3.84, 0.22), "planks", "5d3e33")
	# Near frame posts out of focus at the foreground corners.
	for x in [-4.5, 4.5]:
		_box(Vector3(x, 1.8, 2.95), Vector3(0.34, 3.6, 0.38), "planks", "3b2b33")
	_floor_art("props/rug_rag", 0.35, -0.05, Vector2(3.4, 1.85))
	_floor_art("props/cottage_mat", -2.0, -1.55, Vector2(2.3, 1.15))
	# Two night windows letting in cool evening moonlight, softer than the desk lamp.
	for x in [-2.15, 2.1]:
		var pane := _prop("cottage_window" if x < 0 else "day_window", x, 0.96, -2.92)
		pane.shaded = false
		pane.modulate = Color(0.78, 0.92, 1.18)
		_box(Vector3(x, 0.92, -2.92), Vector3(1.98, 0.1, 0.34))
		var moon := _light(Vector3(x, 2.0, -2.5), "7ba8eb", 1.75, 5.8)
		_air(moon, true)
		moon.get_node("LightAir").dim = 0.48


func _build_radiator_and_carriers() -> void:
	# Cast-iron radiator mounted below the left window.
	var rad_x := -2.05
	var rad_z := -2.72
	for i in 8:
		_box(Vector3(rad_x - 0.7 + i * 0.2, 0.48, rad_z), Vector3(0.11, 0.72, 0.2), "slate_roof_v2", "727a82")
	_box(Vector3(rad_x, 0.82, rad_z), Vector3(1.62, 0.09, 0.16), "repairs", "616870")
	_box(Vector3(rad_x, 0.16, rad_z), Vector3(1.62, 0.09, 0.16), "repairs", "616870")
	_box(Vector3(rad_x + 0.88, 0.24, rad_z), Vector3(0.12, 0.12, 0.12), "planks", "b88c52")
	_light(Vector3(rad_x, 0.65, rad_z + 0.55), "ff9c54", 0.7, 2.8, true)
	# Two open travel carriers beside the radiator, with water and folded bedding.
	var c1 := _prop("travel_carrier", -2.65, 0.0, -1.82, false)
	c1.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	c1.rotation.y = 0.2
	var c2 := _prop("travel_carrier", -1.28, 0.0, -1.9, true)
	c2.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	c2.rotation.y = -0.18
	_prop("ward_bowl", -2.0, 0.0, -1.38)
	_prop("laundry_folded", -0.64, 0.0, -1.86)


func _build_desk_and_props() -> void:
	# Practice examination table and warm evening lamp pool.
	_table(0.98, -1.36, 2.95)
	_lamp(0.05, TABLE_Y, -1.52, 3.5)
	_light(Vector3(0.5, 1.25, 0.85), "ffd19b", 0.85, 3.8).name = "DeskBounce"
	_clock = _prop("clock_mantel", CLOCK_AT.x, CLOCK_AT.y, CLOCK_AT.z)
	_clock.scale = Vector3.ONE * 0.68
	_clock.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_prop("tea_pair", 1.72, TABLE_Y, -1.48)
	_prop("cannery_ledger", 2.02, TABLE_Y, -1.16)
	# Miniature 3D eye-drop bottle (amber body, tamper seal ring, white cap).
	_bottle = Node3D.new()
	_bottle.name = "EyeDrops"
	add_child(_bottle)
	var body := _cylinder(0.048, 0.125, "planks", "c4783a")
	body.position.y = 0.062
	_bottle.add_child(body)
	_bottle_seal = _cylinder(0.04, 0.028, "plaster_wall", "f4ede0")
	_bottle_seal.position.y = 0.125
	_bottle.add_child(_bottle_seal)
	_bottle_cap = _cylinder(0.03, 0.042, "plaster_wall", "faf5eb")
	_bottle_cap.position.y = 0.155
	_bottle.add_child(_bottle_cap)
	# Wall fixtures and side table matching the daylight practice room.
	_prop("archive_shelf", -4.15, 0.0, -2.56)
	_prop("first_aid", -0.32, 1.56, -2.92)
	_prop("inn_bottles", 3.62, 1.66, -2.92).scale = Vector3.ONE * 0.72
	_table(3.9, -2.26, 1.65)
	_prop("flat_phone", 3.56, TABLE_Y, -1.98)
	_prop("room_jars", 4.32, TABLE_Y, -2.42).scale = Vector3.ONE * 0.85
	_prop("room_plant", 4.42, 0.0, -1.25)
	_prop("chair_ladder", 1.92, 0.0, -0.78, true)
	_chair = _prop("chair_ladder", 2.68, 0.0, 0.24, true)
	_chair.billboard = BaseMaterial3D.BILLBOARD_DISABLED


func _build_cast() -> void:
	for i in 2:
		var pup := "litter_%d" % i
		_spawn_actor(pup, Vector3(-2.72 + 1.34 * i, 0, -1.17), i == 1)
		_set_frame(pup, "pose_sleep", i == 1)
		actors[pup].get_node("Shadow").scale = Vector3(0.55, 1, 0.55)
	_spawn_actor("kit", Vector3(1.36, 0.0, -0.58), true)
	_spawn_actor("rook", Vector3(-0.32, 0.0, -0.24), false)
	_spawn_actor("wick", Vector3(-0.96, 0.0, 0.28), false)


func _build_sun_block() -> void:
	# Keep any daylight directional light from Harbour out of the evening room.
	var sun_block := Node3D.new()
	sun_block.name = "SunBlock"
	add_child(sun_block)
	var slabs := [
		[Vector3(0, 4.6, 0), Vector3(12.2, 0.35, 8.2)],
		[Vector3(0, 2.3, 3.8), Vector3(12.2, 4.8, 0.35)],
		[Vector3(-5.8, 2.3, 0), Vector3(0.35, 4.8, 8.2)],
		[Vector3(5.8, 2.3, 0), Vector3(0.35, 4.8, 8.2)],
	]
	for slab in slabs:
		var block := _box(slab[0], slab[1], "rock", "000000")
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		block.reparent(sun_block, false)


func _build_camera() -> void:
	camera.name = "PracticeCamera"
	if _previous:
		camera.cull_mask = _previous.cull_mask
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0f131e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7483a3")
	env.ambient_light_energy = 0.56
	env.glow_enabled = true
	env.glow_intensity = 0.55
	camera.environment = env
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = Game.options.graphics != "low"
	focus.dof_blur_near_enabled = focus.dof_blur_far_enabled
	focus.dof_blur_far_distance = 17.6
	focus.dof_blur_far_transition = 4.8
	focus.dof_blur_near_distance = 13.4
	focus.dof_blur_near_transition = 3.5
	focus.dof_blur_amount = 0.048
	camera.set_meta("preset_focus", 2)
	camera.attributes = focus
	add_child(camera)


func _reset_initial_state() -> void:
	settle()
	_elapsed = 0.0
	_clock.rotation = Vector3.ZERO
	_chair.position = Vector3(2.68, 0.0, 0.24)
	_bottle.position = BOTTLE_DESK
	_bottle.rotation = Vector3.ZERO
	_bottle_cap.position = Vector3(0, 0.155, 0)
	_bottle_seal.visible = true
	_bottle_seal.position = Vector3(0, 0.125, 0)
	actors.kit.position = Vector3(1.36, 0.0, -0.58)
	actors.rook.position = Vector3(-0.32, 0.0, -0.24)
	actors.wick.position = Vector3(-0.96, 0.0, 0.28)
	_set_frame("kit", "pose_take", true)
	_set_frame("rook", "idle_right_0", false)
	_wick_flip = false
	_wick_idle = "sit"
	_set_frame("wick", "pose_sit", false)
	for id in actors:
		actors[id].reset_physics_interpolation()
	_chair.reset_physics_interpolation()
	_bottle.reset_physics_interpolation()


# --- Camera, motion and actor helpers ---------------------------------------


func _shot(aim: Vector3, pitch: float, yaw: float, lens: float, seconds := 0.0) -> void:
	if _move and _move.is_valid():
		_move.kill()
		_move = null
	var angles := Vector3(-pitch, yaw, 0)
	var eye := aim + Basis.from_euler(angles * PI / 180.0).z * 16.0
	if seconds <= 0.0:
		camera.position = eye
		camera.rotation_degrees = angles
		camera.fov = lens
		camera.reset_physics_interpolation()
		return
	_move = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(camera, "position", eye, seconds)
	_move.tween_property(camera, "rotation_degrees", angles, seconds)
	_move.tween_property(camera, "fov", lens, seconds)


func _walk_actor(id: String, to: Vector3, dur: float, end_frame: String, end_flip: bool, delay := 0.0) -> void:
	var holder: Node3D = actors[id]
	var delta := to - holder.position
	if delta.length() < 0.02:
		_set_frame(id, end_frame, end_flip)
		return
	var dir := "right"
	var walk_flip := delta.x < 0.0
	if absf(delta.z) > absf(delta.x) * 1.15:
		dir = "down" if delta.z > 0.0 else "up"
		walk_flip = false
	var move := _new_tween()
	if delay > 0.0:
		move.tween_interval(delay)
	move.tween_property(holder, "position", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var steps := maxi(2, roundi(dur / WALK_STEP_S))
	var dt := dur / float(steps)
	var anim := _new_tween()
	if delay > 0.0:
		anim.tween_interval(delay)
	for i in steps:
		anim.tween_callback(_set_frame.bind(id, "walk_%s_%d" % [dir, i % 4], walk_flip))
		anim.tween_interval(dt)
	anim.tween_callback(_set_frame.bind(id, end_frame, end_flip))


func _spawn_actor(id: String, at: Vector3, flip_h: bool) -> void:
	var holder := Node3D.new()
	holder.name = id.capitalize()
	holder.position = at
	add_child(holder)
	var tex := _tex("chars/%s/idle_right_0" % id)
	var sp := WorldScale.sprite(tex)
	sp.name = "Sprite"
	sp.position.y = FOOT_Y
	sp.layers = 1 | Walker.CHAR_LAYER
	var mat := Walker.actor_material(tex, id == "wick")
	sp.material_override = mat
	sp.flip_h = flip_h
	holder.add_child(sp)
	holder.add_child(_shadow("shadow_creature" if id == "wick" else "shadow_person"))
	actors[id] = holder
	_sprites[id] = sp
	_cast_materials[id] = mat
	if id == "wick":
		_wick_flip = flip_h
		_wick_light = OmniLight3D.new()
		_wick_light.name = "Flame"
		_wick_light.light_color = Color("#ff9949")
		_wick_light.light_energy = 0.48
		_wick_light.omni_range = 2.0
		_wick_light.light_cull_mask = 1
		_wick_light.set_meta("preset_shadow", true)
		_wick_light.shadow_enabled = Game.options.graphics != "low"
		holder.add_child(_wick_light)
		_update_wick_flame("idle_right_0", flip_h)


func _set_frame(id: String, frame: String, flip_h: bool) -> void:
	if not _sprites.has(id):
		return
	var sp: Sprite3D = _sprites[id]
	var tex := _tex("chars/%s/%s" % [id, frame])
	sp.flip_h = flip_h
	if sp.texture != tex:
		sp.texture = tex
		sp.offset.y = tex.get_height() * 0.5
		_cast_materials[id].set_shader_parameter("tex", tex)
	if id == "wick":
		_wick_flip = flip_h
		_update_wick_flame(frame, flip_h)


func _update_wick_flame(frame: String, flip_h: bool) -> void:
	var texel := Vector2(12, 53)
	if frame.begins_with("pose_"):
		texel = Follower.POSE_FLAMES.get(frame.trim_prefix("pose_"), texel)
	elif frame.begins_with("walk_") or frame.begins_with("idle_"):
		var parts := frame.split("_")
		if parts.size() >= 3:
			var dir := parts[1]
			var idx := 0 if parts[0] == "idle" else int(parts[2]) + 1
			var row: Array = Follower.FLAME_TEXELS.get(dir, Follower.FLAME_TEXELS.right)
			texel = row[clampi(idx, 0, row.size() - 1)]
	_cast_materials.wick.set_shader_parameter("flame_texel", texel + Vector2(0.5, 0.5))
	if _wick_light:
		_wick_light.position = Vector3(0.53 if flip_h else -0.53, 0.4, 0.05)


func _shadow(key: String) -> MeshInstance3D:
	var tex := _tex("fx/" + key)
	var mesh := MeshInstance3D.new()
	mesh.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = WorldScale.facade_size(tex)
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material_override = mat
	mesh.position.y = 0.02
	return mesh


func _cylinder(radius: float, height: float, finish: String, tint: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var mat := WorldScale.block_material(_tex("textures/" + finish))
	mat.albedo_color = Color(tint)
	mat.emission_enabled = true
	mat.emission = Color(tint) * 0.45
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _new_tween() -> Tween:
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tweens.append(t)
	return t
