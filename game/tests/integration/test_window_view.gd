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
