extends RefCounted
## The window in Rook's flat looks out on rooftops that follow the sky's hour.


func test_flat_window_shows_roofs_tinted_by_the_pane():
	var flat: Node3D = load("res://prologue/flat.tscn").instantiate()
	var view := flat.get_node_or_null("World/View") as WindowView
	T.ok(view != null, "the flat has a window view")
	if view:
		var roofs := view.get_node_or_null("Roofs") as Sprite3D
		T.ok(roofs != null and roofs.texture.resource_path.ends_with("hill_roofs.png"), "the view shows the rooftops")
		T.ok(roofs != null and roofs.region_enabled, "the rooftops are cropped to the opening")
		var pane := flat.get_node("World/Pane") as MeshInstance3D
		var night := Color("#1B2342")
		(pane.material_override as StandardMaterial3D).albedo_color = night
		view._process(0.0)
		if roofs:
			var want := Color(night.r * WindowView.SHADE, night.g * WindowView.SHADE, night.b * WindowView.SHADE)
			T.ok(roofs.modulate.is_equal_approx(want), "the rooftops are a silhouette against the night pane: %s" % roofs.modulate)
		var moon := view.get_node_or_null("Moon") as Sprite3D
		T.ok(moon != null and moon.visible and moon.texture.get_size() == Vector2(32, 32), "the small moon shows at night")
		(pane.material_override as StandardMaterial3D).albedo_color = Color("#A9AFC4")
		view._process(0.0)
		T.ok(moon != null and not moon.visible, "the moon fades by grey morning")
	flat.free()


func test_laundry_row_window_is_a_close_wall_with_sky_and_washing():
	var room: Node3D = load("res://prologue/laundry.tscn").instantiate()
	var pane := room.get_node("World/Pane") as MeshInstance3D
	T.ok((pane.material_override as StandardMaterial3D).albedo_texture != null, "the brick wall the script describes stays")
	var sky := room.get_node_or_null("World/Sky") as MeshInstance3D
	T.ok(sky != null and (sky.material_override as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "a strip of night above it")
	var washing := room.get_node_or_null("World/Washing") as Sprite3D
	T.ok(washing != null and washing.region_enabled and washing.texture.resource_path.ends_with("washing_line.png"), "washing hangs across the gap")
	T.ok(room.get_node_or_null("World/View") == null, "no rooftops: that's the flat's view")
	room.free()


## Part 4 is a wet first night. The rain falls in the gap between the bricks
## and the glass, inside the opening, and splashes at its foot.
func test_laundry_row_rain_falls_in_front_of_the_bricks():
	var room: Node3D = load("res://prologue/laundry.tscn").instantiate()
	var fall := room.get_node_or_null("World/RainFall") as GPUParticles3D
	var splash := room.get_node_or_null("World/RainSplash") as GPUParticles3D
	T.ok(fall != null, "rain falls past the window")
	T.ok(splash != null, "drops splash at the foot of the opening")
	if fall:
		var box := (fall.process_material as ParticleProcessMaterial).emission_box_extents
		T.ok(absf(fall.position.x + 0.35) <= 0.1, "centred on the window: %s" % fall.position)
		T.ok(fall.position.z > -2.68 and fall.position.z < -2.51, "between the bricks and the frame: %s" % fall.position)
		T.ok(box.x <= 0.62, "inside the 1.3 m opening: %s" % box)
	if splash:
		T.ok(absf(splash.position.y - 1.30) <= 0.15, "at the foot of the opening: %s" % splash.position)
	room.free()


## Vic 12-15: most windows looked out on the same moonlit sea. No two
## windows in one room may show the same view.
func test_windows_in_a_room_look_out_on_different_views():
	var rooms := {"cottage": ["WestWindow", "EastWindow"], "bedroom": ["Dormer", "NorthWindow"],
		"office": ["BackWindow", "EastWindow"]}
	for map_id in rooms:
		var room: Node3D = load("res://maps/%s.tscn" % map_id).instantiate()
		var seen := []
		for id in rooms[map_id]:
			var pane := room.get_node("World/" + id) as Sprite3D
			var mat := pane.material_override as ShaderMaterial
			var look := "painted, mirrored" if pane.flip_h else "painted"
			if mat:
				look = "%s %s" % [mat.get_shader_parameter("sky").resource_path, mat.get_shader_parameter("sky_at")]
			T.ok(look not in seen, "%s %s has its own view (%s)" % [map_id, id, look])
			seen.append(look)
		room.free()
	# The inn's two rooms face different ways, and the taproom looks across at the town.
	var inn: Node3D = load("res://maps/inn.tscn").instantiate()
	var tap := (inn.get_node("World/Rain") as Sprite3D).material_override as ShaderMaterial
	T.ok(tap != null and tap.get_shader_parameter("use_roofs"), "the taproom looks out on roofs")
	inn.free()
	var upstairs: Node3D = load("res://maps/inn_room.tscn").instantiate()
	T.ok((upstairs.get_node("World/Sea") as Sprite3D).flip_h, "the inn room sees the bay from the other side")
	upstairs.free()


## A lamp the story puts out stops glowing: its lit glass follows its light.
func test_a_lamp_put_out_stops_glowing():
	var room: Node3D = load("res://maps/cottage.tscn").instantiate()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(room)
	var glass := room.get_node("World/DeskLight/Glass") as LampGlass
	T.ok(glass != null, "the desk lamp's glass follows its light")
	if glass:
		glass._process(0.0)
		T.ok(glass.visible, "lit lamp glows")
		room.get_node("Lights/DeskLight").hide()
		glass._process(0.0)
		T.ok(not glass.visible, "a lamp put out stops glowing")
	room.queue_free()
