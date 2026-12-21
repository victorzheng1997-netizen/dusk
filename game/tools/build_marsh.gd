extends RefCounted
## A footpath over the tide. The far reed beds stay low enough that the
## camera can see the old search station across the bends in the boardwalk.

const M := preload("res://world/marsh_layout.gd")
const WATER := -0.36
var b
var world: Node3D
var lights: Node3D
var air: Node3D
var plants: Node3D
var rng := RandomNumberGenerator.new()
var timber: Material
var tar: Material
var count := 0
var _grass_batches := {}
var _pad_positions: Array[Vector3] = []


func build(builder, root: Node3D) -> void:
	b = builder
	rng.seed = 902
	world = b._add(root, Node3D.new(), "World")
	plants = b._add(world, Node3D.new(), "Reeds")
	lights = b._add(root, Node3D.new(), "Lights")
	air = b._add(root, Node3D.new(), "Air")
	b._build_moon(lights)
	lights.get_node("Moon").light_energy = 0.76
	timber = b._block_mat("planks", 0.91, Color("#D8B192"))
	tar = b._block_mat("planks", 0.95, Color("#695558"))
	root.set_meta("walkable", AABB(Vector3(-18,-0.08,-7), Vector3(48,0.25,12)))
	root.get_node("Rook").position = M.SPAWN
	root.get_node("Wick").position = M.SPAWN + Vector3.LEFT
	b._add(root, Marker3D.new(), "Spawn").position = M.SPAWN
	var rig := root.get_node("CameraRig") as CameraRig
	rig.limits_x = Vector2(-14, 26)
	rig.limits_z = Vector2(-6.0, 1.85)
	rig.distance = 25.3
	rig.fov = 26.0
	rig.pitch_deg = 34.0
	rig.look_ahead_z = -1.4
	_surface()
	_water()
	_reed_beds()
	_details()
	_flush_grass()
	b._build_npcs(root.get_node("Npcs"), M.CAST)
	b._build_triggers(root.get_node("Triggers"), [
		_spot("works_path", 30, 2, 0.5, 2.0), _spot("marsh_out", -18, 2, 0.5, 2.7), _spot("old_skiff", -14.76, -0.6, 2.9),
		_spot("tide_staff", 26.3, 1, 0.75), _spot("night_bell", 13, -0.54, 1.3),
	])


func _spot(id: String, x: float, z: float, w: float, d := 0.6) -> Dictionary:
	return {"id": id, "label": id, "name": id.to_pascal_case(), "pos": Vector3(x, 0, z),
		"kind": "examine", "size": Vector3(w, 1.8, d)}


func _box(id: String, pos: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	b._box(world, id, pos-size*0.5, pos+size*0.5, mat, solid)


func approach(builder, quay: Node3D) -> void:
	b = builder
	world = quay
	plants = b._add(world, Node3D.new(), "MarshPath")
	rng.seed = 421
	_box("Gangway", Vector3(27.9,-0.09,-0.5), Vector3(8.2,0.21,2.1),
		b._block_mat("decking", 0.87, Color("#D1AE97")))
	_sprite("marsh_marker", 23.85, 0, -1.68)
	for i in 9:
		for side in [-1, 1]:
			_grass("marsh_reed_b" if i > 1 else "marsh_sedge", 24.1+i*0.7,
				0, -0.5 + side * rng.randf_range(1.22,1.66))
	_flush_grass()


func _bank(rect: Rect2i) -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/shaders/marsh_bank.gdshader")
	mat.set_shader_parameter("bank_side", b._tex("textures/marsh_bank_side"))
	mat.set_shader_parameter("bank_normal", b._tex("normals/marsh_bank_side"))
	mat.set_shader_parameter("turf", b._tex("textures/grass_v2"))
	mat.set_shader_parameter("soil", b._tex("textures/rock"))
	mat.set_shader_parameter("density", WorldScale.TEXELS_PER_METRE)
	var ends: Vector2 = M.TRAILS[rect.position.x]
	mat.set_shader_parameter("route", Vector4(rect.position.x, ends.x, rect.end.x, ends.y))
	return mat


func _surface() -> void:
	var boards: Material = b._block_mat("decking", 0.87, Color("#D1AE97"))
	var cells := {}
	for rect in M.BANKS + M.BOARDS:
		var bank: bool = rect in M.BANKS
		var half := Vector2(rect.size) / 2
		var middle := Vector2(rect.position) + half
		_box("Bank" if bank else "Deck", Vector3(middle.x, -0.105, middle.y),
			Vector3(rect.size.x, 0.21, rect.size.y), _bank(rect) if bank else boards, true)
		if bank:
			for x in [rect.position.x, rect.end.x]:
				var left: bool = x == rect.position.x
				var corner := Vector2(x + (0.24 if left else -0.24), rect.end.y + 0.08)
				_shore("bank_corner_a" if left else "bank_corner_b", corner, -0.35)
			_box("Peat", Vector3(middle.x,-0.46,middle.y), Vector3(rect.size.x,0.5,rect.size.y),
				b._block_mat("rock", 1.0, Color("#776065")))
		for x in range(rect.position.x, rect.end.x):
			for z in range(rect.position.y, rect.end.y):
				cells[Vector2i(x,z)] = bank
	# Merge consecutive boundary cells. The collision follows the edge,
	# never the decoration. There is no step between a bank and a deck.
	for normal in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var along := Vector2i(absi(normal.y), absi(normal.x))
		var edges := {}
		for cell in cells:
			if not cells.has(cell + normal):
				edges[cell] = cells[cell]
		for cell in edges:
			if edges.get(cell - along) == edges[cell]:
				continue
			var length := 1
			while edges.get(cell + along * length) == edges[cell]:
				length += 1
			var start := Vector2(cell) + Vector2(0.5,0.5) + Vector2(normal) * 0.5 - Vector2(along) * 0.5
			_edge(start, Vector2(along), Vector2(normal), length, edges[cell])


## Place the painted lips outside collision. Use the grid coordinates for
## variation so the existing reed beds and flower seeds stay unchanged.
const LIPS := ["bank_lip", "bank_roots", "bank_shelf", "bank_slump"]


func _shore(key: String, point: Vector2, y: float) -> void:
	var piece := _sprite(key, point.x, y, point.y)
	piece.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	piece.modulate = Color("#B5BEAC")


func _edge(from: Vector2, along: Vector2, normal: Vector2, length: int, bank: bool) -> void:
	var mid := from + along * length * 0.5 + normal * 0.065
	var size := along * length + normal.abs() * 0.13
	var stop := Node3D.new()
	stop.position = Vector3(mid.x, 0.75, mid.y)
	b._add(world, stop, "Edge")
	b._collider(stop, Vector3(size.x,2,size.y))
	if not bank:
		_box("Curb", Vector3(mid.x,-0.035,mid.y), Vector3(size.x,0.22,size.y), timber)
		for i in range(0, length, 2):
			var pos := from + along * (i+0.46) + normal * 0.08
			_box("Pile", Vector3(pos.x,-0.11,pos.y), Vector3(0.19,0.98,0.19), tar)
			_box("Collar", Vector3(pos.x,0.26,pos.y), Vector3(0.22,0.09,0.22), timber)
		return
	for i in length:
		# Leave a clean opening where the gangway continues off the map.
		if from.x == 30 and normal.x > 0 and from.y+i in [1.0,2.0]:
			continue
		var pt := from + along * (i + rng.randf_range(0.28,0.72))
		if normal.x != 0 or (i + int(from.x + from.y)) % 2 == 0:
			var choice := posmod(int(pt.x * 5 + pt.y * 7), LIPS.size())
			_shore(LIPS[choice], pt + normal * 0.19, -0.26)
		var outer := pt + normal * rng.randf_range(0.18,0.5)
		if rng.randf() < 0.92:
			var fringe := outer + normal * rng.randf_range(0.32,0.93) - along * 0.42
			_grass("marsh_reed_b" if normal.y < 0 or i % 4 == 1 else "marsh_sedge", fringe.x, WATER, fringe.y)
		if rng.randf() < 0.93:
			_grass("marsh_sedge", outer.x, WATER-0.03, outer.y)
		if rng.randf() < 0.62:
			var clump := pt - normal * rng.randf_range(0.32,0.93) + along * 0.26
			_grass(["tuft_c","flowers_a","tuft_a"][i%3], clump.x, 0, clump.y)
		if rng.randf() < 0.87:
			var lip := pt - normal * 0.12
			_grass(["tuft_a", "tuft_b", "flowers_b", "pebbles"][rng.randi_range(0,3)], lip.x, 0, lip.y)


func _water() -> void:
	b._build_water(world)
	var water := world.get_node("Water") as MeshInstance3D
	water.mesh.size = Vector2(100, 76)
	water.position = Vector3(6, WATER, -6)
	var mat := water.material_override as ShaderMaterial
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for p in M.LAMPS:
		var lamp := _sprite("lamp_post", p.x, 0, p.y)
		b._add_glass(lamp, HarbourLayout.PROP_GLOWS.lamp_post)
		var fl := FlickerLight.new()
		fl.position = Vector3(p.x, HarbourLayout.LAMP_HEAD, p.y + 0.13)
		fl.light_color = Color("#FFB568")
		fl.base_energy = 4.4
		fl.light_energy = fl.base_energy
		fl.light_specular = 0.12
		fl.omni_range = 7.4
		fl.light_volumetric_fog_energy = 2.1
		fl.flicker = 0.065
		fl.shadow_enabled = pos.size() in [1, 5]
		if fl.shadow_enabled:
			fl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		b._add(lights, fl, "Lantern")
		var moths: GPUParticles3D = b._particles(HarbourLayout.LAMP_FX.moths)
		moths.position = fl.position
		b._add(lights, moths, "Moths")
		pos.append(Vector4(p.x, fl.position.y, p.y, fl.base_energy))
		var c := fl.light_color.srgb_to_linear()
		col.append(Vector4(c.r,c.g,c.b,1))
	mat.set_shader_parameter("reflect_count", pos.size())
	pos.resize(8)
	col.resize(8)
	mat.set_shader_parameter("reflect_pos", pos)
	mat.set_shader_parameter("reflect_color", col)
	mat.set_shader_parameter("water_y", WATER)
	mat.set_shader_parameter("edge_z", -11.0)
	mat.set_shader_parameter("albedo", Color("#19303A"))
	mat.set_shader_parameter("wave_speed", 0.095)
	mat.set_shader_parameter("normal_strength", 0.39)
	mat.set_shader_parameter("moon_strength", 1.2)
	mat.set_shader_parameter("view_pitch_deg", 34.0)


func _sprite(key: String, x: float, y: float, z: float) -> Sprite3D:
	var prop := WorldScale.sprite(b._tex("props/" + key))
	prop.position = Vector3(x,y,z)
	prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	count += 1
	b._add(plants, prop, key.to_pascal_case() + str(count))
	return prop


func _grass(key: String, x: float, y: float, z: float) -> void:
	var flip := rng.randf() < 0.5
	var batch_id := "%s|%d" % [key, int(flip)]
	var list: Array = _grass_batches.get_or_add(batch_id, [])
	list.append(Vector3(x, y, z))


func _card_mesh(tex: Texture2D, flip_h: bool) -> ArrayMesh:
	var sz := WorldScale.facade_size(tex)
	var hw := sz.x * 0.5
	var h := sz.y
	var u0 := 1.0 if flip_h else 0.0
	var u1 := 0.0 if flip_h else 1.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-hw, h, 0.0), Vector3(hw, h, 0.0),
		Vector3(hw, 0.0, 0.0), Vector3(-hw, 0.0, 0.0),
	])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([
		Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK,
	])
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([
		Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE,
	])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(u0, 0.0), Vector2(u1, 0.0),
		Vector2(u1, 1.0), Vector2(u0, 1.0),
	])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _flush_grass() -> void:
	var keys := _grass_batches.keys()
	keys.sort()
	for batch_id: String in keys:
		var sep := batch_id.find("|")
		var key := batch_id.substr(0, sep)
		var flip := batch_id.substr(sep + 1) == "1"
		var positions: Array = _grass_batches[batch_id]
		var tex: Texture2D = b._tex("props/" + key)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _card_mesh(tex, flip)
		var mi := FoliageBatch.new()
		mi.multimesh = mm
		mi.positions = PackedVector3Array(positions)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = b._sway_mat(tex, true, 2.8 if key.begins_with("marsh_") else 1.0)
		b._add(plants, mi, "%sBatch%s" % [key.to_pascal_case(), "Flip" if flip else ""])
	_grass_batches.clear()
	if not _pad_positions.is_empty():
		var tex: Texture2D = b._tex("props/marsh_lilies")
		var q := QuadMesh.new()
		q.orientation = PlaneMesh.FACE_Y
		q.size = WorldScale.facade_size(tex)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		var mi := FoliageBatch.new()
		mi.multimesh = mm
		mi.positions = PackedVector3Array(_pad_positions)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = WorldScale.facade_material(tex)
		b._add(plants, mi, "Pads")
		_pad_positions.clear()


func _reed_beds() -> void:
	# Leave the inside of the bends open. Echo the path in the reed beds.
	for x in range(-31, 45):
		var z := -12.8 + sin(x * 0.29) * 1.25
		if x % 5 == 0:
			var tree := _sprite("marsh_willow", x, WATER, z-3.1)
			tree.flip_h = x % 3 == 0
			tree.modulate = Color("#748494")
		for i in 4:
			_grass("marsh_reed_a" if i % 2 == 0 else "marsh_reed_b", x+rng.randf_range(-0.44,0.44), WATER, z-i*1.18+rng.randf_range(-0.38,0.38))
	for bed in [Vector2(-21,1),Vector2(-13,-3.2),Vector2(-8,-6.6),Vector2(1,-9.2),
			Vector2(11,-6),Vector2(16,-3.9),Vector2(22,-2.3),Vector2(32,1),
			Vector2(-15,8.4),Vector2(-6,6.5),Vector2(1,4.0),Vector2(12,8.6),Vector2(22,7.5),Vector2(30,8.3)]:
		for i in 19:
			var point: Vector2 = bed + Vector2(rng.randf_range(-2.25,2.25),rng.randf_range(-1.16,1.16))
			_grass("marsh_reed_a" if i % 3 == 0 else "marsh_reed_b", point.x, WATER, point.y)
		for i in 3:
			_pad_positions.append(Vector3(bed.x + (i-1)*2.15, WATER + 0.017, bed.y + (1.8 if bed.y < 1 else -1.68) + rng.randf_range(-0.44,0.44)))
	for x in range(-18,32,12):
		var mist: GPUParticles3D = b._particles(HarbourLayout.FX[0])
		mist.position = Vector3(x,0.05,-7.5)
		mist.process_material.emission_box_extents = Vector3(6,0.14,4)
		b._add(air, mist, "Haar")
	# Lower and thinner over the near water, under the camera.
	for x in [-8, 14]:
		var near: Dictionary = HarbourLayout.FX[0].duplicate()
		near.pos = Vector3(x, WATER + 0.22, 7.2)
		near.box = Vector3(11, 0.06, 1.6)
		near.amount = 8
		near.energy = 1.2
		b._add(air, b._particles(near), "WaterMist")
	# Sparks of light wandering low over the reed beds.
	for bed in [Vector2(-13,-3.2), Vector2(1,4.0), Vector2(16,-3.9), Vector2(22,7.5)]:
		var flies: Dictionary = HarbourLayout.EMBERS.duplicate()
		flies.pos = Vector3(bed.x, 0.5, bed.y)
		flies.box = Vector3(2.2, 0.35, 1.2)
		flies.amount = 4
		flies.life = 4.0
		flies.spread = 180.0
		flies.speed = Vector2(0.05, 0.15)
		flies.gravity = Vector3.ZERO
		flies.turb = 0.6
		flies.fps = 2.0
		flies.energy = 1.4
		b._add(air, b._particles(flies), "Fireflies")


func _details() -> void:
	for p in [Vector2(-17.26,-1.21), Vector2(-2.8,-7.55), Vector2(14.25,-1.72),Vector2(27.4,-1.58)]:
		_sprite("marsh_willow", p.x,WATER,p.y)
		var leaves: Dictionary = HarbourLayout.FX[1].duplicate()
		leaves.pos = Vector3(p.x, 3.2, p.y + 0.3)
		leaves.box = Vector3(1.4, 0.5, 0.5)
		leaves.amount = 2
		leaves.dir = Vector3(0.3, -1, 0.4)
		leaves.speed = Vector2(0.25, 0.45)
		b._add(air, b._particles(leaves), "WillowLeaves")
	_sprite("marsh_skiff",-14.75,WATER,-1.32)
	_sprite("lobster_pots",-10.1,0,-0.45)
	_sprite("marsh_marker",-8.54,WATER,2.54)
	_sprite("marsh_marker",26.43,0,1.06)
	_box("EastWalk", Vector3(35,-0.105,2), Vector3(10,0.21,2), b._block_mat("decking",0.87))
	for x in range(30,40,2):
		for z in [0.94,3.06]:
			_box("EastPost",Vector3(x+0.12,0,z),Vector3(0.19,1.22,0.19),tar)
	var staff := b._add(world, Node3D.new(), "Staff") as Node3D
	staff.position = Vector3(26.26, 0.8, 1.06)
	b._collider(staff, Vector3(0.24,1.6,0.2))
	_sprite("marsh_skiff",23.15,WATER,5.77).flip_h = true
	_sprite("net",10.55,0,-0.5)
	_sprite("crates",15.72,0,-0.57)
	_sprite("barrel",16.86,0,-0.36)
	_box("Bellpost", Vector3(13,1.13,-0.72), Vector3(0.21,2.26,0.24), tar, true)
	_box("Arm", Vector3(12.62,2.19,-0.72), Vector3(1.13,0.16,0.25), timber)
	_sprite("chapel_bell",12.55,0.91,-0.54).scale = Vector3.ONE * 0.8
	for side in [-1,1]:
		_box("Gatepost", Vector3(18.95,1.42,2+side*1.19), Vector3(0.25,3.65,0.25), tar)
	_box("Lintel", Vector3(18.95,3.06,2), Vector3(0.34,0.23,2.98), timber)
	# One shared mesh for the sagging chain carried between the two posts.
	var links := MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	var link := TorusMesh.new()
	link.inner_radius = 0.032
	link.outer_radius = 0.061
	link.rings = 10
	link.ring_segments = 6
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#958479")
	iron.metallic = 0.58
	iron.roughness = 0.62
	link.material = iron
	links.mesh = link
	links.instance_count = 18
	for i in links.instance_count:
		var z := (i - 8.5) * 0.12
		var basis := Basis(Vector3.BACK, i % 2 * PI / 2).scaled(Vector3(1,1,1.6))
		basis = basis.rotated(Vector3.RIGHT, -atan(0.48 * z))
		links.set_instance_transform(i, Transform3D(basis, Vector3(18.95,0.72+0.24*z*z,2+z)))
	var chain := MultiMeshInstance3D.new()
	chain.multimesh = links
	b._add(world, chain, "Chain")
