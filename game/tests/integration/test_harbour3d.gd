extends RefCounted


func _scene() -> Node3D:
	var h: Node3D = load("res://maps/harbour.tscn").instantiate()
	h.run_dialogue = false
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
			T.eq(m.uv1_scale.x * m.albedo_texture.get_width(), 64.0, mi.name)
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
		# Stand-ins from the 2D build are scaled up until Sol's sprites land.
		if s.texture and s.texture.resource_path.contains("/placeholder/"):
			continue
		T.eq(s.pixel_size, 1.0 / 64.0, s.name)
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
		T.eq(m.get_shader_parameter("texel_density"), 64.0)
		T.ok(m.get_shader_parameter("normal_a") is Texture2D and m.get_shader_parameter("normal_b") is Texture2D)
	# Glossy wet stone threw window lights into floating blobs mid-road.
	for part in ["QuaySlab", "QuayWet"]:
		var mat := h.get_node("World/" + part).get_active_material(0) as ShaderMaterial
		T.eq(mat.get_shader_parameter("density"), WorldScale.TEXELS_PER_METRE)
		T.eq(mat.get_shader_parameter("normal_depth"), HarbourLayout.NORMAL_SCALE)
		var name := "cobbles.png" if part == "QuaySlab" else "cobbles_wet.png"
		for param in ["stone", "normals", "relief"]:
			var tex := mat.get_shader_parameter(param) as Texture2D
			T.eq(tex.resource_path.get_file(), name)
			T.eq(tex.get_size(), mat.get_shader_parameter("stone").get_size())
		var rough: float = mat.get_shader_parameter("roughness")
		if part == "QuayWet":
			T.ok(rough >= 0.7, "wet stone matte enough to pool light")
		else:
			T.ok(is_equal_approx(rough, 0.85), "dry roughness")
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


func test_ground_cards_do_not_share_overlapping_planes():
	var h := _scene()
	var rows := {}
	for s: Sprite3D in h.get_node("Props/Ground").get_children():
		var row := Vector2(s.position.y, s.position.z)
		var others: Array = rows.get_or_add(row, [])
		for other: Sprite3D in others:
			var widths := s.texture.get_width() + other.texture.get_width()
			T.ok(absf(s.position.x - other.position.x) >= WorldScale.px(widths * 0.5), "%s overlaps %s" % [s.name, other.name])
		others.append(s)
	h.free()


func test_final_treads_meet_the_terrace_without_overlap():
	var h := _scene()
	var steps := 0
	for i in HarbourLayout.STEPS.size():
		steps += HarbourLayout.STEPS[i].count
		var tread := h.get_node("World/Tread%d" % (steps - 1)) as MeshInstance3D
		var path := h.get_node("World/TerracePath%d" % (i + 1)) as MeshInstance3D
		var back := tread.position.z + tread.get_aabb().position.z
		var lip := path.position.z + path.get_aabb().end.z
		T.ok(is_equal_approx(back, lip), "stair flight %d" % i)
	h.free()


func test_terrace_walls_wear_a_fringe():
	var h := _scene()
	var f := h.get_node_or_null("Props/Fringe")
	T.ok(f != null and f.get_child_count() >= 20, "fringe")
	if f:
		var s: Sprite3D = f.get_child(0)
		T.eq(s.billboard, BaseMaterial3D.BILLBOARD_DISABLED)
	h.free()


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _ticks(n: int) -> void:
	for i in n:
		await _tree().physics_frame


func test_harbour_has_npcs_and_triggers():
	var h := _scene()
	for n in ["Tobias", "Lad", "Gull"]:
		T.ok(h.get_node_or_null("Npcs/" + n) is Npc, "Npcs/" + n)
	T.eq(h.get_node("Npcs/Tobias").dlg_label, "keeper")
	T.eq(h.get_node("Npcs/Lad").hidden_if_flag, "lad_gone")
	T.eq(h.get_node("Npcs/Gull").hidden_if_flag, "gull_befriended")
	var required := []
	for n in ["PierEnd", "AdaDoor", "InnDoor", "QuaySteps"]:
		var t = h.get_node_or_null("Triggers/" + n)
		T.ok(t is Trigger, "Triggers/" + n)
		if t is Trigger and t.required_for_slice:
			required.append(t.trigger_id)
	required.sort()
	T.eq(required, ["ada_door", "pier_end", "quay_steps"])
	T.eq(h.get_node("Triggers/QuaySteps").kind, "step")
	T.eq(h.get_node("Triggers/QuaySteps").requires_flag, "gull_befriended")
	T.ok(h.has_node("World/EastBarricade"), "barricade wall")
	h.free()


func test_npcs_stand_on_the_quay():
	var h := _scene()
	await _ticks(2)
	var space := h.get_world_3d().direct_space_state
	for n in h.get_node("Npcs").get_children():
		var from: Vector3 = n.global_position + Vector3(0, 1, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -2.1, 0), 1, [n.get_rid()])
		T.ok(not space.intersect_ray(q).is_empty(), "%s stands on ground" % n.name)
	h.free()


func _walk_east(h: Node3D, z: float, ticks: int) -> float:
	var r: Walker = h.get_node("Rook")
	r.global_position = Vector3(14, 0.05, z)
	r.reset_physics_interpolation()
	r.running = true
	r.input_override = Vector2(1, 0)
	await _ticks(ticks)
	r.input_override = Vector2.ZERO
	return r.global_position.x


# Review Focus 1: no lane round the lad while he's there.
func test_lad_shuts_every_lane():
	var h := _scene()
	for z in [-8.5, -6.0, -4.2, -2.0, 0.0, 1.2, 2.2]:
		var x: float = await _walk_east(h, z, 120)
		T.ok(x < 16.4, "lane z %.1f stopped at x %.2f" % [z, x])
	h.free()


func test_lane_opens_when_lad_gone():
	var h := _scene()
	(h.get_node("Npcs/Lad") as Npc).set_present(false)
	var x: float = await _walk_east(h, 1.7, 120)
	T.ok(x > 18.0, "past the gate at x %.2f" % x)
	h.free()


func test_tobias_lantern_has_source():
	var h := _scene()
	var l = h.get_node_or_null("Npcs/Tobias/Lantern")
	T.ok(l is OmniLight3D, "lantern light")
	if l is OmniLight3D:
		T.ok(l.light_cull_mask & 1, "lights the world, not only characters")
	h.free()


func test_lantern_light_falls_inside_the_painted_glass():
	var h := _scene()
	var keeper := h.get_node("Npcs/Tobias") as Npc
	var light := keeper.get_node("Lantern") as OmniLight3D
	var sprite := keeper.get_node("Sprite") as Sprite3D
	T.eq(light.position, Npc.lantern_position(keeper.start_facing, ""))
	for direction in ["left", "right", "down", "up"]:
		keeper.facing = direction
		for frame in ["", "dip", "regret"]:
			keeper.set_pose(frame)
			var image := sprite.texture.get_image()
			var x := floori(image.get_width() * 0.5 + light.position.x / sprite.pixel_size)
			if sprite.flip_h:
				x = image.get_width() - 1 - x
			var y := image.get_height() - keeper.foot_inset_px - roundi(light.position.y / sprite.pixel_size)
			var colour := image.get_pixel(x, y)
			T.ok(colour.is_equal_approx(Color("#F8C786")), "%s %s glass at %d,%d" % [direction, frame, x, y])
	h.free()


# The lad and Gull stood in the dark on the first chunk 1 capture.
func test_east_quay_npcs_stand_in_lamplight():
	for who in ["Lad", "Gull"]:
		var pos: Vector3
		for d in HarbourLayout.NPCS:
			if d.name == who:
				pos = d.pos
		var lit := false
		for l in HarbourLayout.LIGHTS:
			if Vector2(l.pos.x - pos.x, l.pos.z - pos.z).length() < 0.6 * l.radius:
				lit = true
		T.ok(lit, "%s is within a lamp's pool" % who)


# Review (critical): the terraces were a way round the lad.
func test_terraces_do_not_go_round_the_lad():
	var h := _scene()
	var r: Walker = h.get_node("Rook")
	for start in [Vector3(14, 2.05, -12), Vector3(14, 4.05, -18)]:
		r.global_position = start
		r.reset_physics_interpolation()
		r.running = true
		r.input_override = Vector2(1, 0)
		await _ticks(150)
		r.input_override = Vector2(0, 1)
		await _ticks(150)
		r.input_override = Vector2.ZERO
		T.ok(r.global_position.x < 16.4, "from %s ended at %s" % [start, r.global_position])
	h.free()


# Look pass 3: moonlight on the water. The moon is at infinity, so its
# glade sits at a fixed offset from the camera, like the real thing.
func test_water_draws_the_moon_glade():
	var h := _scene()
	var m := (h.get_node("World/Water") as MeshInstance3D).get_active_material(0) as ShaderMaterial
	T.ok(m.get_shader_parameter("moon_strength") > 0.0, "moon glade on")
	T.eq(m.get_shader_parameter("moon_offset_x"), HarbourLayout.MOON.sky_offset_x)
	T.ok(m.get_shader_parameter("moon_sheen") > 0.0, "moonlit wave crests")
	h.free()


# Look pass 3: Octopath's glow, a vignette and warm-cool grading, drawn
# under the UI so dialogue and menus stay clean.
func test_grade_and_glow():
	var h := _scene()
	var e: Environment = h.get_node("Environment").environment
	T.ok(e.glow_intensity >= 1.2, "glow %.2f" % e.glow_intensity)
	T.ok(e.glow_hdr_threshold <= 0.9, "threshold %.2f" % e.glow_hdr_threshold)
	# Crisp, not hazy (Vic, 12-11): no full-frame bloom, faint distance fog.
	T.eq(e.glow_bloom, 0.0)
	T.ok(e.fog_density <= 0.005, "distance fog %.3f" % e.fog_density)
	T.ok(e.volumetric_fog_density <= 0.01, "volumetric fog %.3f" % e.volumetric_fog_density)
	var g = h.get_node_or_null("Grade")
	T.ok(g is CanvasLayer, "grade layer")
	if g is CanvasLayer:
		T.ok(g.layer < 10, "under the dialogue box (layer 10)")
		var m := (g.get_node("Rect") as ColorRect).material as ShaderMaterial
		T.ok(m.get_shader_parameter("vignette") > 0.0, "vignette")
		T.ok(m.get_shader_parameter("split_tone") > 0.0, "warm-cool split tone")
	h.free()


# Look pass 3: grass, flowers and wall weeds sway in the wind, in whole
# texels. Pebbles do not.
func test_grass_and_weeds_sway():
	var h := _scene()
	var swaying := 0
	for s in h.get_node("Props/Ground").get_children():
		var m := (s as Sprite3D).material_override as ShaderMaterial
		var pebble := (s as Sprite3D).texture.resource_path.ends_with("pebbles.png")
		if pebble:
			T.ok(m == null, "%s stays still" % s.name)
		elif m:
			swaying += 1
			T.eq(m.shader.resource_path, "res://world/shaders/sway.gdshader")
			T.eq(m.get_shader_parameter("tex"), (s as Sprite3D).texture)
			T.ok(m.get_shader_parameter("billboard_y"), "%s faces the camera" % s.name)
	T.ok(swaying >= 80, "swaying ground sprites %d" % swaying)
	var f: Sprite3D = h.get_node("Props/Fringe").get_child(0)
	var fm := f.material_override as ShaderMaterial
	T.ok(fm != null and not fm.get_shader_parameter("billboard_y"), "fringe sways flat to its wall")
	h.free()


# Look pass 3: every block whose texture has one of Sol's height maps wears
# its normal map, and roofs use the deeper slate.
func test_blocks_wear_normal_maps():
	var h := _scene()
	var lit := 0
	var roofs := 0
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		if not (m is StandardMaterial3D and m.uv1_triplanar):
			continue
		var name: String = m.albedo_texture.resource_path.get_file()
		T.ok(not name.begins_with("slate_roof.png"), "%s uses slate_roof_v2" % mi.name)
		roofs += int(name == "slate_roof_v2.png")
		if ResourceLoader.exists("res://art/world/normals/" + name):
			lit += 1
			T.ok(m.normal_enabled, "%s normal on" % mi.name)
			T.eq(m.normal_texture.resource_path, "res://art/world/normals/" + name)
	T.ok(lit >= 6, "blocks with normal maps %d" % lit)
	T.ok(roofs >= 2, "slate_roof_v2 roofs %d" % roofs)
	h.free()


# Look pass 3: climbing the hill reveals Sol's night sky behind a skyline on
# the crest. The sky hangs off the camera, as if at infinity, behind
# everything, unlit and unfogged; clouds drift and the moon glows.
func test_sky_and_skyline():
	var h := _scene()
	var sky := h.get_node_or_null("CameraRig/Camera/Sky")
	T.ok(sky != null, "sky on the camera")
	if sky:
		var flat := (sky.get_node("Flat") as MeshInstance3D).material_override as ShaderMaterial
		T.eq(flat.shader.resource_path, "res://world/shaders/backdrop.gdshader")
		T.eq(flat.get_shader_parameter("tex").resource_path, "res://art/world/backdrops/%s.png" % HarbourLayout.SKY.tex)
		T.ok(flat.shader.code.contains("unshaded") and flat.shader.code.contains("fog_disabled"), "unlit, unfogged")
		var clouds := (sky.get_node("Clouds") as MeshInstance3D).material_override as ShaderMaterial
		T.ok(clouds.get_shader_parameter("scroll_speed") != 0.0, "clouds drift")
		var moon := (sky.get_node("Moon") as MeshInstance3D).material_override as ShaderMaterial
		T.ok(moon.get_shader_parameter("energy") > 1.0, "moon glows")
		T.ok((sky.get_node("Flat") as Node3D).position.z < (sky.get_node("Moon") as Node3D).position.z, "moon in front of the sky")
		T.ok((sky.get_node("Moon") as Node3D).position.z < (sky.get_node("Clouds") as Node3D).position.z, "clouds cross the moon")
		var beam := (sky.get_node("Lighthouse") as MeshInstance3D).material_override as ShaderMaterial
		T.ok(beam.get_shader_parameter("glow_energy") > 0.0 and beam.get_shader_parameter("pulse_speed") > 0.0, "far lighthouse beam turns")
	var line := h.get_node_or_null("Skyline")
	T.ok(line != null and line.get_child_count() >= 5, "skyline")
	if line:
		for s in line.get_children():
			T.ok(absf(s.position.y - 7.0) < 0.01, "%s stands on the crest" % s.name)
		var chapel := (line.get_node("Chapel") as Sprite3D).material_override as ShaderMaterial
		T.ok(chapel.get_shader_parameter("glow_energy") > 0.0, "chapel windows lit")
	h.free()


# Look pass 3: Sol's set dressing. The moored boat bobs, the string
# lanterns glow, the washing hangs and swings from its line, puddles lie flat
# and glossy, and foreground posts stand in the water near the camera.
func test_set_dressing():
	var h := _scene()
	var d := h.get_node_or_null("Props/Dressing")
	T.ok(d != null, "Props/Dressing")
	if d:
		var boat := d.get_node("MooredBoat") as Sprite3D
		T.ok((boat.material_override as ShaderMaterial).get_shader_parameter("bob_px") > 0.0, "boat bobs")
		T.ok(boat.position.y < -1.6, "boat sits in the water")
		var lan := (d.get_node("StringLanterns") as Sprite3D).material_override as ShaderMaterial
		T.ok(lan.get_shader_parameter("self_glow") > 0.0, "lanterns glow")
		var wash := (d.get_node("WashingLine") as Sprite3D).material_override as ShaderMaterial
		T.ok(wash.get_shader_parameter("hang"), "washing swings from the line")
		for n in ["FgPostWest", "FgPostEast", "FgNet"]:
			T.ok((d.get_node(n) as Node3D).position.z > HarbourLayout.QUAY_EDGE_Z + 4.0, "%s in the foreground" % n)
	var puddles := h.get_node_or_null("Props/Puddles")
	T.ok(puddles != null and puddles.get_child_count() >= 3, "puddles")
	if puddles:
		var p := puddles.get_child(0) as MeshInstance3D
		T.eq((p.mesh as QuadMesh).orientation, PlaneMesh.FACE_Y)
		T.ok((p.material_override as StandardMaterial3D).roughness < 0.2, "puddles are glossy")
	h.free()


# Look pass 3: moths and dust at the lamps, embers off Wick's flame, mist
# over the water, leaves on the hill, terns overhead. Pixel particles: Sol's
# frames on quads, hard alpha, fading by dither.
func test_ambient_particles():
	var h := _scene()
	var fx := h.get_node_or_null("Fx")
	T.ok(fx != null, "Fx")
	var want := ["MothsLampWest", "DustLampWest", "Mist", "Leaves", "Terns"]
	for n in want:
		var p := fx.get_node_or_null(n) if fx else null
		T.ok(p is GPUParticles3D, "%s particles" % n)
		if p is GPUParticles3D:
			T.ok(p.emitting and p.amount > 0, "%s emits" % n)
			var m := (p.draw_pass_1 as QuadMesh).material as ShaderMaterial
			T.eq(m.shader.resource_path, "res://world/shaders/fx.gdshader")
			T.ok(m.get_shader_parameter("f0") is Texture2D, "%s has Sol's frame" % n)
	T.ok(h.get_node_or_null("Wick/Embers") is GPUParticles3D, "Wick's embers")
	h.free()


# Look pass 3: everyone stands on a soft contact shadow.
func test_contact_shadows():
	var h := _scene()
	for path in ["Rook", "Wick", "Npcs/Tobias", "Npcs/Lad", "Npcs/Gull"]:
		var s := h.get_node_or_null(path + "/Shadow") as MeshInstance3D
		T.ok(s != null, "%s shadow" % path)
		if s:
			T.eq((s.mesh as QuadMesh).orientation, PlaneMesh.FACE_Y)
			T.ok(s.position.y > 0.0 and s.position.y < 0.05, "%s shadow on the ground" % path)
	h.free()


# Look pass 3: --dev-weather=rain turns on rain, splashes and ripples and
# wets the stone; it is off by default.
func test_rain_weather():
	var h := _scene()
	var w := h.get_node_or_null("CameraRig/Weather")
	T.ok(w != null, "weather rig")
	if w:
		T.ok(not w.raining, "dry by default")
		T.ok(not (w.get_node("Rain") as GPUParticles3D).emitting, "no rain")
		var cobbles: ShaderMaterial = h.get_node("World/QuaySlab").get_active_material(0)
		var path: StandardMaterial3D = h.get_node("World/PathFoot").get_active_material(0)
		var dry: float = cobbles.get_shader_parameter("roughness")
		var path_dry := path.roughness
		w.set_rain(true)  # Reapplying the same weather must not compound wetness.
		w.set_rain(true)
		for n in ["Rain", "Splashes", "Ripples"]:
			T.ok((w.get_node(n) as GPUParticles3D).emitting, "%s on" % n)
		T.eq(cobbles.get_shader_parameter("roughness"), dry * Weather.WET_ROUGHNESS)
		T.eq(path.roughness, path_dry * Weather.WET_ROUGHNESS)
		T.ok(cobbles.get_shader_parameter("strength") > 1.0, "rain strengthens reflections")
		w.set_rain(false)
		T.eq(cobbles.get_shader_parameter("roughness"), dry)
		T.eq(path.roughness, path_dry)
		T.eq(cobbles.get_shader_parameter("strength"), 1.0)
	h.free()


func test_dev_weather_flag_starts_rain():
	var h: Node3D = load("res://maps/harbour.tscn").instantiate()
	h.run_dialogue = false
	h.dev_args = PackedStringArray(["--dev-weather=rain"])
	_tree().root.add_child(h)
	T.ok(h.get_node("CameraRig/Weather").raining, "raining")
	h.get_node("CameraRig/Weather").set_rain(false)
	h.free()


func test_pier_repairs_mark_the_examine_spot():
	var h := _scene()
	var deck := h.get_node("World/OldDeck") as MeshInstance3D
	var patch := h.get_node("World/Repairs") as MeshInstance3D
	var size := (patch.mesh as QuadMesh).size
	var mat := patch.material_override as StandardMaterial3D
	T.eq(size, WorldScale.facade_size(mat.albedo_texture))
	T.eq(patch.position.z + size.y / 2.0, HarbourLayout.PIER_END_Z)
	T.ok(is_equal_approx(deck.position.z + (deck.mesh as QuadMesh).size.y / 2.0, patch.position.z - size.y / 2.0))
	var clue: Vector3 = h.get_node("Triggers/PierEnd").position
	T.ok(absf(clue.z - patch.position.z) < size.y / 2.0 and absf(clue.x - patch.position.x) < size.x / 2.0)
	h.free()


func test_waterfront_art_has_no_collision():
	var h := _scene()
	for part in ["InnFrontTrim", "CottageFrontTrim", "InnRoofTrim", "CottageRoofTrim", "Moorings", "OldDeck", "Repairs"]:
		var n := h.get_node("World/" + part)
		T.ok(n.find_children("*", "CollisionObject3D", true, false).is_empty(), part)
	var wall := h.get_node("World/Moorings") as MeshInstance3D
	var m := wall.material_override as StandardMaterial3D
	T.eq((wall.mesh as QuadMesh).size.x, WorldScale.px(m.albedo_texture.get_width()) * m.uv1_scale.x)
	T.ok(wall.position.y - (wall.mesh as QuadMesh).size.y / 2.0 <= HarbourLayout.WATER_Y)
	h.free()


func test_actor_lighting_tracks_each_frame():
	var h := _scene()
	for who in ["Rook", "Wick", "Npcs/Tobias"]:
		var actor := h.get_node(who) as Walker
		var sprite := actor.get_node("Sprite") as Sprite3D
		var mat := sprite.material_override as ShaderMaterial
		T.eq(mat.get_shader_parameter("actor"), true)
		T.eq(mat.get_shader_parameter("candle"), who == "Wick")
		T.eq(mat.get_shader_parameter("amp_px"), 0.0)
		for dir in ["left", "up", "right", "down"]:
			actor.facing = dir
			actor._animate(0.1, actor.walk_speed)
			T.eq(mat.get_shader_parameter("tex"), sprite.texture)
			if who == "Wick":
				# The warm glow round her flame follows it from frame to frame.
				var at = mat.get_shader_parameter("flame_texel")
				T.ok(at is Vector2 and Rect2(Vector2.ZERO, sprite.texture.get_size()).has_point(at), "flame glow on the sprite: %s" % [at])
			T.eq(sprite.flip_h, dir == "left")
	h.free()


# The terraces read as the back gardens of the houses above, not bare lawn.
# Anything hard you could bump into has a wall round it.
const HARD := ["bench", "shed", "veg_patch", "crates", "barrels", "barrel", "rock_small", "fence", "lobster_pots", "wicker_basket"]


func test_terraces_are_dressed():
	for y in [2.0, 4.0]:
		var count := 0
		for d in HarbourLayout.DRESSING + HarbourLayout.PROPS:
			if is_equal_approx(d.pos.y, y):
				count += 1
		T.ok(count >= 12, "terrace at %.0f m has %d dressed spots" % [y, count])
	for d in HarbourLayout.DRESSING + HarbourLayout.PROPS:
		if d.pos.y < 1.5 or d.pos.y > 4.5 or not d.tex in HARD:
			continue
		var held: bool = d.has("solid")
		for w in HarbourLayout.WALLS:
			var box := AABB(w.min, w.max - w.min).grow(0.6)
			held = held or box.has_point(d.pos + Vector3(0, 0.1, 0))
		T.ok(held, "%s on the terrace has a collider" % d.name)
	var h := _scene()
	var rock := h.get_node_or_null("Props/RockHill/Body") as StaticBody3D
	T.ok(rock != null, "a solid prop gets a body in the scene")
	h.free()


func test_quay_animals_move_without_blocking_the_player():
	var h := _scene()
	var animals := h.get_node("QuayAnimals")
	T.ok(animals.find_children("*", "CollisionObject3D", true, false).is_empty())
	var cat := animals.get_node("Tabby") as Sprite3D
	var bird := animals.get_node("Seagull0") as Sprite3D
	var other := animals.get_node("Seagull1") as Sprite3D
	var poses := {}
	var closest := INF
	for i in 420:
		animals._process(0.05)
		closest = minf(closest, bird.position.distance_to(other.position))
		poses[cat.texture.resource_path.get_file()] = true
		poses[bird.texture.resource_path.get_file()] = true
	for frame in ["walk_right_0.png", "pose_sleep.png", "peck_1.png", "fly_2.png"]:
		T.ok(poses.has(frame), frame)
	T.ok(closest > 0.5, "the gulls land apart")
	h.free()
