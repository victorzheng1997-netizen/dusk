extends "res://tools/build_interior.gd"
## Rook's flat six years later. The kitchen is the right half.


func build(builder, root: Node3D) -> void:
	_prepare(builder, root, true, 4.2, 2.75, Vector3(1.0, 0, 0.4))
	var rig := root.get_node("CameraRig") as CameraRig
	rig.limits_x = Vector2(-0.2, 0.2)
	rig.limits_z = Vector2(-1.0, -0.2)
	rig.look_ahead_z = -0.9
	rig.fov = 18.5
	# This window has sky in it.
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color("#D99A6C")
	_box("Pane", Vector3(-0.3, 1.95, -2.66), Vector3(1.7, 1.4, 0.06), sky)
	# Across the street: a chimney and the ridges of the roofs opposite.
	_view_through(Vector3(-0.3, 1.95, -2.63), Rect2(200, 50, 108, 87))
	# Above the roofline in the left pane, behind the chimney and crossbar.
	var moon := WorldScale.sprite(b._tex("backdrops/moon_small"))
	moon.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	moon.shaded = false
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.offset = Vector2.ZERO
	moon.position = Vector3(-0.72, 2.26, -2.628)
	moon.visible = false
	b._add(room.get_node("View"), moon, "Moon")
	for s in [-1, 1]:
		_box("Frame%d" % s, Vector3(-0.3 + s * 0.9, 1.95, -2.62), Vector3(0.12, 1.6, 0.14), oak)
		_box("Cross%d" % s, Vector3(-0.3, 1.95 + s * 0.74, -2.62), Vector3(1.92, 0.12, 0.14), oak)
	_box("Bar", Vector3(-0.3, 1.95, -2.62), Vector3(0.07, 1.4, 0.1), oak)
	var light := OmniLight3D.new()
	light.light_color = Color("#FFC48A")
	light.light_energy = 3.0
	light.omni_range = 5.5
	light.light_specular = 0.0
	light.position = Vector3(-0.3, 2.0, -1.7)
	b._add(lights, light, "Window")
	_prop("Quilt", "bed", -2.85, 0, -1.3)
	_solid("BedBody", Vector3(-2.85, 0.48, -1.75), Vector3(2.52, 0.96, 1.46))
	_table("Table", -0.3, -1.75, 1.25, 0.8)
	_prop("Letter", "note", -0.3, 0.84, -1.6)
	_lamp("TableLamp", -0.72, 0.83, -1.85, 2.2)
	# The kitchen.
	var white: Material = b._block_mat("plaster_wall", 0.85, Color("#E9DCC4"))
	var green: Material = b._block_mat("planks", 0.85, Color("#6F8F86"))
	_box("Counter", Vector3(2.45, 0.43, -2.35), Vector3(2.7, 0.86, 0.7), green, true)
	_box("Worktop", Vector3(2.45, 0.89, -2.33), Vector3(2.8, 0.08, 0.78), white)
	for i in 4:
		_box("Line%d" % i, Vector3(1.4 + i * 0.68, 0.43, -1.99), Vector3(0.04, 0.72, 0.02), ink)
	_box("Cupboard", Vector3(2.75, 2.35, -2.5), Vector3(2.1, 0.7, 0.4), green)
	_box("Stove", Vector3(1.7, 0.95, -2.3), Vector3(0.6, 0.05, 0.5), ink)
	_prop("Pot", "kettle", 1.7, 0.97, -2.2)
	_lamp("KitchenLamp", 2.2, 0.94, -2.35, 2.6)
	# The front door and its mat. The phone sits at this end of the worktop,
	# facing out into the room (telephone.gd).
	_box("Door", Vector3(4.12, 1.1, 0.75), Vector3(0.1, 2.2, 1.1), ink)
	_cloth("mat", 3.35, 0.8)
	_cloth("rug", -0.9, 0.75)
