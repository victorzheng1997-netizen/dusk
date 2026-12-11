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
	T.ok(e.volumetric_fog_enabled and e.glow_enabled)
	# Vic 12-11: reflections must make sense. SSR loses anything off-screen and
	# cut reflections off at the frame edge, so water reflections are drawn by
	# the water shader from the lamps instead.
	T.ok(not e.ssr_enabled, "no SSR")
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
	# Glossy wet stone threw window lights into floating blobs mid-road.
	var wet: MeshInstance3D = h.get_node("World/QuayWet")
	T.ok(wet.get_active_material(0).roughness >= 0.7, "wet stone matte enough to pool light")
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


# Vic 12-11: every light needs a source you can see.
func test_every_light_has_a_visible_source():
	var h := _scene()
	for l in HarbourLayout.LIGHTS:
		T.ok(l.has("source"), "%s names a source" % l.name)
		var src: Node3D = h.get_node_or_null("Props/" + str(l.get("source", "")))
		if src == null:
			src = h.get_node_or_null("World/" + str(l.get("source", "")))
		T.ok(src != null, "%s source exists" % l.name)
		if src:
			var d := Vector2(l.pos.x - src.global_position.x, l.pos.z - src.global_position.z)
			# Facades are wide; for them only depth matters.
			var off := absf(d.y) if src is MeshInstance3D else d.length()
			T.ok(off < 1.0, "%s sits on its source (%.2f m)" % [l.name, off])
	h.free()


func test_moonlight_gives_form():
	var h := _scene()
	var moons := h.find_children("*", "DirectionalLight3D", true, false)
	T.eq(moons.size(), 1)
	if moons:
		T.ok(moons[0].shadow_enabled and moons[0].light_energy < 0.6, "dim shadowed moon")
	h.free()


func test_water_reflects_each_lamp_below_it():
	var h := _scene()
	var m := (h.get_node("World/Water") as MeshInstance3D).get_active_material(0) as ShaderMaterial
	var n := 0
	for l in HarbourLayout.LIGHTS:
		n += int(l.get("reflect", false))
	T.ok(n >= 2, "lamps that reflect %d" % n)
	T.eq(m.get_shader_parameter("reflect_count"), n)
	var pos = m.get_shader_parameter("reflect_pos")
	T.eq(pos.size(), 8)
	h.free()


# Vic 12-11: the smooth hill read as stock 3D. It is stone-walled terraces now.
func test_hill_is_terraced():
	var h := _scene()
	T.ok(not h.has_node("World/HillWest"), "no smooth slope")
	T.ok(h.has_node("World/TerraceWall1") and h.has_node("World/TerraceWall2"), "terrace walls")
	h.free()


# Octopath rule: smaller than the hero means a sprite. Grass gets tufts,
# flowers and pebbles, kept off the path and out of buildings.
func test_grass_is_dressed_with_sprites():
	var h := _scene()
	var g := h.get_node_or_null("Props/Ground")
	T.ok(g != null, "Props/Ground")
	if g:
		T.ok(g.get_child_count() >= 100, "ground sprites %d" % g.get_child_count())
		for s in g.get_children():
			var p: Vector3 = s.position
			T.ok(absf(p.x) > 1.6 or p.z < -21.0, "%s off the path" % s.name)
			T.ok(not (p.x > -14.3 and p.x < -3.7 and p.z > -8.3 and p.z < -3.7), "%s not in the inn" % s.name)
			T.ok(not (p.x > 4.7 and p.x < 12.3 and p.z > -8.3 and p.z < -4.2), "%s not in the cottage" % s.name)
	h.free()


func test_terrace_walls_wear_a_fringe():
	var h := _scene()
	var f := h.get_node_or_null("Props/Fringe")
	T.ok(f != null and f.get_child_count() >= 20, "fringe")
	if f:
		var s: Sprite3D = f.get_child(0)
		T.eq(s.billboard, BaseMaterial3D.BILLBOARD_DISABLED)
	h.free()
