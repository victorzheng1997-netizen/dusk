extends "res://tools/build_interior.gd"
## THROWAWAY. The room at 6 Laundry Row.


func build(builder, root: Node3D) -> void:
	_prepare(builder, root, true, 4.2, 2.75, Vector3(2.7, 0, 1.2))
	var rig := root.get_node("CameraRig") as CameraRig
	rig.limits_x = Vector2(-0.2, 0.2)
	rig.limits_z = Vector2(-1.0, -0.2)
	rig.look_ahead_z = -0.9
	rig.fov = 18.5
	# The window looks at a brick wall.
	_box("Pane", Vector3(-0.35, 1.95, -2.66), Vector3(1.3, 1.3, 0.06), b._block_mat("quay_wall", 0.9, Color("#8A6A62")))
	for s in [-1, 1]:
		_box("Frame%d" % s, Vector3(-0.35 + s * 0.68, 1.95, -2.62), Vector3(0.12, 1.5, 0.14), oak)
		_box("Cross%d" % s, Vector3(-0.35, 1.95 + s * 0.68, -2.62), Vector3(1.48, 0.12, 0.14), oak)
	var light := OmniLight3D.new()
	light.light_color = Color("#B9C4E8")
	light.light_energy = 2.2
	light.omni_range = 4.5
	light.light_specular = 0.0
	light.position = Vector3(-0.35, 2.0, -1.9)
	b._add(lights, light, "Window")
	_prop("Quilt", "bed", -2.85, 0, -1.3)
	_solid("BedBody", Vector3(-2.85, 0.48, -1.75), Vector3(2.52, 0.96, 1.46))
	_table("Table", 0.15, -1.7, 1.35, 0.9)
	_lamp("TableLamp", -0.25, 0.83, -1.75, 2.6)
	_box("Wardrobe", Vector3(2.0, 1.05, -2.3), Vector3(1.15, 2.1, 0.7), timber, true)
	_box("WardrobeLine", Vector3(2.0, 1.05, -1.94), Vector3(0.05, 1.9, 0.03), ink)
	for i in 5:
		_box("Radiator%d" % i, Vector3(-1.45 + i * 0.13, 0.42, -2.52), Vector3(0.09, 0.72, 0.18), b._block_mat("plaster_wall", 0.8, Color("#C9C6BE")))
	_box("Shelf", Vector3(3.35, 1.45, -2.55), Vector3(1.0, 0.07, 0.32), oak)
	_box("Mug", Vector3(3.2, 1.58, -2.5), Vector3(0.16, 0.19, 0.16), b._block_mat("plaster_wall", 0.7, Color("#E8D9B8")))
	# The door to the landing, and the phone just outside it.
	_box("Door", Vector3(4.12, 1.1, 0.35), Vector3(0.1, 2.2, 1.1), ink)
	_box("Phone", Vector3(4.02, 1.3, 1.25), Vector3(0.12, 0.42, 0.3), b._block_mat("plaster_wall", 0.5, Color("#2E2A33")))
	_cloth("rug", -0.6, 0.55)
