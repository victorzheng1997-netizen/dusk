extends RefCounted
## World art is drawn at 64 texels per metre. Offsets measured in texels
## must keep the sizes the sets were composed at, in metres.


func _m(texels: float) -> float:
	return texels / WorldScale.TEXELS_PER_METRE


func _shader(name: String) -> String:
	return FileAccess.get_file_as_string("res://world/shaders/" + name)


func test_art_keeps_its_size_in_metres():
	for item in [
		["chars/rook/idle_down_0", Vector2(2, 2)],
		["chars/wick/idle_right_0", Vector2(1.5, 1.5)],
		["battle/wick/idle", Vector2(2, 2)],
		["props/lamp_post", Vector2(0.75, 3.5)],
		["textures/cobbles", Vector2(2, 2)],
		["textures/repairs", Vector2(2, 1.5)],
	]:
		T.eq(WorldScale.facade_size(load("res://art/world/" + item[0] + ".png")), item[1], item[0])


func test_facades_match_their_paintings_and_walls():
	var metres := {"InnFront": Vector2(10, 6), "InnSide": Vector2(4, 6), "CottageFront": Vector2(7, 4.5), "CottageSide": Vector2(3.5, 4.5)}
	for house in ["WestHouseFront", "EastHouseFront", "EndHouseFront"]:
		metres[house] = Vector2(7, 4.5)
	for f in HarbourLayout.FACADES:
		T.eq(load("res://art/world/facades/%s.png" % f.tex).get_size(), f.size_px, f.name)
		T.eq(f.size_px / WorldScale.TEXELS_PER_METRE, metres[f.name], f.name)


func test_every_character_shares_the_idle_foot_line():
	# Eight clear rows, then the feet. A low frame would sink into the quay.
	for who in ["rook", "wick", "tobias", "lad", "gull", "kit", "bryony", "lettie", "ferris", "harrow", "grace", "pike"]:
		var image: Image = load("res://art/world/chars/%s/idle_down_0.png" % who).get_image()
		var used := image.get_used_rect()
		T.eq(image.get_height() - used.end.y, 8, who)


func test_glass_region_lies_on_the_lamp():
	var lamp: Image = load("res://art/world/props/lamp_post.png").get_image()
	var region: Rect2 = HarbourLayout.PROP_GLOWS.lamp_post
	T.ok(Rect2(Vector2.ZERO, lamp.get_size()).encloses(region))
	T.eq(region.size / WorldScale.TEXELS_PER_METRE, Vector2(0.40625, 0.4375))
	# The light hangs inside the glass that appears to give it off.
	var centre := _m(lamp.get_height() - region.get_center().y)
	T.ok(absf(centre - HarbourLayout.LAMP_HEAD) < 0.1, "glass at %.2f m" % centre)


func test_flames_keep_their_place_on_the_tail():
	# A coordinate alone can stay constant when the visible tip moves.
	for pose in BattleFighter.FLAME_TEXELS:
		var frame: Image = load("res://art/world/battle/wick/%s.png" % pose).get_image()
		var tip: Vector2 = BattleFighter.FLAME_TEXELS[pose]
		var color := frame.get_pixelv(Vector2i(tip))
		T.ok(color.a == 1.0 and color.r > 0.91 and color.b < 0.55, pose)
	T.eq(_m(BattleFighter.FOOT_INSET), 0.125)


func test_motion_and_sky_keep_their_reach():
	T.ok(is_equal_approx(HarbourLayout.SKY.texel_m, 0.046))
	var sky: Texture2D = load("res://art/world/backdrops/%s.png" % HarbourLayout.SKY.tex)
	T.ok(is_equal_approx(sky.get_width() * HarbourLayout.SKY.texel_m, 147.2))
	for d in HarbourLayout.DRESSING:
		if d.name == "MooredBoat":
			T.ok(is_equal_approx(d.pos.y, -1.975))
			T.ok(is_equal_approx(_m(d.bob), 0.03125))
		elif d.name == "TreeByInn":
			T.ok(is_equal_approx(_m(d.sway), 0.0625))


func test_shaders_share_the_texel_grid():
	T.ok(_shader("sway.gdshaderinc").contains("TEXEL = 1.0 / %.1f" % WorldScale.TEXELS_PER_METRE))
	T.ok(_shader("water.gdshaderinc").contains("texel_density = %.1f" % WorldScale.TEXELS_PER_METRE))
	T.ok(_shader("marsh_bank.gdshader").contains("density = %.1f" % WorldScale.TEXELS_PER_METRE))
	T.ok(_shader("backdrop.gdshader").contains("texel_m = %.3f" % HarbourLayout.SKY.texel_m))


func test_ending_skyline_fits_the_reference_grid():
	var card := EndingCard.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	var sky := card.get_child(0) as TextureRect
	T.eq(card.size, Vector2(640, 360))
	T.eq(sky.texture.get_size() * sky.scale, Vector2(1600, 480))
	T.ok(Rect2(sky.position, sky.texture.get_size() * sky.scale).encloses(Rect2(Vector2.ZERO, card.size)))
	card.free()


func test_kneeling_offer_and_standing_pet_keep_their_silhouettes():
	var offer: Image = load("res://art/world/chars/rook/pose_offer.png").get_image()
	var pet: Image = load("res://art/world/chars/rook/pose_pet.png").get_image()
	var kneel: Image = load("res://art/world/chars/rook/pose_kneel.png").get_image()
	# The offered hand reaches farther while Rook stays on one knee.
	T.eq(offer.get_used_rect().position.y, kneel.get_used_rect().position.y)
	T.ok(offer.get_used_rect().end.x > kneel.get_used_rect().end.x)
	T.ok(pet.get_used_rect().position.y < offer.get_used_rect().position.y)


func test_wick_breathes_without_moving_the_flame():
	for pair in [["sleep", "sleep_breathe"], ["sit", "sit_breathe"]]:
		T.eq(Follower.POSE_FLAMES[pair[0]], Follower.POSE_FLAMES[pair[1]])
	T.eq(BattleFighter.FLAME_TEXELS.idle, BattleFighter.FLAME_TEXELS.breathe)


func test_room_finishes_match_the_building():
	var walls := {
		"inn": "inn_panelling", "inn_room": "inn_panelling",
		"cottage": "whitewash", "bedroom": "whitewash", "office": "office_boards",
	}
	for id in walls:
		var room: Node = load("res://maps/%s.tscn" % id).instantiate()
		for part in ["Floor", "Plaster", "Return-1", "Return1"]:
			var finish: String = "planks_quiet" if part == "Floor" else walls[id]
			var mesh := room.get_node("World/" + part) as MeshInstance3D
			var mat := mesh.material_override as StandardMaterial3D
			T.eq(mat.albedo_texture, load("res://art/world/textures/%s.png" % finish), id + "/" + part)
			T.ok(mat.normal_enabled and mat.normal_texture == load("res://art/world/normals/%s.png" % finish), id + "/" + part + " relief")
			T.eq(mat.uv1_scale, Vector3.ONE * 0.5, id + "/" + part + " texel density")
		room.free()


func test_inn_fixtures_follow_their_own_lights():
	for pair in [["inn", "StoresLight"], ["inn_room", "WallCandle"]]:
		var room: Node = load("res://maps/%s.tscn" % pair[0]).instantiate()
		var glass := room.get_node("World/%s/Glass" % pair[1]) as LampGlass
		var light := room.get_node("Lights/" + pair[1]) as FlickerLight
		T.eq(glass.get_node(glass.light_path), light)
		var centre: Vector3 = glass.get_parent().position + glass.position
		T.ok(is_equal_approx(light.position.x, centre.x))
		T.ok(is_equal_approx(light.position.y, centre.y))
		room.free()
