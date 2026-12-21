extends SceneTree
## Builds res://maps/harbour.tscn from HarbourLayout.
## godot --headless --path game --import && godot --headless --path game --script res://tools/build_harbour.gd

const OUT := "res://maps/harbour.tscn"
const ART := "res://art/world/"

var _root: Node3D
var _materials := {}
var _stand_ins := {}


func _init() -> void:
	_root = Node3D.new()
	_root.name = "Harbour"
	var world := _add(_root, Node3D.new(), "World")
	_build_blocks(world)
	_build_terraces(world)
	_build_steps(world)
	_build_posts(world)
	_build_roofs(world)
	_build_facades(world)
	preload("res://tools/harbour_architecture.gd").build(self, world)
	_build_waterfront(world)
	_build_landing(world)
	preload("res://tools/build_marsh.gd").new().approach(self, world)
	_build_water(world)
	_build_walls(world)
	var props := _add(_root, Node3D.new(), "Props")
	_build_props(props)
	_build_ground(_add(props, Node3D.new(), "Ground"))
	_build_fringe(_add(props, Node3D.new(), "Fringe"))
	_build_dressing(_add(props, Node3D.new(), "Dressing"))
	_build_puddles(_add(props, Node3D.new(), "Puddles"))
	_build_fx(_add(_root, Node3D.new(), "Fx"))
	var lights := _add(_root, Node3D.new(), "Lights")
	_build_lights(lights)
	_build_moon(lights)
	_build_environment()
	_build_fog(_add(_root, Node3D.new(), "Fog"))
	_night_pools(lights, "harbour")
	var spawn := _add(_root, Marker3D.new(), "Spawn")
	spawn.position = HarbourLayout.SPAWN
	_extend(_root)
	var ok := _save_map(OUT)
	_root = Node3D.new()
	_root.name = "Marsh"
	_root.set_meta("map_id", "marsh")
	_extend(_root, true)
	_build_environment()
	_add_stage(_root)
	_build_sky(_add(_root.get_node("CameraRig/Camera"), Node3D.new(), "Sky"))
	preload("res://tools/build_marsh.gd").new().build(self, _root)
	_night_pools(_root.get_node("Lights"), "marsh")
	ok = _save_map("res://maps/marsh.tscn") and ok
	var interiors := {
		"cannery": preload("res://tools/build_cannery.gd"),
		"office": preload("res://tools/build_cannery.gd"),
		"cottage": preload("res://tools/build_cottage.gd"),
		"bedroom": preload("res://tools/build_cottage.gd"),
		"churchyard": preload("res://tools/build_chapel.gd"),
		"chapel": preload("res://tools/build_chapel.gd"),
		"inn": preload("res://tools/build_inn.gd"),
		"inn_room": preload("res://tools/build_inn.gd"),
	}
	# Chapter 2's walkable maps: collision, camera and cast only.
	for id in preload("res://tools/build_paper.gd").MAPS:
		interiors[id] = preload("res://tools/build_paper.gd")
	for id in interiors:
		_root = Node3D.new()
		_root.name = id.to_pascal_case()
		_root.set_meta("map_id", id)
		_extend(_root, true)
		_build_environment()
		interiors[id].new().build(self, _root, id in ["bedroom", "chapel", "inn_room", "office"])
		if id in ["cannery", "churchyard"]:
			_night_pools(_root.get_node("Lights"), id)
		ok = _save_map("res://maps/" + id + ".tscn") and ok
	# The return uses the same sets, with its own Place and save identity.
	for base in ["city", "flat"]:
		var id: String = "fire_" + base
		var wrapper := FileAccess.open("res://maps/" + id + ".tscn", FileAccess.WRITE)
		if not wrapper:
			ok = false
			continue
		wrapper.store_line("[gd_scene load_steps=2 format=3]\n")
		wrapper.store_line('[ext_resource type="PackedScene" path="res://prologue/%s.tscn" id="1"]\n' % base)
		wrapper.store_line('[node name="%s" instance=ExtResource("1")]' % id.to_pascal_case())
		wrapper.store_line('metadata/map_id = "%s"' % id)
		wrapper.close()
	quit(0 if ok else 1)


func _save_map(path: String) -> bool:
	_attach_story_script(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute("res://maps")
		err = ResourceSaver.save(packed, path)
	print(path, ": ", "OK" if err == OK else error_string(err))
	_root.free()
	return err == OK


## These run in the game and use its autoloads, which this builder (a --script
## run) can't compile. Naming their classes here, even just to make a node,
## prints script errors and dev.sh stops. Each node gets a stand-in script that
## claims the real path instead, so the saved scene refers to the real file.
const STORY_SCRIPT := "res://world/harbour.gd"
const STAGE_SCRIPT := "res://battle/battle_stage.gd"


func _stand_in(path: String) -> GDScript:
	if not _stand_ins.has(path):
		var script := GDScript.new()
		script.source_code = "extends Node3D\n"
		script.reload()
		script.resource_path = path
		_stand_ins[path] = script
	return _stand_ins[path]


func _attach_story_script(r: Node3D) -> void:
	r.set_script(_stand_in(STORY_SCRIPT))


func _add_stage(r: Node3D) -> void:
	_add(r, Node3D.new(), "BattleStage").set_script(_stand_in(STAGE_SCRIPT))


## The cast and the camera.
func _extend(r: Node3D, indoors := false) -> void:
	var rook := Walker.new()
	rook.frames_dir = "res://art/world/chars/rook"
	rook.foot_inset_px = 8
	rook.position = HarbourLayout.SPAWN
	_add(r, rook, "Rook")
	_capsule(rook, 0.3, 1.6)
	var wick := Follower.new()
	wick.frames_dir = "res://art/world/chars/wick"
	wick.foot_inset_px = 8
	wick.candle_flame = true
	wick.position = HarbourLayout.SPAWN + Vector3(-1, 0, 0)
	_add(r, wick, "Wick")
	wick.target_path = wick.get_path_to(rook)
	_capsule(wick, 0.25, 0.8)
	_shadow(rook, "person")
	_shadow(wick, "creature")
	var embers := _particles(HarbourLayout.EMBERS)
	embers.local_coords = true
	_add(wick, embers, "Embers")
	# Characters sit on layer 2 and only collide with the world (layer 1),
	# so Wick never shoves Rook.
	for c in [rook, wick]:
		c.collision_layer = 2
		c.collision_mask = 1
	var flame := FlickerLight.new()
	flame.light_color = Color("#EEA964")
	flame.base_energy = 1.0
	flame.light_energy = 1.0
	flame.omni_range = 2.5
	flame.flicker = 0.09
	flame.light_specular = 0.0
	flame.light_volumetric_fog_energy = 0.0
	flame.shadow_enabled = false
	flame.position = Vector3(0, 0.6, 0)
	_add(wick, flame, "Flame")
	# Fill: a flat sprite goes near black when the only light hits it from the
	# side or behind. A soft cool light between Rook and the camera, culled to
	# the character layer, keeps faces readable without a pool on the ground.
	var fill := OmniLight3D.new()
	fill.light_color = HarbourLayout.MOON.color.lerp(Color("#EEA964"), 0.35)
	fill.light_energy = 2.25
	fill.omni_range = 4.0
	fill.omni_attenuation = 0.6
	fill.shadow_enabled = false
	fill.light_cull_mask = Walker.CHAR_LAYER
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.position = Vector3(0, 1.6, 2.4)
	_add(rook, fill, "Fill")
	var people := _add(r, Node3D.new(), "Npcs")
	var spots := _add(r, Node3D.new(), "Triggers")
	if not indoors:
		_build_npcs(people)
		_build_triggers(spots, HarbourLayout.TRIGGERS)
	var rig := CameraRig.new()
	_add(r, rig, "CameraRig")
	rig.target_path = rig.get_path_to(rook)
	var cam := Camera3D.new()
	_add(rig, cam, "Camera")
	if indoors:
		return
	_add_stage(r)
	_build_sky(_add(cam, Node3D.new(), "Sky"))
	var weather := Weather.new()
	_add(rig, weather, "Weather")
	for d in HarbourLayout.RAIN:
		var p := _particles(d)
		p.emitting = false
		p.visible = false
		_add(weather, p, d.name)
	_build_skyline(_add(r, Node3D.new(), "Skyline"))


## Sky flat, moon and drifting clouds on cards facing the camera.
func _build_sky(sky: Node3D) -> void:
	var k: Dictionary = HarbourLayout.SKY
	var flat := _tex("backdrops/" + k.tex)
	var width: float = flat.get_width() * k.texel_m
	var bottom: float = k.bottom_y
	var add_card := func(name: String, tex: Texture2D, size: Vector2, centre: Vector2, dist: float) -> ShaderMaterial:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = size
		mi.mesh = q
		mi.position = Vector3(centre.x, centre.y, -dist)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/backdrop.gdshader")
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("texel_m", k.texel_m)
		m.set_shader_parameter("parallax", k.parallax)
		mi.material_override = m
		_add(sky, mi, name)
		return m
	var h: float = flat.get_height() * k.texel_m
	add_card.call("Flat", flat, Vector2(width, h), Vector2(0, bottom + h / 2.0), k.distance)
	var moon := _tex("backdrops/moon")
	var ms: float = moon.get_width() * k.texel_m
	var m: ShaderMaterial = add_card.call("Moon", moon, Vector2(ms, ms), k.moon, k.distance - 0.5)
	m.set_shader_parameter("energy", k.moon_energy)
	var lh: Dictionary = k.lighthouse
	var lt := _tex("backdrops/lighthouse")
	var ls: Vector2 = Vector2(lt.get_width(), lt.get_height()) * k.texel_m
	m = add_card.call("Lighthouse", lt, ls, Vector2(lh.x, lh.top_y - ls.y / 2.0), k.distance - 1.5)
	m.set_shader_parameter("glow", _tex("backdrops/lighthouse_glow"))
	m.set_shader_parameter("glow_energy", lh.glow)
	m.set_shader_parameter("pulse_speed", lh.pulse)
	var clouds := _tex("backdrops/clouds")
	var ch: float = clouds.get_height() * k.texel_m
	m = add_card.call("Clouds", clouds, Vector2(width, ch), Vector2(0, k.clouds_y), k.distance - 1.0)
	m.set_shader_parameter("repeat_x", width / (clouds.get_width() * k.texel_m))
	m.set_shader_parameter("scroll_speed", k.clouds_speed)


## Chapel, roofs and trees on the crest, against the sky.
func _build_skyline(line: Node3D) -> void:
	for d in HarbourLayout.SKYLINE:
		var s := WorldScale.sprite(_tex("backdrops/" + d.tex))
		s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		s.position = d.pos
		var m := _sway_mat(s.texture, false, d.get("sway", 0.0))
		if d.has("glow"):
			m = m.duplicate()
			m.set_shader_parameter("glow", _tex("backdrops/" + d.tex + "_glow"))
			m.set_shader_parameter("glow_energy", d.glow)
			m.set_shader_parameter("pulse_speed", d.get("pulse", 0.0))
		s.material_override = m
		_add(line, s, d.name)


func _build_npcs(parent: Node, people: Array = HarbourLayout.NPCS) -> void:
	for d in people:
		var n := Npc.new()
		n.frames_dir = "res://art/world/chars/" + d.frames
		n.dlg_label = d.label
		n.hidden_if_flag = d.get("hidden_if", "")
		n.start_facing = d.get("facing", "down")
		n.placeholder_scale = d.get("scale", 1.0)
		# Sol's frames keep 8 empty rows under the feet, like Rook's.
		n.foot_inset_px = d.get("inset", 8)
		n.position = d.pos
		_add(parent, n, d.name)
		_capsule(n, 0.3, 1.6)
		_shadow(n, d.get("shadow", "person"))
		# NPCs are solid to Rook and Wick (who collide with layer 1).
		n.collision_layer = 1
		n.collision_mask = 1
		var bs: Vector3 = d.get("block_size", Vector3.ZERO)
		n.block_size = bs
		if bs != Vector3.ZERO:
			var gate := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = bs
			gate.shape = box
			gate.position.y = bs.y / 2.0
			_add(n, gate, "Gate")
		if d.has("lantern"):
			var l: Dictionary = d.lantern
			var fl := FlickerLight.new()
			fl.position = Npc.lantern_position(n.start_facing, "")
			fl.light_color = l.color
			fl.base_energy = l.energy
			fl.light_energy = l.energy
			fl.omni_range = l.radius
			fl.shadow_enabled = false
			fl.flicker = 0.08
			fl.light_volumetric_fog_energy = 1.5
			_add(n, fl, "Lantern")


func _build_triggers(parent: Node, spots: Array) -> void:
	for d in spots:
		var t := Trigger.new()
		t.trigger_id = d.id
		t.dlg_label = d.label
		t.kind = d.kind
		t.requires_flag = d.get("requires", "")
		t.hidden_if_flag = d.get("hidden_if", "")
		t.required_for_slice = d.get("required", false)
		t.size = d.size
		t.position = d.pos + Vector3(0, d.size.y / 2.0, 0)
		# Watches the character layer (Rook and Wick); Harbour checks it's Rook.
		t.collision_layer = 0
		t.collision_mask = 2
		_add(parent, t, d.name)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = d.size
		shape.shape = box
		_add(t, shape, "Shape")


func _capsule(body: Node3D, radius: float, height: float) -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	shape.shape = cap
	shape.position.y = height / 2.0
	_add(body, shape, "Shape")


func _add(parent: Node, child: Node, name: String) -> Node:
	child.name = name
	parent.add_child(child)
	child.owner = _root
	return child


func _tex(rel: String) -> Texture2D:
	var p := ART + rel + ".png"
	if not ResourceLoader.exists(p):
		push_error("missing world art: " + p)
		return null
	return load(p)


## Shared wind-sway material per texture (see shaders/sway.gdshader).
func _sway_mat(tex: Texture2D, billboard: bool, amp_px: float) -> ShaderMaterial:
	var key := "sway/%s/%s/%s" % [tex.resource_path, billboard, amp_px]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/sway.gdshader")
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("billboard_y", billboard)
		m.set_shader_parameter("amp_px", amp_px)
		_materials[key] = m
	return _materials[key]


func _block_mat(tex_name: String, rough: float, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [tex_name, rough, tint]
	if not _materials.has(key):
		var m := WorldScale.block_material(_tex("textures/" + tex_name), rough)
		m.albedo_color = tint
		# Sol's height maps, made into normals by tools/art/height_to_normal.py.
		var normals := ART + "normals/" + tex_name + ".png"
		if ResourceLoader.exists(normals):
			m.normal_enabled = true
			m.normal_texture = load(normals)
			m.normal_scale = HarbourLayout.NORMAL_SCALE
		_materials[key] = m
	return _materials[key]


func _box(parent: Node, name: String, lo: Vector3, hi: Vector3, mat: Material, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = hi - lo
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (lo + hi) / 2.0
	_add(parent, mi, name)
	if solid:
		_collider(mi, mesh.size)
	return mi


func _collider(parent: Node3D, size: Vector3) -> void:
	var body := _add(parent, StaticBody3D.new(), "Body")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	_add(body, shape, "Shape")


func _build_blocks(world: Node) -> void:
	for b in HarbourLayout.BLOCKS:
		_box(world, b.name, b.min, b.max, _block_mat(b.tex, b.get("rough", 0.85)))


const SLAB := 1.0
const TERRACE_LIP := 0.08


## A box tilted about x whose top face runs from (z_from, y_from) up to (z_to, y_to).
func _tilted(x: Vector2, z_from: float, z_to: float, y_from: float, y_to: float) -> Transform3D:
	var run := z_from - z_to
	var rise := y_to - y_from
	var angle := atan2(rise, run)
	var top_mid := Vector3((x.x + x.y) / 2.0, (y_from + y_to) / 2.0, (z_from + z_to) / 2.0)
	var down := Vector3(0, -cos(angle), -sin(angle)) * (SLAB / 2.0)
	return Transform3D(Basis.from_euler(Vector3(angle, 0, 0)), top_mid + down)


func _slab_size(x: Vector2, z_from: float, z_to: float, y_from: float, y_to: float) -> Vector3:
	return Vector3(x.y - x.x, SLAB, Vector2(z_from - z_to, y_to - y_from).length())


## Each terrace: a retaining wall block, topped by a thin cap that is grass
## either side of the path and cobbles on it. The cap lips 8 cm over the
## wall face so the top edge reads as a line.
func _build_terraces(world: Node) -> void:
	var wall_tex := "terrace_wall" if ResourceLoader.exists(ART + "textures/terrace_wall.png") else "stone_wall"
	var grass_tex := "grass_v2" if ResourceLoader.exists(ART + "textures/grass_v2.png") else "grass"
	var x: Vector2 = HarbourLayout.TERRACE_X
	var px: Vector2 = HarbourLayout.PATH_X
	for t in HarbourLayout.TERRACES:
		var top: float = t.y_to
		_box(world, "TerraceWall" + t.name, Vector3(x.x, -0.2, t.z_back), Vector3(x.y, top - 0.1, t.z_front), _block_mat(wall_tex, 0.9))
		var lip: float = t.z_front + TERRACE_LIP
		if not t.get("path", true):
			_box(world, "TerraceGrass" + t.name, Vector3(x.x, top - 0.1, t.z_back), Vector3(x.y, top, lip), _block_mat(grass_tex, 0.9))
			continue
		_box(world, "TerraceGrassWest" + t.name, Vector3(x.x, top - 0.1, t.z_back), Vector3(px.x, top, lip), _block_mat(grass_tex, 0.9))
		_box(world, "TerraceGrassEast" + t.name, Vector3(px.y, top - 0.1, t.z_back), Vector3(x.y, top, lip), _block_mat(grass_tex, 0.9))
		_box(world, "TerracePath" + t.name, Vector3(px.x, top - 0.1, t.z_back), Vector3(px.y, top, lip), _block_mat("cobbles", 0.85))


## Invisible walkable ramp under a stair flight.
func _ramp(world: Node, name: String, x: Vector2, z_from: float, z_to: float, y_from: float, y_to: float) -> void:
	var body := StaticBody3D.new()
	body.transform = _tilted(x, z_from, z_to, y_from, y_to)
	_add(world, body, name)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = _slab_size(x, z_from, z_to, y_from, y_to)
	shape.shape = box
	_add(body, shape, "Shape")


## Each step is a darker riser block plus a light tread slab that noses
## 5 cm forward, so every step edge catches light as a line.
func _build_steps(world: Node) -> void:
	var tread_tex := "step_tread" if ResourceLoader.exists(ART + "textures/step_tread.png") else "steps"
	var riser_tex := "step_riser" if ResourceLoader.exists(ART + "textures/step_riser.png") else "steps"
	var riser := _block_mat(riser_tex, 0.9, Color(0.62, 0.62, 0.68))
	var tread := _block_mat(tread_tex, 0.85)
	var i := 0
	for f in HarbourLayout.STEPS:
		var n: int = f.count
		for k in n:
			var z0: float = lerpf(f.z_from, f.z_to, float(k) / n)
			var z1: float = lerpf(f.z_from, f.z_to, float(k + 1) / n)
			var top: float = lerpf(f.y_from, f.y_to, float(k + 1) / n)
			_box(world, "Steps%d" % i, Vector3(f.x.x, f.y_from - 0.2, z1), Vector3(f.x.y, top - 0.06, z0), riser, false)
			# The last tread meets the cap at the same height. Avoid z-fighting.
			if k == n - 1:
				z1 += TERRACE_LIP
			_box(world, "Tread%d" % i, Vector3(f.x.x, top - 0.06, z1), Vector3(f.x.y, top, z0 + 0.05), tread, false)
			i += 1
		# Characters have no step-up, so each flight walks as one smooth ramp.
		# It tops out 0.4 m early so it meets the terrace cap flush instead of
		# leaving the cap's lip as a 5 cm ledge to snag on.
		_ramp(world, "StepsRamp%d" % i, f.x, f.z_from, f.z_to + 0.4, f.y_from, f.y_to)


func _build_posts(world: Node) -> void:
	var y: Vector2 = HarbourLayout.POST_Y
	var i := 0
	for x in HarbourLayout.POST_XS:
		for z in HarbourLayout.POST_ZS:
			_box(world, "Post%d" % i, Vector3(x - 0.125, y.x, z - 0.125), Vector3(x + 0.125, y.y, z + 0.125), _block_mat("planks", 0.85), false)
			i += 1


func _build_roofs(world: Node) -> void:
	for r in HarbourLayout.ROOFS:
		var size: Vector3 = r.max - r.min
		var mi := MeshInstance3D.new()
		var prism := PrismMesh.new()
		# The prism's triangle spans its local x; turned 90 degrees so the
		# ridge runs along world x.
		prism.size = Vector3(size.z, size.y, size.x)
		mi.mesh = prism
		mi.material_override = _block_mat("slate_roof_v2", 0.7)
		mi.position = (r.min + r.max) / 2.0
		mi.rotation_degrees = Vector3(0, 90, 0)
		_add(world, mi, r.name)


func _build_facades(world: Node) -> void:
	for f in HarbourLayout.FACADES:
		var tex := _tex("facades/" + f.tex)
		var glow: Texture2D = null
		if f.glow != "" and ResourceLoader.exists(ART + "facades/" + f.glow + ".png"):
			glow = load(ART + "facades/" + f.glow + ".png")
		var size := Vector2(WorldScale.px(f.size_px.x), WorldScale.px(f.size_px.y))
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = size
		mi.mesh = quad
		var mat := WorldScale.facade_material(tex, glow)
		if f.tex.begins_with("inn"):
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission = Color("#FFA352")
			mat.emission_energy_multiplier = 2.55
		mi.material_override = mat
		mi.position = Vector3(f.centre.x, f.get("base_y", 0.0) + size.y / 2.0, f.centre.y)
		mi.rotation = Vector3(0, Vector3.BACK.signed_angle_to(f.facing, Vector3.UP), 0)
		_add(world, mi, f.name)


## Dress the existing solids. The physics floor, wall and pier remain intact.
func _build_waterfront(world: Node3D) -> void:
	var wall := _tex("facades/moorings")
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	var size := WorldScale.facade_size(wall)
	quad.size = Vector2(80, size.y)
	face.mesh = quad
	var stone := WorldScale.facade_material(wall)
	stone.uv1_scale.x = quad.size.x / size.x
	stone.uv1_offset.x = 0.5 - (HarbourLayout.PIER_X.x + HarbourLayout.PIER_X.y) * 0.5 / size.x
	face.material_override = stone
	face.position = Vector3(0, -size.y / 2.0, HarbourLayout.QUAY_EDGE_Z + 0.015)
	_add(world, face, "Moorings")

	# The final metre of fresh boards is visible before the player examines it.
	var repairs := _tex("textures/repairs")
	var start := HarbourLayout.PIER_END_Z - WorldScale.px(repairs.get_height())
	var centre := (HarbourLayout.PIER_X.x + HarbourLayout.PIER_X.y) * 0.5
	for fresh in [false, true]:
		var tex := repairs if fresh else _tex("textures/decking")
		var deck := _flat_quad(tex)
		var span := Vector2(start, HarbourLayout.PIER_END_Z) if fresh else Vector2(HarbourLayout.QUAY_EDGE_Z, start)
		var length := span.y - span.x
		(deck.mesh as QuadMesh).size.y = length
		var mat := WorldScale.facade_material(tex)
		mat.uv1_scale.y = length / WorldScale.px(tex.get_height())
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.albedo_color = Color("#DBD4D0") if fresh else Color("#B9C0CB")
		deck.material_override = mat
		deck.position = Vector3(centre, -0.042, (span.x + span.y) * 0.5)
		_add(world, deck, "Repairs" if fresh else "OldDeck")

	var sources := PackedVector4Array()
	for light in HarbourLayout.LIGHTS:
		if light.source == "InnFront" or light.get("reflect", false):
			sources.append(Vector4(light.pos.x, light.pos.z, light.energy, 1.6 if light.source == "InnFront" else 1.25))
	for part in ["QuaySlab", "QuayWet"]:
		_wet_stone(world.get_node(part), sources.duplicate())


func _wet_stone(block: MeshInstance3D, sources: PackedVector4Array) -> void:
	var count := mini(8, sources.size())
	sources.resize(8)
	var base := block.material_override as StandardMaterial3D
	var sheen := ShaderMaterial.new()
	sheen.shader = load("res://world/shaders/wet_stone.gdshader")
	sheen.set_shader_parameter("stone", base.albedo_texture)
	sheen.set_shader_parameter("normals", base.normal_texture)
	sheen.set_shader_parameter("normal_depth", base.normal_scale)
	sheen.set_shader_parameter("roughness", base.roughness)
	sheen.set_shader_parameter("relief", _tex("heights/" + base.albedo_texture.resource_path.get_file().get_basename()))
	sheen.set_shader_parameter("variation", _tex("heights/stone_wall"))
	sheen.set_shader_parameter("density", WorldScale.TEXELS_PER_METRE)
	sheen.set_shader_parameter("source_count", count)
	sheen.set_shader_parameter("sources", sources)
	block.material_override = sheen
## A flight into the tide beyond the walkable edge. Only Gull goes down.
func _build_landing(world: Node) -> void:
	var landing := _add(world, Node3D.new(), "Landing") as Node3D
	landing.position = HarbourLayout.LANDING
	var tread := _block_mat("step_tread", 0.85)
	var stone := _block_mat("step_riser", 0.9, Color("#A8A4AE"))
	for i in 8:
		var z := HarbourLayout.QUAY_EDGE_Z - landing.position.z + i * 0.33
		var top := -0.07 - i * 0.21
		_box(landing, "Riser%d" % i, Vector3(-1, -2.1, z), Vector3(1, top - 0.08, z + 0.33), stone, false)
		_box(landing, "Tread%d" % i, Vector3(-1.04, top - 0.08, z), Vector3(1.04, top, z + 0.37), tread, false)
	for i in 2:
		var x := -1.12 if i == 0 else 1.12
		_box(landing, "Post%d" % i, Vector3(x - 0.1, -2.1, 1.14), Vector3(x + 0.1, 0.32, 1.34), _block_mat("planks", 0.86), false)
		_box(landing, "Cap%d" % i, Vector3(x - 0.12, 0.32, 1.12), Vector3(x + 0.12, 0.4, 1.36), stone, false)

	# The clue has a physical location even after the conversation ends.
	var ends := _add(landing, Node3D.new(), "PlankEnds") as Node3D
	ends.visible = false
	var wood := _block_mat("planks", 0.82, Color("#AC9090"))
	var cut := _block_mat("repairs", 0.9)
	for i in 2:
		var plank := _add(ends, Node3D.new(), "Plank%d" % i) as Node3D
		plank.position = Vector3(0.22 * i, 0.009, -0.29 + 0.35 * i)
		plank.rotation.y = 0.16 if i == 0 else -0.12
		_box(plank, "Wood", Vector3(-0.54, 0, -0.135), Vector3(0.47, 0.115, 0.135), wood, false)
		_box(plank, "Cut", Vector3(0.47, 0, -0.135), Vector3(0.51, 0.115, 0.135), cut, false)
		_box(plank, "Splinter", Vector3(0.51, 0, -0.135), Vector3(0.62, 0.09, -0.055), wood, false)


func _build_water(world: Node) -> void:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 27.4)
	mi.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/water.gdshader")
	m.set_shader_parameter("texel_density", WorldScale.TEXELS_PER_METRE)
	m.set_shader_parameter("normal_a", _wave_normals(11, 0.9))
	m.set_shader_parameter("normal_b", _wave_normals(29, 1.6))
	mi.position = Vector3(0, HarbourLayout.WATER_Y, 16.3)
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for l in HarbourLayout.LIGHTS:
		if l.get("reflect", false):
			pos.append(Vector4(l.pos.x, l.pos.y, l.pos.z, l.energy))
			var lamp: Color = l.color.srgb_to_linear()
			col.append(Vector4(lamp.r, lamp.g, lamp.b, 1.0))
	m.set_shader_parameter("reflect_count", pos.size())
	pos.resize(8)
	col.resize(8)
	m.set_shader_parameter("reflect_pos", pos)
	m.set_shader_parameter("reflect_color", col)
	m.set_shader_parameter("water_y", mi.position.y)
	m.set_shader_parameter("edge_z", HarbourLayout.QUAY_EDGE_Z)
	var moon: Dictionary = HarbourLayout.MOON
	m.set_shader_parameter("moon_offset_x", moon.sky_offset_x)
	m.set_shader_parameter("moon_color", moon.glade_color)
	m.set_shader_parameter("moon_strength", moon.glade_strength)
	m.set_shader_parameter("moon_sheen", moon.sheen)
	m.set_shader_parameter("moon_glade_width", moon.glade_width)
	var rig := CameraRig.new()
	m.set_shader_parameter("view_pitch_deg", rig.pitch_deg)
	rig.free()
	mi.material_override = m
	_add(world, mi, "Water")


func _wave_normals(seed: int, freq: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = freq * 0.02
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 6.0
	t.noise = noise
	return t


func _build_walls(world: Node) -> void:
	for w in HarbourLayout.WALLS:
		var body := StaticBody3D.new()
		body.position = (w.min + w.max) / 2.0
		_add(world, body, w.name)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w.max - w.min
		shape.shape = box
		_add(body, shape, "Shape")


func _build_props(props: Node) -> void:
	for p in HarbourLayout.PROPS:
		var s := WorldScale.sprite(_tex("props/" + p.tex))
		s.position = p.pos
		s.flip_h = p.get("flip", false)
		_add(props, s, p.name)
		if p.has("solid"):
			_collider(s, Vector3(p.solid.x, 2.0, p.solid.y))
		if HarbourLayout.PROP_GLOWS.has(p.tex):
			# A lamp's own post would block its light, so lit props cast no shadow.
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add_glass(s, HarbourLayout.PROP_GLOWS[p.tex])


## Sol's set dressing (see HarbourLayout.DRESSING).
func _build_dressing(parent: Node) -> void:
	for d in HarbourLayout.DRESSING:
		var s := WorldScale.sprite(_tex(d.get("dir", "props") + "/" + d.tex))
		s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		s.position = d.pos
		s.flip_h = d.get("flip", false)
		var m := _sway_mat(s.texture, false, d.get("sway", 0.0)).duplicate() as ShaderMaterial
		m.set_shader_parameter("hang", d.get("hang", false))
		m.set_shader_parameter("bob_px", d.get("bob", 0.0))
		m.set_shader_parameter("self_glow", d.get("glow", 0.0))
		if d.has("glow"):
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.material_override = m
		_add(parent, s, d.name)


## Flat, glossy puddles that catch the lamps.
func _build_puddles(parent: Node) -> void:
	var i := 0
	for d in HarbourLayout.PUDDLES:
		var tex := _tex("props/" + d.tex)
		var mi := _flat_quad(tex)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = 0.16
		m.metallic_specular = 0.58
		mi.material_override = m
		mi.position = d.pos
		_add(parent, mi, "Puddle%d" % i)
		i += 1


## A quad lying on the ground at the texture's world size.
func _flat_quad(tex: Texture2D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = WorldScale.facade_size(tex)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Sol's contact shadow under a character's feet (fx/shadow_<kind>).
func _shadow(who: Node3D, kind: String) -> void:
	var tex := _tex("fx/shadow_" + kind)
	var mi := _flat_quad(tex)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = m
	mi.position = Vector3(0, 0.02, 0)
	_add(who, mi, "Shadow")


## Ambient particles: HarbourLayout.FX plus moths and dust at every lamp.
func _build_fx(fx: Node) -> void:
	# Only the occupied inn has a fire.
	var cap := _root.get_node("World/InnRoofTrim/Chimney/Cap") as MeshInstance3D
	var smoke := _particles(HarbourLayout.INN_SMOKE)
	# Nodes are packed before entering a SceneTree, so global_position is unavailable.
	var part: Node3D = cap
	while part != _root:
		smoke.position = part.transform * smoke.position
		part = part.get_parent() as Node3D
	smoke.position.y += 0.85
	_add(fx, smoke, "InnSmoke")
	for d in HarbourLayout.FX:
		_add(fx, _particles(d), d.name)
	for p in HarbourLayout.PROPS:
		if p.tex != "lamp_post":
			continue
		var head: Vector3 = p.pos + Vector3(0, HarbourLayout.LAMP_HEAD, 0.1)
		var moths: Dictionary = HarbourLayout.LAMP_FX.moths.duplicate()
		moths.pos = head
		_add(fx, _particles(moths), "Moths" + p.name)
		var dust: Dictionary = HarbourLayout.LAMP_FX.dust.duplicate()
		dust.pos = head + Vector3(0, -1.4, 0.3)
		_add(fx, _particles(dust), "Dust" + p.name)


## One pixel-particle emitter from a HarbourLayout FX entry.
func _particles(d: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var life: float = d.life
	p.amount = d.amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.position = d.get("pos", Vector3.ZERO)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = d.box
	pm.direction = d.get("dir", Vector3.UP)
	pm.spread = d.get("spread", 0.0)
	var speed: Vector2 = d.speed
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = d.get("gravity", Vector3.ZERO)
	if d.get("turb", 0.0) > 0.0:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = d.turb
		pm.turbulence_influence_min = 0.1
		pm.turbulence_influence_max = 0.3
	if d.get("fade", false):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.2, Color.WHITE)
		g.add_point(0.8, Color.WHITE)
		var gt := GradientTexture1D.new()
		gt.gradient = g
		pm.color_ramp = gt
	p.process_material = pm
	var reach: Vector3 = d.box + Vector3.ONE * (speed.y * life + 2.0)
	p.visibility_aabb = AABB(-reach, reach * 2.0)
	var frames: Array = d.frames
	var f0 := _tex("fx/" + frames[0]) if ResourceLoader.exists(ART + "fx/" + frames[0] + ".png") else _tex("props/" + frames[0])
	var q := QuadMesh.new()
	q.size = WorldScale.facade_size(f0)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/fx.gdshader")
	for i in frames.size():
		var dir := "fx/" if ResourceLoader.exists(ART + "fx/" + frames[i] + ".png") else "props/"
		m.set_shader_parameter("f%d" % i, _tex(dir + frames[i]))
	m.set_shader_parameter("frames", frames.size())
	m.set_shader_parameter("fps", d.get("fps", 1.0))
	m.set_shader_parameter("energy", d.get("energy", 1.0))
	m.set_shader_parameter("billboard", d.get("billboard", 1))
	m.set_shader_parameter("by_age", d.get("by_age", false))
	q.material = m
	p.draw_pass_1 = q
	return p


## Tufts, flowers and pebbles on the grass. Small and many, so they cast no
## shadow; the ground under them is already lit.
func _build_ground(ground: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = HarbourLayout.SCATTER_SEED
	var kinds: Array = HarbourLayout.SCATTER_KINDS
	var rows := {}
	var total := 0
	for k in kinds:
		total += k.weight
	var i := 0
	for a in HarbourLayout.SCATTER_AREAS:
		var area: float = (a.x.y - a.x.x) * (a.z.y - a.z.x)
		# Clumps average (1 + CLUMP_MAX) / 2 items.
		var clumps := int(area * HarbourLayout.SCATTER_DENSITY * 2.0 / (1 + HarbourLayout.CLUMP_MAX))
		for j in clumps:
			var c := Vector2(rng.randf_range(a.x.x, a.x.y), rng.randf_range(a.z.x, a.z.y))
			for m in rng.randi_range(1, HarbourLayout.CLUMP_MAX):
				var r := HarbourLayout.CLUMP_RADIUS
				var p := c + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r))
				var pick := rng.randi_range(1, total)
				var flip := rng.randf() < 0.5
				if _kept_out(p):
					continue
				var kind: Dictionary = kinds[0]
				for k in kinds:
					pick -= k.weight
					if pick <= 0:
						kind = k
						break
				# Two texels, so the scatter keeps its original rows and spacing.
				p = p.snapped(Vector2.ONE * WorldScale.px(2))
				var tex := _tex("props/" + kind.tex)
				var half_width := WorldScale.px(tex.get_width() * 0.5 + 2.0 * ceilf(kind.get("sway", 0.0) * 0.5))
				# Snapping a clump can put two overlapping cards in one plane.
				var row := Vector2(a.y, p.y)
				var spans: Array = rows.get_or_add(row, [])
				if spans.any(func(span: Vector2): return absf(span.x - p.x) < span.y + half_width):
					continue
				spans.append(Vector2(p.x, half_width))
				var s := WorldScale.sprite(tex)
				s.flip_h = flip
				if kind.has("sway"):
					s.material_override = _sway_mat(s.texture, true, kind.sway)
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				s.position = Vector3(p.x, a.y, p.y)
				_add(ground, s, "%s%d" % [kind.tex, i])
				i += 1


func _kept_out(p: Vector2) -> bool:
	for r in HarbourLayout.SCATTER_KEEP_OUT:
		if p.x > r.min.x and p.x < r.max.x and p.y > r.min.y and p.y < r.max.y:
			return true
	return false


## Ivy hanging over each terrace wall's lip: flat sprites on the wall face,
## top row level with the terrace top. The path gap stays clear.
func _build_fringe(fringe: Node) -> void:
	var tex := _tex("props/" + HarbourLayout.FRINGE_TEX)
	var w := WorldScale.px(tex.get_width())
	var i := 0
	for t in HarbourLayout.TERRACES:
		var x: float = HarbourLayout.FRINGE_X.x
		while x + w <= HarbourLayout.FRINGE_X.y:
			var cx := x + w / 2.0
			x += w
			var on_path: bool = cx + w / 2.0 > HarbourLayout.PATH_X.x and cx - w / 2.0 < HarbourLayout.PATH_X.y
			if on_path and t.get("path", true):
				continue
			var s := WorldScale.sprite(tex)
			s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.flip_h = i % 2 == 1
			s.material_override = _sway_mat(tex, false, HarbourLayout.FRINGE_SWAY)
			s.position = Vector3(cx, t.y_to - WorldScale.px(tex.get_height()), t.z_front + 0.1)
			_add(fringe, s, "Fringe%d" % i)
			i += 1


## Re-draws a prop's lamp glass unshaded and over-bright so it glows and blooms.
func _add_glass(prop: Sprite3D, region: Rect2) -> void:
	var g := Sprite3D.new()
	g.texture = prop.texture
	g.region_enabled = true
	g.region_rect = region
	g.pixel_size = prop.pixel_size
	g.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	g.shaded = false
	g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass := _sway_mat(prop.texture, true, 0.0).duplicate() as ShaderMaterial
	glass.set_shader_parameter("self_glow_min", 0.75)
	glass.set_shader_parameter("self_glow", 1.85)
	glass.set_shader_parameter("glass", true)
	g.material_override = glass
	var h: float = prop.texture.get_height()
	var w: float = prop.texture.get_width()
	var centre := region.get_center()
	g.position = Vector3(WorldScale.px(centre.x - w / 2.0), WorldScale.px(h - centre.y), 0.02)
	_add(prop, g, "Glass")


func _build_lights(lights: Node) -> void:
	for l in HarbourLayout.LIGHTS:
		var fl := FlickerLight.new()
		fl.position = l.pos
		fl.light_color = l.color
		fl.base_energy = l.energy
		fl.light_energy = l.energy
		fl.omni_range = l.radius
		fl.shadow_enabled = l.shadow
		if fl.shadow_enabled:
			fl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		fl.flicker = l.flicker * 0.55
		# Let the waterfront lanterns cut through the mist. Window light stays local.
		fl.light_volumetric_fog_energy = 2.2 if l.get("reflect", false) else 0.65
		_add(lights, fl, l.name)


func _build_moon(lights: Node) -> void:
	var m := HarbourLayout.MOON
	var d := DirectionalLight3D.new()
	d.rotation_degrees = m.rotation
	d.light_color = m.color
	d.light_energy = m.energy
	d.shadow_enabled = true
	d.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	d.directional_shadow_max_distance = 52.0
	d.directional_shadow_blend_splits = true
	d.light_volumetric_fog_energy = 0.4
	_add(lights, d, "Moon")


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#1B1E2F")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8298B4")
	e.ambient_light_energy = 0.87
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	# Octopath's glow: halos round every flame and window. No bloom: bloom
	# blurs the whole frame, not just the lights, and made it look soft.
	e.glow_enabled = true
	e.glow_intensity = 1.2
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 0.89
	var halos := [0.0, 1.0, 1.0, 0.8, 0.45, 0.0, 0.0]
	for lv in halos.size():
		e.set_glow_level(lv, halos[lv])
	e.volumetric_fog_enabled = true
	# Thin, so lamps still throw shafts without hazing the whole frame.
	e.volumetric_fog_density = 0.008
	e.volumetric_fog_albedo = Color("#5F7880")
	e.volumetric_fog_anisotropy = 0.3
	e.volumetric_fog_length = 48.0
	e.fog_enabled = true
	e.fog_light_color = Color("#262C3C")
	# The camera is always ~32 m out, so plain distance fog is a flat haze
	# over everything. Keep it faint; mist lies low over the water instead.
	e.fog_density = 0.003
	e.fog_height = -0.5
	e.fog_height_density = 0.25
	e.fog_sky_affect = 1.0
	# No SSR: it drops whatever is off-screen. The water shader draws lamp
	# reflections itself (see _build_water).
	e.ssr_enabled = false
	we.environment = e
	_add(_root, we, "Environment")
	_build_grade()


## Octopath's night streets: dark between the lamps, a warm pool on the
## stones under each one. Less fill, a pool of light under every street
## lamp, a little more contrast. Windows and the moon keep their light.
## The street lamps are the ones the air pass hangs shafts on (LightAir).
func _night_pools(lights: Node, map_id: String) -> void:
	var e: Environment = (_root.get_node("Environment") as WorldEnvironment).environment
	e.ambient_light_energy = 0.55
	# A bright moon lights the street as evenly as the fill did.
	var moon := lights.get_node_or_null("Moon") as DirectionalLight3D
	if moon:
		moon.light_energy = minf(moon.light_energy, HarbourLayout.MOON.energy)
	for l in lights.get_children():
		if l is FlickerLight and HarbourLayout.street_lamp(map_id, l.name):
			var lamp := l as FlickerLight
			# The lamp's own light stays as it was: brighter, it burns out a
			# window behind the post (the cannery). The pool is a cone
			# straight down from the same lamp head. It grows brighter with
			# distance (negative attenuation), so the ground gets the light and
			# a head standing under the lamp does not burn out white.
			var pool := SpotLight3D.new()
			pool.rotation_degrees = Vector3(-90, 0, 0)
			pool.light_color = lamp.light_color
			pool.light_energy = 1.8
			pool.spot_range = lamp.position.y + 1.5
			pool.spot_angle = 48.0
			pool.spot_angle_attenuation = 2.2
			pool.spot_attenuation = -1.5
			pool.light_specular = 0.0
			_add(lamp, pool, "Pool")
	var grade := _root.get_node("Grade/Rect").material as ShaderMaterial
	grade.set_shader_parameter("contrast", 1.08)
	grade.set_shader_parameter("vignette", 0.32)


## Warm-cool grade and vignette over the 3D, under the UI (layer 10 up).
func _build_grade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	_add(_root, layer, "Grade")
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/grade.gdshader")
	m.set_shader_parameter("split_tone", 0.22)
	m.set_shader_parameter("contrast", 1.035)
	m.set_shader_parameter("vignette", 0.24)
	m.set_shader_parameter("vignette_soft", 0.6)
	m.set_shader_parameter("shadow_tint", Color(0.23, 0.30, 0.45))
	m.set_shader_parameter("light_tint", Color(1.0, 0.80, 0.55))
	rect.material = m
	_add(layer, rect, "Rect")


func _build_fog(fog: Node) -> void:
	for f in HarbourLayout.FOG_BANKS:
		var fv := FogVolume.new()
		fv.size = f.size
		fv.position = f.pos
		var fm := FogMaterial.new()
		fm.density = f.density
		fm.albedo = Color("#9FB0C8")
		fm.edge_fade = 0.6
		fv.material = fm
		_add(fog, fv, f.name)
