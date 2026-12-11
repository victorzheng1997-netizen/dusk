extends RefCounted


func _scene() -> Node3D:
	var h: Node3D = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	return h


func test_loads_with_parts():
	var h := _scene()
	for n in ["World", "Props", "Lights", "Environment", "Fog", "Spawn"]:
		T.ok(h.has_node(n), n)
	for n in ["QuaySlab", "QuayWet", "QuayWall", "Water", "PierDeck", "Inn", "Cottage"]:
		T.ok(h.has_node("World/" + n), "World/" + n)
	T.eq(h.get_node("Spawn").position, Vector3(0, 0, 1))
	h.free()


func test_every_block_material_is_at_density():
	var h := _scene()
	var n := 0
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		if m is StandardMaterial3D and m.uv1_triplanar:
			n += 1
			T.eq(m.uv1_scale.x * m.albedo_texture.get_width(), 32.0, mi.name)
	T.ok(n >= 6, "triplanar blocks %d" % n)
	h.free()


func test_environment_features():
	var h := _scene()
	var e: Environment = h.get_node("Environment").environment
	T.ok(e.volumetric_fog_enabled and e.glow_enabled and e.ssr_enabled)
	T.eq(e.tonemap_mode, Environment.TONE_MAPPER_AGX)
	T.ok(h.get_node("Fog").get_child_count() >= 2, "fog banks")
	h.free()


func test_shadow_light_budget():
	var h := _scene()
	var n := 0
	for l in h.find_children("*", "Light3D", true, false):
		n += int(l.shadow_enabled)
	T.ok(n >= 1 and n <= 4, "shadow lights %d" % n)
	h.free()


func test_sprites_use_world_scale():
	var h := _scene()
	var sprites := h.find_children("*", "Sprite3D", true, false)
	T.ok(sprites.size() >= 5, "props %d" % sprites.size())
	for s in sprites:
		T.eq(s.pixel_size, 1.0 / 32.0, s.name)
	h.free()


func test_flicker_light_varies():
	var l := FlickerLight.new()
	l.base_energy = 1.0
	l.flicker = 0.3
	var seen := {}
	for t in [0.0, 0.5, 1.0, 1.7]:
		l.sample(t)
		seen[snappedf(l.light_energy, 0.001)] = true
		T.ok(l.light_energy >= 0.7 - 0.001 and l.light_energy <= 1.3 + 0.001)
	T.ok(seen.size() > 1, "energy changes over time")
	l.free()


func test_water_and_wet_stone():
	var h := _scene()
	var water: MeshInstance3D = h.get_node("World/Water")
	var m := water.get_active_material(0) as ShaderMaterial
	T.ok(m != null and m.shader.resource_path.ends_with("water.gdshader"), "water shader")
	if m:
		T.eq(m.get_shader_parameter("texel_density"), 32.0)
		T.ok(m.get_shader_parameter("normal_a") is Texture2D and m.get_shader_parameter("normal_b") is Texture2D)
	var wet: MeshInstance3D = h.get_node("World/QuayWet")
	T.ok(is_equal_approx(wet.get_active_material(0).roughness, 0.3), "wet roughness")
	var dry: MeshInstance3D = h.get_node("World/QuaySlab")
	T.ok(is_equal_approx(dry.get_active_material(0).roughness, 0.85), "dry roughness")
	h.free()


func test_lamp_posts_glow_and_do_not_block_their_light():
	var h := _scene()
	var lamp: Sprite3D = h.get_node("Props/LampWest")
	T.eq(lamp.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var glass: Sprite3D = lamp.get_node("Glass")
	T.ok(not glass.shaded and glass.region_enabled)
	h.free()
