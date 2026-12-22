extends RefCounted
## Earlier visits to Greyhallow. Borrow scenery and collision only. The funeral
## actors, chapter triggers, map transitions and saves belong to another year.
const CHARS := "res://art/world/chars/"
const STORM := "home_storm_done"
const SUMMER := "home_summer_done"
const SEARCH := "home_search_done"
const CHECKPOINTS := [STORM, SUMMER, SEARCH]

var d
var room: Harbour
var stage: Node3D
var old_limits: Vector2
var old_depth: Vector2
var air: Environment
var mouse: Sprite3D
var pup: Sprite3D
var kit: Sprite3D
var chart: Control
var rain := AudioStreamPlayer.new()


func play(director: Node) -> void:
	d = director
	room = d.room
	old_limits = room.rig.limits_x
	old_depth = room.rig.limits_z
	air = room.get_node("Environment").environment
	room.get_node("Environment").environment = air.duplicate()
	rain.stream = HarbourSound._loop(HarbourSound.RAIN)
	rain.bus = &"Ambience"
	rain.volume_db = -15
	room.add_child(rain)
	if not Game.state.has_flag(STORM):
		await _storm()
	if not Game.state.has_flag(SUMMER):
		await _summer()
	if not Game.state.has_flag(SEARCH):
		await _search()
	rain.free()
	room.get_node("Environment").environment = air


func _scenery(place: String, summer := false) -> void:
	if stage:
		stage.free()
	stage = Node3D.new()
	room.add_child(stage)
	var inside := place == "cottage"
	room.get_node("World").visible = inside
	room.get_node("World").position.y = 0.0 if inside else -100.0
	room.get_node("Lights").visible = inside
	var street := place == "harbour"
	var marsh := place == "marsh"
	var sound := room.get_node("HarbourSound") as HarbourSound
	sound.indoors = not (street or marsh)
	if sound.marsh != marsh:
		sound.marsh = marsh
		sound.dress_streams()
	room.rig.limits_x = Vector2(-19, 19) if street else old_limits
	if marsh:
		room.rig.limits_x = Vector2(20, 30)
	room.rig.limits_z = Vector2(-19, 13) if street else old_depth
	d._air().ambient_light_color = Color("#BECFE4") if summer else air.ambient_light_color
	d._air().ambient_light_energy = 0.93 if summer else air.ambient_light_energy
	if inside:
		return
	var source := (load("res://maps/" + place + ".tscn") as PackedScene).instantiate()
	for key in ["World", "Props", "Lights"]:
		var piece := source.get_node_or_null(key)
		if piece:
			piece.owner = null
			source.remove_child(piece)
			stage.add_child(piece)
	source.free()
	preload("res://world/greyhallow_art.gd").surrounds(stage, place)
	if not summer:
		preload("res://world/light_air.gd").dress_lights(stage.get_node("Lights"), place)
	if street:
		# The boards belong to the investigation a decade later.
		var front := stage.get_node("World/CottageFront") as MeshInstance3D
		front.material_override = stage.get_node("World/WestHouseFront").material_override
		stage.get_node("World/CottageFrontTrim").hide()
		stage.get_node("Props/AdaBowl").hide()
	if summer:
		# The same architecture ten years earlier, with late afternoon sun
		# and no night reflections baked into the wet quay or the water.
		preload("res://world/paper_scenery.gd").day_exterior(stage)
		for lamp in stage.get_node("Lights").get_children():
			lamp.visible = lamp.name == "Moon"
		var sun := stage.get_node("Lights/Moon") as DirectionalLight3D
		sun.basis = Basis.looking_at(Vector3(0.72, -0.62, -0.4).normalized())
		sun.light_color = Color("#FFD293")
		sun.light_energy = 2.2
		for slab in stage.get_node("World").get_children():
			if slab is MeshInstance3D and slab.material_override is ShaderMaterial and slab.material_override.shader == preload("res://world/shaders/wet_stone.gdshader"):
				slab.material_override = slab.material_override.duplicate()
				slab.material_override.set_shader_parameter("strength", 0.0)


func _actor(key: String, pos: Vector3, left := false, frame := "idle_right_0") -> Sprite3D:
	var who: Sprite3D = d._doll(key.to_pascal_case(), CHARS + key, pos, frame)
	who.flip_h = left
	who.reparent(stage, false)
	return who


func _task(label: String, at: Vector3, action: String) -> void:
	await d._visit(label, at, Vector3(1.0, 1.8, 0.75), at + Vector3.UP * 1.65, action)


func _storm() -> void:
	_scenery("cottage")
	rain.play()
	room.dialogue.portrait_cast["young_rook"] = "child_rook"
	d.tune.stream = d.CallSounds.thunder()
	d.tune.play()
	d._air().ambient_light_color = Color("#7488BD")
	d._air().ambient_light_energy = 0.55
	room.rook.use_frames(CHARS + "child_rook")
	d.ada = _actor("ada", Vector3(-2.43, 0, 1.1), true, "pose_bend")
	mouse = _actor("sootmouse", Vector3(-4.45, 0, 1.51))
	d._kitchen_mark(Vector3(3.2, 0, 1.6), d.ada.position)
	await d._lift_curtain()
	var boots := room.get_node("World/Boots") as Sprite3D
	var mat := boots.position
	boots.position = Vector3(4.55, 0, 0.88)
	await d._say("d1_storm")
	await _task("d1_string", Vector3(-3.27, 0, 2.14), "Sit with Ada")
	await d._drop_curtain()
	boots.position = mat
	rain.stop()
	room.dialogue.portrait_cast.erase("young_rook")
	d._pose(room.rook, "")
	room.rook.use_frames(CHARS + "young_rook")
	await room.rig.release()


func _summer() -> void:
	_scenery("harbour", true)
	d.ada = _actor("ada", Vector3(8.5, 0, -3.33), true)
	_actor("bryony", Vector3(-9.0, 0, -3.28))
	var keeper := _actor("tobias", Vector3(-3.1, 0, 1.82), false, "idle_down_0")
	keeper.material_override.set_shader_parameter("cold_lantern", true)
	room.dialogue.portrait_cast["kit"] = "young_kit"
	kit = _actor("young_kit", Vector3(4.5, 0, 2.27), true)
	pup = _actor("litter_0", Vector3(3.5, 0, 2.2), false, "idle_down_0")
	d._kitchen_mark(Vector3(7.0, 0, -2.2), d.ada.position)
	await d._lift_curtain()
	await d._say("d1_summer")
	d._spot("d1_fisher", Vector3(-3.1, 0, 1.82), Vector3(1, 1.8, 1), Vector3(-3.1, 1.8, 1.82), "Say hello")
	d._spot("d1_pier", Vector3(4, 0, 6), Vector3(1.8, 1.8, 1), Vector3(4, 1.5, 6), "Look over the edge")
	d._spot("d1_kit_early", Vector3(4.5, 0, 2.2), Vector3(1, 1.8, 1), Vector3(4.5, 1.6, 2.2), "Check on Kit")
	await _task("d1_bryony", Vector3(-9, 0, -3.25), "Return the bowls")
	d._drop("d1_kit_early")
	await _task("d1_kit", Vector3(4.5, 0, 2.2), "Help Kit")
	await d._drop_curtain()
	kit.hide()
	pup.hide()
	d.ada.hide()
	await d._lift_curtain()
	await _task("d1_home", Vector3(8.5, 0, -3.88), "Go in for supper")
	d._drop("d1_fisher")
	d._drop("d1_pier")
	await d._drop_curtain()
	_scenery("cottage")
	d.ada = _actor("ada", Vector3(-2.95, 0, 0.07))
	_actor("young_kit", Vector3(-2.64, 0, 1.55), false, "idle_down_0")
	d._kitchen_mark(Vector3(-1.45, 0, 2.03), d.ada.position)
	await d._lift_curtain()
	await d._say("d1_supper")
	room.dialogue.portrait_cast.erase("kit")
	await d._drop_curtain()


func _search() -> void:
	_scenery("chapel")
	stage.get_node("World/Wreath").hide()
	_actor("grace", Vector3(0.95, 0, -3.56), true, "pose_fold")
	d._kitchen_mark(Vector3(0, 0, 2.25), Vector3(0, 0, -4))
	rain.play()
	await d._lift_curtain()
	await d._say("d1_search")
	chart = preload("res://prologue/search_map.gd").new()
	chart.hide()
	room.dialogue.add_child(chart)
	room.dialogue.move_child(chart, 0)
	await _task("d1_names", Vector3(0, 0, -3.35), "Check the search list")
	await d._drop_curtain()
	_scenery("marsh")
	d._air().ambient_light_energy = 0.81
	# The same post the player can inspect beyond Ferris ten years later.
	var gauge: Vector3 = stage.get_node("World/Staff").global_position
	var grace := Vector3(gauge.x + 0.72, 0, gauge.z + 0.86)
	_actor("grace", grace, true, "pose_fold")
	d._kitchen_mark(grace + Vector3(-1.86, 0, 0.16), grace)
	await d._lift_curtain()
	chart.hide()
	await d._say("d1_quay_map")
	chart.free()
	await d._drop_curtain()
	_scenery("harbour")
	_actor("grace", Vector3(4.66, 0, 2.22), true, "pose_fold")
	d._kitchen_mark(Vector3(3.38, 0, 1.66), Vector3(4.66, 0, 2.22))
	d._air().ambient_light_energy = 0.56
	await d._lift_curtain()
	await d._say("d1_dusk")
	await _task("d1_posters", Vector3(-9, 0, -3.3), "Put up Nell's poster")
	await d._drop_curtain()
	_scenery("cottage")
	stage.free()


## Ada straightens, takes a couple of steps and bends to Rook again.
func _ada_over(to: Vector3) -> void:
	var t: Tween = d._begin_gesture()
	d._steps(t, d.ada.position, to, 2, 0.6)
	t.tween_callback(d._frame.bind(d.ada, "bend", true))


func act(what: String) -> void:
	var r := room.rook
	match what:
		"small_rook":
			var t: Tween = d._begin_gesture()
			d._pose(r, "", "")
			r.stroll(t, Vector3(-3.1, 0, 2.09), 0.45)
			t.tween_callback(d._pose.bind(r, "tap", "left"))
			d._close_up(Vector3(-3.22, 0.33, 1.53), 25, 17)
		"mouse_out":
			var t: Tween = d._begin_gesture()
			# Little hops, or it would glide across the boards.
			var from := mouse.position
			t.tween_method(func(w: float):
				mouse.position = from.lerp(Vector3(-3.76, 0, 2.18), w) + Vector3.UP * absf(sin(w * PI * 6.0)) * d._px(2)
			, 0.0, 1.0, 1.12)
			t.tween_callback(d._frame.bind(mouse, "warm"))
			t.tween_callback(d.tune.play)
			# Lightning reaches the glass before the room fills with blue.
			for id in ["WestWindow", "EastWindow"]:
				var pane := room.get_node("Lights/" + id) as OmniLight3D
				var energy := pane.light_energy
				t.parallel().tween_property(pane, "light_energy", 7.8, 0.08)
				t.parallel().tween_property(pane, "light_energy", energy, 0.41).set_delay(0.08).from(7.8)
			t.parallel().tween_property(d._air(), "ambient_light_energy", 1.45, 0.15)
			t.parallel().tween_property(d._air(), "ambient_light_energy", 0.55, 0.38).set_delay(0.15).from(1.45)
		"sleeve":
			d._pose(r, "reach", "right")
			_ada_over(Vector3(-2.15, 0, 2.29))
		"doze":
			d._pose(r, "sleep", "left")
			_ada_over(Vector3(-2.6, 0, 1.92))
		"kit_pup":
			d._frame(kit, "coach", true)
			var t: Tween = d._begin_gesture()
			t.tween_interval(0.32)
			t.tween_callback(d._frame.bind(pup, "paw", false))
			t.tween_interval(0.65)
			t.tween_callback(d._frame.bind(kit, "idle_right_0", true))
		"trace", "star":
			chart.show()
			if what == "star":
				chart.mark_grace()
			d._sound("pen")
			d._pose(r, "ticket", "right")
