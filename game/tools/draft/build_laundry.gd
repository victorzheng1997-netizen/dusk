extends "res://tools/build_interior.gd"
## THROWAWAY. The room at 6 Laundry Row.


func build(builder, root: Node3D) -> void:
	_prepare(builder, root, true, 4.2, 2.75, Vector3(2.7, 0, 1.2))
	var rig := root.get_node("CameraRig") as CameraRig
	rig.limits_x = Vector2(-0.2, 0.2)
	rig.limits_z = Vector2(-1.15, -0.74)
	rig.fov = 18.5
	# Leave room above the sill in the wide shot.
	rig.look_ahead_z = -1.1
	var env: Environment = root.get_node("Environment").environment
	env.ambient_light_color = Color("#8295BD")
	env.ambient_light_energy = 1.03
	_brick_view()
	_prop("Quilt", "bed", -2.85, 0, -1.3)
	_solid("BedBody", Vector3(-2.85, 0.48, -1.75), Vector3(2.52, 0.96, 1.46))
	_table("Table", 0.15, -1.7, 1.35, 0.9)
	_lamp("TableLamp", -0.25, 0.83, -1.75, 2.35)
	_fittings()
	_landing()
	_cloth("rug", -0.6, 0.55)


func _brick_view() -> void:
	# Offset the shared shell's stud so it doesn't run through the sash.
	room.get_node("Upright0").position.x = 0.75
	# "A brick wall, close enough to touch." A strip of night shows above it,
	# and someone's washing hangs across the gap between the buildings.
	var brick: Material = b._block_mat("quay_wall", 0.9, Color("#997688"))
	_box("Pane", Vector3(-0.35, 1.95, -2.71), Vector3(1.3, 1.3, 0.06), brick)
	var night := StandardMaterial3D.new()
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	night.albedo_color = Color("#1E2546")
	_box("Sky", Vector3(-0.35, 2.44, -2.676), Vector3(1.3, 0.32, 0.01), night)
	var washing := WorldScale.sprite(b._tex("props/washing_line"))
	washing.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	washing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	washing.region_enabled = true
	washing.region_rect = Rect2(22, 0, 80, 60)
	washing.offset = Vector2.ZERO
	washing.modulate = Color(0.8, 0.8, 0.86)
	washing.position = Vector3(-0.35, 2.03, -2.668)
	b._add(room, washing, "Washing")
	for s in [-1, 1]:
		_box("Frame%d" % s, Vector3(-0.35 + s * 0.68, 1.95, -2.6), Vector3(0.12, 1.5, 0.18), oak)
		_box("Cross%d" % s, Vector3(-0.35, 1.95 + s * 0.68, -2.6), Vector3(1.48, 0.12, 0.18), oak)
	_box("MeetingRail", Vector3(-0.35, 1.96, -2.6), Vector3(1.28, 0.065, 0.1), timber)
	_box("Latch", Vector3(-0.35, 2.01, -2.53), Vector3(0.12, 0.05, 0.05), brass)
	_box("Sill", Vector3(-0.35, 1.22, -2.54), Vector3(1.66, 0.09, 0.4), oak)
	var light := OmniLight3D.new()
	light.light_color = Color("#86A4E8")
	light.light_energy = 2.8
	light.omni_range = 4.5
	light.light_specular = 0.0
	light.position = Vector3(-0.55, 2.25, -2.07)
	b._add(lights, light, "Window")
	_rain()


## The first night is wet. Rain falls in the gap between the bricks and the
## glass, inside the opening, and splashes on the ledge at its foot.
func _rain() -> void:
	var fall: GPUParticles3D = b._particles({"frames": ["rain_streak"], "pos": Vector3(-0.35, 2.62, -2.655),
		"box": Vector3(0.6, 0.02, 0.004), "amount": 34, "life": 0.3, "dir": Vector3.DOWN,
		"speed": Vector2(4.4, 5.2), "energy": 0.85, "billboard": 0})
	b._add(room, fall, "RainFall")
	var splash: GPUParticles3D = b._particles({"frames": ["splash_0", "splash_1", "splash_2"],
		"pos": Vector3(-0.35, 1.31, -2.655), "box": Vector3(0.58, 0.0, 0.004), "amount": 7, "life": 0.28,
		"dir": Vector3.UP, "speed": Vector2(0.0, 0.0), "energy": 1.0, "billboard": 0, "by_age": true})
	b._add(room, splash, "RainSplash")


func _fittings() -> void:
	var paint: Material = b._block_mat("planks", 0.9, Color("#86A49F"))
	_box("Wardrobe", Vector3(2, 1.05, -2.3), Vector3(1.15, 2.1, 0.7), timber, true)
	_box("Cornice", Vector3(2, 2.1, -2.3), Vector3(1.28, 0.12, 0.8), oak)
	for side in [-1, 1]:
		_box("Door%d" % side, Vector3(2 + side * 0.27, 1.11, -1.94), Vector3(0.51, 1.75, 0.06), paint)
		_box("Pull%d" % side, Vector3(2 + side * 0.09, 1.0, -1.88), Vector3(0.06, 0.09, 0.07), brass)
	var enamel: Material = b._block_mat("plaster_wall", 0.8, Color("#C9C6BE"))
	for i in 5:
		_box("Radiator%d" % i, Vector3(-1.45 + i * 0.13, 0.42, -2.52), Vector3(0.09, 0.72, 0.18), enamel)
	_box("Pipe", Vector3(-1.18, 0.16, -2.53), Vector3(0.88, 0.08, 0.09), brass)
	_box("Shelf", Vector3(3.35, 1.45, -2.55), Vector3(1.0, 0.07, 0.32), oak)
	for i in 2:
		_box("Bracket%d" % i, Vector3(3.02 + i * 0.66, 1.31, -2.57), Vector3(0.08, 0.22, 0.2), timber)
	# Pivot at the foot so the mug can rock and creep along the shelf.
	var mug: Node3D = b._add(room, Node3D.new(), "Mug")
	mug.position = Vector3(3.12, 1.485, -2.5)
	b._box(mug, "Cup", Vector3(-0.08, 0, -0.08), Vector3(0.08, 0.19, 0.08), enamel, false)
	b._box(mug, "Rim", Vector3(-0.09, 0.18, -0.09), Vector3(0.09, 0.21, 0.09), paint, false)
	b._box(mug, "Handle", Vector3(0.08, 0.05, -0.02), Vector3(0.15, 0.15, 0.02), enamel, false)


func _landing() -> void:
	# Keep the room boundary for walking. Show the shared landing beyond it.
	room.get_node("Return1").hide()
	room.get_node("Beam1").hide()
	room.get_node("Post1").hide()
	_box("BackReturn", Vector3(4.33, 1.65, -1.56), Vector3(0.26, 3.3, 2.82), wall)
	_box("FrontReturn", Vector3(4.33, 0.44, 2.12), Vector3(0.26, 0.88, 1.7), timber)
	_box("Landing", Vector3(4.96, -0.15, 0.56), Vector3(1.52, 0.3, 1.42), timber)
	_box("Step", Vector3(4.22, 0.02, 0.56), Vector3(0.28, 0.04, 1.42), oak)
	_box("HallWall", Vector3(5.75, 1.65, 0.56), Vector3(0.18, 3.3, 1.42), wall)
	_box("HallBack", Vector3(5.06, 1.65, -0.22), Vector3(1.2, 3.3, 0.14), wall)
	for i in 2:
		_box("Jamb%d" % i, Vector3(4.23, 1.16, -0.13 + i * 1.4), Vector3(0.32, 2.32, 0.15), timber)
	_box("LandingRail", Vector3(4.33, 0.89, 2.12), Vector3(0.31, 0.09, 1.7), oak)
	_box("BeamEnd", Vector3(4.3, 3.38, -1.56), Vector3(0.43, 0.3, 2.87), timber)
	_box("Sconce", Vector3(5.03, 1.46, 0), Vector3(0.48, 0.09, 0.34), timber)
	_lamp("HallLamp", 5.03, 1.5, 0.03, 1.7)
	lights.get_node("HallLamp").omni_range = 2.9
	lights.get_node("HallLamp").position.x = 4.78
	_box("Casing", Vector3(4.2, 2.33, 0.56), Vector3(0.34, 0.14, 1.68), oak)
	_box("PhoneBoard", Vector3(4.09, 1.3, 1.25), Vector3(0.09, 0.64, 0.43), oak)
