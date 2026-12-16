extends "res://tools/build_interior.gd"


func build(builder, root: Node3D, upstairs: bool) -> void:
	var spawn := Vector3(3.3, 0, 1.55) if upstairs else Vector3(0, 0, 2.4)
	_prepare(builder, root, upstairs, 5.25 if upstairs else 6.75, 2.95 if upstairs else 3.6, spawn)
	if upstairs:
		_bedroom()
	else:
		_kitchen()
	pools_of_light(root)
	b._build_triggers(root.get_node("Triggers"), spots)


func _kitchen() -> void:
	_window("WestWindow", -1.95, -3.6)
	_window("EastWindow", 1.75, -3.6, "horizon")
	_prop("Hutch", "dresser", -5.03, 0, -2.96)
	_solid("HutchBody", Vector3(-5, 1, -3.18), Vector3(2.48, 2, 0.86))
	_spot("ada_cups", -5, -2.83, 2.0)
	_table("Desk", -1.95, -2.81, 2.47, 1.06, true)
	_lamp("DeskLight", -2.77, 0.83, -2.78)
	_prop("Letter", "note", -1.57, 0.83, -2.47)
	_spot("ada_note", -1.95, -2.19, 2.28)
	_prop("Coat", "coat", 0.34, 0.32, -3.34)
	_spot("ada_coat", 0.34, -3.28, 0.85)
	_prop("Armchair", "chair", 2.13, 0, -2.5)
	_solid("ChairBody", Vector3(2.13, 0.5, -2.76), Vector3(1.25, 1, 1.19))
	_spot("ada_chair", 2.13, -2.39, 1.23)
	_table("KitchenTable", -4.54, 1.01, 2.53, 1.44)
	_prop("Tea", "kettle", -4.13, 0.83, 1.2)
	_lamp("TeaLight", -5.39, 0.83, 0.84, 2.1)
	_spot("ada_tea", -4.54, 1.01, 2.45, 1.36)
	_cloth("rug", 1.56, -0.75)
	_cloth("mat", 0, 2.71)
	_prop("Boots", "boots", -1.41, 0, 3.06)
	_spot("ada_boots", -1.41, 3.06, 0.75, 0.4)
	# Forward of the armchair, so Rook can walk behind it to the clock.
	_prop("Mending", "basket", 3.28, 0, -1.3)
	_spot("ada_knitting", 3.28, -1.3, 1.1, 0.4)
	_prop("Clock", "clock", 2.98, 1.45, -3.45)
	_spot("ada_clock", 3.35, -3.3, 1.1)
	_stairs(5.0, "go_up")
	_box("Threshold", Vector3(0, 0.024, 3.49), Vector3(2.0, 0.05, 0.44), oak)
	_spot("go_out", 0, 3.68, 2.08)


func _bedroom() -> void:
	_window("Dormer", -1.36, -2.95, "clouds")
	_window("NorthWindow", 3.87, -2.95, "roofs")
	_prop("Quilt", "bed", -3.77, 0, -1.55)
	_solid("BedBody", Vector3(-3.77, 0.48, -1.99), Vector3(2.52, 0.96, 1.46))
	_spot("rook_bed", -3.77, -1.6, 2.37, 0.84)
	_table("Bedside", -1.43, -2.12, 1.31, 1.02)
	_lamp("BedLight", -1.43, 0.83, -2.12)
	_table("SchoolDesk", 1.49, -2.06, 2.31, 1.05)
	_prop("Photograph", "photo", 1.18, 0.83, -1.9)
	_prop("SchoolBooks", "books", 2.14, 0.83, -2.04)
	_spot("rook_photo", 1.49, -1.63, 2.25)
	_prop("BedroomChair", "chair", -4.17, 0, 1.4)
	_solid("SeatBody", Vector3(-4.17, 0.5, 1.27), Vector3(1.28, 1, 1.01))
	_spot("rook_chair", -4.17, 1.4, 1.28, 1.0)
	_cloth("rug", -0.92, 0.65)
	_cloth("mat", 3.3, 2.05)
	_prop("OldBooks", "books", -3.11, 0, -1.07)
	_lamp("StudyLight", 0.67, 0.83, -2.16, 1.62)
	_box("Landing", Vector3(3.3, 0.02, 2.79), Vector3(2.05, 0.04, 0.33), oak)
	for s in [-1, 1]:
		_box("LandingPost%d" % s, Vector3(3.3+s*1.06, 0.42, 2.78), Vector3(0.15, 0.84, 0.15), timber)
		_box("LandingCap%d" % s, Vector3(3.3+s*1.06, 0.85, 2.78), Vector3(0.24, 0.08, 0.24), oak)
	_spot("go_down", 3.3, 3.0, 2.05)
