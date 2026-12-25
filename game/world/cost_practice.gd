extends "res://world/cutaway.gd"
## Chapter 7 ending cutaway (Follow the van): evening at Greyhallow Practice.
## Dedicated 3D set added directly under Harbour, keeping the walkable map
## and follow camera untouched. Opens on Kit setting the 2 am alarm beside
## two open carriers at the radiator, plays the eye-drop bottle branches,
## and closes on Wick resting her chin in Kit's hand.

const TABLE_Y := 0.83
const CLOCK_AT := Vector3(0.49, TABLE_Y, -1.42)
const BOTTLE_DESK := Vector3(1.04, TABLE_Y, -1.10)
const BOTTLE_LAMP := Vector3(0.26, TABLE_Y + 0.05, -0.22)

var _clock: Sprite3D
var _chair: Sprite3D
var _bottle: Node3D
var _bottle_cap: MeshInstance3D
var _bottle_seal: MeshInstance3D


func begin() -> void:
	_enter(132)
	_build_room()
	_build_radiator_and_carriers()
	_build_desk_and_props()
	cast = Motion.new()
	add_child(cast)
	_build_cast()
	_build_camera()
	_shot(Vector3(-0.32, 0.34, -0.82), 23.0, -6.0, 20.5)
	camera.make_current()


func cue(id: String) -> void:
	_finish_move()
	cast.settle()
	for node in [_chair, _clock, _bottle, _bottle_cap, _bottle_seal]:
		node.reset_physics_interpolation()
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


# --- Cues -------------------------------------------------------------------


func _cue_drops() -> void:
	cast._wick_idle = ""
	_shot(Vector3(0.54, 0.56, -0.92), 20.0, -3.0, 15.0, 0.65)
	cast._set_frame("kit", "pose_take", true)
	cast._set_frame("rook", "pose_ready", false)
	var base := Vector3(0.82, TABLE_Y + 0.22, -0.44)
	_bottle.position = base
	_bottle.rotation = Vector3.ZERO
	_bottle_cap.position = Vector3(0, 0.155, 0)
	_bottle_seal.visible = true
	_bottle_seal.position = Vector3(0, 0.125, 0)
	var bt := cast._new_tween()
	bt.tween_property(_bottle, "rotation:z", 0.18, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", -0.16, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", 0.14, 0.14).set_trans(Tween.TRANS_SINE)
	bt.tween_property(_bottle, "rotation:z", 0.0, 0.12).set_trans(Tween.TRANS_SINE)
	var wt := cast._new_tween()
	wt.tween_callback(cast._set_frame.bind("wick", "pose_alert", false))
	wt.tween_interval(0.36)
	wt.tween_callback(func():
		cast._wick_idle = "sit"
		cast._elapsed = 0.6
		cast._set_frame("wick", "pose_listen", false))


func _cue_watch() -> void:
	_shot(Vector3(0.42, 0.44, -0.78), 21.0, -4.0, 16.5, 0.55)
	var t := cast._new_tween()
	t.tween_callback(cast._set_frame.bind("kit", "idle_right_0", true))
	t.tween_property(_bottle, "position", BOTTLE_DESK, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.25)
	t.tween_interval(0.14)
	t.tween_callback(cast._set_frame.bind("kit", "idle_right_0", true))
	cast._set_frame("rook", "idle_right_0", false)


func _cue_pass() -> void:
	_shot(Vector3(0.32, 0.58, -0.94), 19.0, 2.0, 14.5, 0.55)
	cast._walk_actor("rook", Vector3(-0.08, 0.0, -0.34), 0.34, "pose_reach", false)
	var t := cast._new_tween()
	t.tween_callback(cast._set_frame.bind("kit", "pose_take", true))
	t.tween_interval(0.18)
	t.tween_property(_bottle, "position", BOTTLE_LAMP, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(cast._set_frame.bind("kit", "idle_right_0", true))
	t.tween_callback(cast._set_frame.bind("rook", "pose_study_0", false))
	t.tween_property(_bottle, "rotation:z", 0.24, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle, "rotation:z", -0.18, 0.24).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle, "rotation:z", 0.0, 0.18).set_trans(Tween.TRANS_SINE)


func _cue_seal() -> void:
	_shot(Vector3(0.28, 0.58, -0.94), 19.0, 3.0, 13.8, 0.42)
	_bottle.position = BOTTLE_LAMP
	_bottle.rotation = Vector3.ZERO
	_bottle_seal.visible = true
	_bottle_seal.position = Vector3(0, 0.125, 0)
	var t := cast._new_tween()
	t.tween_callback(cast._set_frame.bind("rook", "pose_study_1", false))
	t.tween_property(_bottle, "rotation:z", -0.14, 0.14).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bottle_cap, "position:y", 0.185, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_bottle_seal, "position", Vector3(0.07, 0.05, 0.05), 0.16)
	t.tween_callback(_bottle_seal.hide)
	t.tween_property(_bottle_cap, "position:y", 0.16, 0.12).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.14)
	t.tween_callback(cast._set_frame.bind("rook", "pose_reach", false))
	t.tween_property(_bottle, "position", BOTTLE_DESK, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(cast._set_frame.bind("rook", "idle_right_0", false))


func _cue_chair() -> void:
	cast._wick_idle = ""
	_shot(Vector3(0.42, 0.34, -0.52), 22.0, -5.0, 18.5, 0.72)
	# Kit checks the alarm clock once more.
	var kt := cast._new_tween()
	kt.tween_callback(cast._set_frame.bind("kit", "pose_take", true))
	kt.tween_property(_clock, "rotation:z", 0.06, 0.14).set_trans(Tween.TRANS_SINE)
	kt.tween_property(_clock, "rotation:z", 0.0, 0.14).set_trans(Tween.TRANS_SINE)
	kt.tween_interval(0.18)
	kt.tween_callback(cast._set_frame.bind("kit", "idle_right_0", true))
	# Rook steps to the ladder-back chair and pulls it up beside the desk.
	var rook: Node3D = cast.actors.rook
	var grab := Vector3(2.15, 0.0, 0.24)
	var seat := Vector3(-1.03, 0.0, -0.02)
	var chair_to := Vector3(-0.62, 0.0, -0.36)
	var rt := cast._new_tween()
	rt.tween_property(rook, "position", grab, 0.44).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rt.tween_interval(0.08)
	rt.tween_property(_chair, "position", chair_to, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rt.parallel().tween_property(rook, "position", seat, 0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var anim := cast._new_tween()
	for i in 4:
		anim.tween_callback(cast._set_frame.bind("rook", "walk_right_%d" % (i % 4), false))
		anim.tween_interval(0.11)
	anim.tween_callback(cast._set_frame.bind("rook", "pose_reach", false))
	anim.tween_interval(0.08)
	for i in 5:
		anim.tween_callback(cast._set_frame.bind("rook", "walk_right_%d" % (i % 4), true))
		anim.tween_interval(0.112)
	anim.tween_callback(cast._set_frame.bind("rook", "pose_ready", false))
	var wt := cast._new_tween()
	wt.tween_interval(0.42)
	wt.tween_callback(func():
		cast._wick_idle = "sit"
		cast._elapsed = 0.8
		cast._set_frame("wick", "pose_listen", false))


func _cue_chin() -> void:
	cast._wick_idle = ""
	_shot(Vector3(0.24, 0.44, -0.44), 20.5, -7.5, 15.2, 0.88)
	# Kit reaches a hand down without turning her head.
	var kt := cast._new_tween()
	kt.tween_interval(0.18)
	kt.tween_callback(cast._set_frame.bind("kit", "idle_right_0", true))
	var ks: Sprite3D = cast._sprites.kit
	kt.tween_property(ks, "position:y", Motion.FOOT_Y - 0.025, 0.26).set_trans(Tween.TRANS_SINE)
	# Wick crosses to Kit's side and rests her chin in Kit's hand.
	cast._walk_actor("wick", Vector3(0.68, 0.0, -0.42), 0.72, "pose_lower", false, 0.14)
	var wt := cast._new_tween()
	wt.tween_interval(0.92)
	wt.tween_callback(func():
		cast._set_frame("wick", "pose_chin", false))
	cast._set_frame("rook", "idle_right_0", false)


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
	_bottle.position = BOTTLE_DESK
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
		cast._spawn_actor(pup, Vector3(-2.72 + 1.34 * i, 0, -1.17), i == 1)
		cast._set_frame(pup, "pose_sleep", i == 1)
		cast.actors[pup].get_node("Shadow").scale = Vector3(0.55, 1, 0.55)
	cast._spawn_actor("kit", Vector3(1.36, 0.0, -0.58), true)
	cast._spawn_actor("rook", Vector3(-0.32, 0.0, -0.24), false)
	cast._spawn_actor("wick", Vector3(-0.96, 0.0, 0.28), false)
	cast._wick_light.light_energy = 0.48
	cast._wick_light.omni_range = 2.0
	cast._set_frame("kit", "pose_take", true)
	cast._set_frame("wick", "pose_sit", false)
	cast._wick_idle = "sit"


func _build_camera() -> void:
	var focus := _camera("PracticeCamera", 17.6, 4.8, 0.048)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0f131e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7483a3")
	env.ambient_light_energy = 0.56
	env.glow_enabled = true
	env.glow_intensity = 0.55
	camera.environment = env
	focus.dof_blur_near_enabled = focus.dof_blur_far_enabled
	focus.dof_blur_near_distance = 13.4
	focus.dof_blur_near_transition = 3.5
	camera.set_meta("preset_focus", 2)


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
