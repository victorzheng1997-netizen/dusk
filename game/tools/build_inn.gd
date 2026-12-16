extends "res://tools/build_interior.gd"


func build(builder, root: Node3D, upstairs: bool) -> void:
	var spawn := Vector3(3.3, 0, 1.55) if upstairs else Vector3(0, 0, 3.32)
	_prepare(builder, root, upstairs, 5.25 if upstairs else 8.15, 2.95 if upstairs else 4.6, spawn)
	root.get_node("Rook/Fill").light_energy = 2.6
	if upstairs:
		_lodging()
		var bedside := OmniLight3D.new()
		bedside.light_color = Color("#FFCB8A")
		bedside.light_energy = 2.25
		bedside.light_specular = 0
		bedside.light_cull_mask = Walker.CHAR_LAYER
		bedside.position = Vector3(-2.96, 1.69, -0.32)
		bedside.omni_range = 2.4
		b._add(lights, bedside, "QuiltFill")
	else:
		var rig := root.get_node("CameraRig") as CameraRig
		rig.distance = 22.8
		rig.fov = 26.5
		rig.pitch_deg = 32
		rig.limits_z = Vector2(-1.96, -0.81)
		_taproom()
		b._build_npcs(root.get_node("Npcs"), [
			{"name": "Bryony", "frames": "bryony", "label": "bryony", "facing": "right", "pos": Vector3(-2.23, 0, -1.9)},
			{"name": "Lettie", "frames": "lettie", "label": "lettie", "facing": "left", "pos": Vector3(3.72, 0, -1.55)},
		])
	pools_of_light(root)
	b._build_triggers(root.get_node("Triggers"), spots)


func _item(id: String, key: String, x: float, y: float, z: float) -> Sprite3D:
	var sprite := WorldScale.sprite(b._tex("props/inn_" + key))
	sprite.position = Vector3(x, y, z)
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	b._add(room, sprite, id)
	return sprite


func _taproom() -> void:
	# Keep faces legible even before Rook brings the travelling fill close.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-24, -12, 0)
	fill.light_color = Color("#FFDABB")
	fill.light_energy = 0.74
	fill.light_specular = 0
	fill.light_cull_mask = Walker.CHAR_LAYER
	b._add(lights, fill, "BarFill")
	_cloth("mat", 0, 3.94)
	_spot("inn_out", 0, 4.6, 2.15)
	_stairs(6.4, "inn_up")
	_window("Rain", 3.07, -4.6, "roofs_cloud")
	_cloth("rug", 0, -1.7)
	_fire()
	_bar()
	_table("Corner", 2.38, -1.84, 1.46, 1.01)
	_lamp("CornerLamp", 2.04, 0.83, -2.1, 2.4)
	_item("Stew", "bowl", 2.69, 0.83, -1.62)
	_furnishing("Chair", "chair_ladder", Vector3(4.47, 0, -3.38))
	# Keep the delivery beside the cutaway wall, clear of the stair landing.
	_furnishing("Casks", "room_barrel", Vector3(6.83, 0, 3.84))
	_furnishing("Flour", "room_sack", Vector3(5.75, 0, 4.01))
	_solid("Stores", Vector3(6.61, 0.52, 4.02), Vector3(2.48, 1.04, 1.16))
	_box("StoresBeam", Vector3(7.49, 3.41, 3.46), Vector3(1.36, 0.14, 0.16), timber)
	_lamp("StoresLight", 6.99, 1.97, 3.46, 1.25, "lantern_hanging")
	_solid("ChairBody", Vector3(4.48, 0.5, -3.78), Vector3(1.3, 1, 1.18))
	_table("Supper", -4.8, 1.46, 1.92, 1.21)
	_item("Chowder", "bowl", -4.48, 0.83, 1.74)
	_lamp("SupperLamp", -5.24, 0.83, 1.23, 2.55)
	for i in 2:
		var x := -6.24 if i == 0 else -3.36
		var guest := _item("Guest%d" % i, "regular_a_0" if i == 0 else "regular_b_0", x, -WorldScale.px(8), 1.57)
		guest.flip_h = i == 1
		guest.layers = 1 | Walker.CHAR_LAYER
		_solid("Stool%d" % i, Vector3(x, 0.47, 1.51), Vector3(0.83, 0.94, 0.8))
	_spot("inn_regulars", -4.8, 1.55, 3.79, 1.14)


func _bar() -> void:
	_item("Bottles", "bottles", -5.87, 0.99, -4.33)
	_furnishing("Preserves", "room_jars", Vector3(-3.22, 2.47, -4.31))
	_item("Keys", "keys", -3.22, 1.63, -4.32)
	_box("Counter", Vector3(-5.47, 0.51, -2.13), Vector3(5.14, 1.02, 1.04), timber, true)
	_box("Lip", Vector3(-5.47, 1.06, -2.13), Vector3(5.31, 0.12, 1.23), oak)
	_box("Kick", Vector3(-5.47, 0.16, -1.55), Vector3(5.14, 0.24, 0.15), ink)
	_box("FootRail", Vector3(-5.47, 0.25, -1.4), Vector3(5.14, 0.055, 0.055), brass)
	for i in 6:
		_box("Panel%d" % i, Vector3(-7.94+i*0.99, 0.6, -1.58), Vector3(0.092, 0.8, 0.12), oak)
	_item("Taps", "taps", -5.73, 1.12, -2.24)
	_item("Ale", "tankards", -4.4, 1.12, -1.94)
	_lamp("CounterLamp", -7.23, 1.12, -2.02, 3.6)
	_lamp("KeyLamp", -3.32, 1.12, -2.22, 2.9)


func _fire() -> void:
	_box("Chimney", Vector3(0, 1.67, -4.31), Vector3(2.28, 3.34, 0.56), ink)
	_box("Hearthstone", Vector3(0, 0.065, -3.88), Vector3(3.73, 0.13, 1.27), b._block_mat("plaster_wall", 1.0, Color("#716077")))
	var fire := _item("Hearth", "hearth", 0, 0.13, -3.77)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/shaders/hearth.gdshader")
	mat.set_shader_parameter("tex", fire.texture)
	fire.material_override = mat
	_solid("Fireguard", Vector3(0, 1, -3.98), Vector3(3.51, 2, 1.51))
	_spot("inn_fire", 0, -3.3, 2.65)
	_item("Ship", "ship", 0, 2.84, -3.73)
	var glow := FlickerLight.new()
	glow.position = Vector3(0, 0.77, -3.18)
	glow.light_color = Color("#FF9644")
	glow.light_energy = 2.7
	glow.base_energy = 2.7
	glow.omni_attenuation = 0.81
	glow.flicker = 0.14
	glow.omni_range = 6.3
	glow.light_specular = 0
	glow.shadow_enabled = true
	b._add(lights, glow, "Firelight")
	var sparks: GPUParticles3D = b._particles(HarbourLayout.EMBERS)
	sparks.position = Vector3(0, 0.78, -3.54)
	b._add(room, sparks, "Sparks")


func _lodging() -> void:
	_window("Sea", -0.88, -2.95, "sea_mirrored")
	_lamp("WallCandle", 1.26, 1.74, -2.7, 0.75, "sconce")
	_item("Bed", "bed", -2.9, 0, -1.46)
	_solid("Mattress", Vector3(-2.9, 0.54, -1.95), Vector3(3.5, 1.08, 1.24))
	_spot("inn_bed", -2.9, -1.36, 3.46)
	_table("Stand", -0.55, -2.11, 0.95, 1.04)
	_lamp("BedLight", -0.55, 0.83, -2.05, 2.15)
	_cloth("rug", -2.19, 0.42, "rug_rag")
	_table("Writing", 3.25, -2.05, 2.52, 1.15, true)
	_lamp("DeskLight", 4.13, 0.83, -2.12)
	_prop("Books", "books", 2.57, 0.83, -1.89)
	_furnishing("Clock", "clock_mantel", Vector3(3.35, 0.83, -2.32))
	_spot("inn_books", 3.25, -1.47, 2.5)
	_furnishing("Chair", "settle", Vector3(0.98, 0, -1.52))
	_solid("ChairBody", Vector3(0.98, 0.5, -1.94), Vector3(2.05, 1, 1.18))
	_cloth("mat", 3.3, 2.31)
	_spot("inn_down", 3.3, 2.95, 2.1)
