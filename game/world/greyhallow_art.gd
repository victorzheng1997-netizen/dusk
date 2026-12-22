extends RefCounted
## A local environment per set. The opening reuses rooms at different times
## of day and the quality switch can swap the environment while walking.
static func dress(room: Harbour) -> void:
	if room.map_id in ChapterTwo.MAPS or (ChapterTwo.active(Game.state) and room.map_id not in ChapterTwo.REUSED):
		return
	var grade := room.get_node("Grade/Rect") as ColorRect
	grade.material = grade.material.duplicate()
	grade.material.set_shader_parameter("atmosphere", 1.0)
	var world := room.get_node("Environment") as WorldEnvironment
	var env := world.environment.duplicate() as Environment
	world.environment = env
	env.glow_hdr_threshold = 0.83
	env.glow_intensity = 1.39
	env.ssao_enabled = true
	env.ssao_radius = 0.76
	env.ssao_intensity = 2.25
	env.ssao_light_affect = 0.35
	if room.map_id in ["laundry_row", "city_flat", "bedroom"]:
		env.glow_hdr_threshold = 0.95
	var camera := room.rig.get_node("Camera") as Camera3D
	camera.attributes.dof_blur_amount = 0.082
	if room.map_id == "city_walk":
		env.glow_hdr_threshold = 1.04
		env.glow_intensity = 1.22
	surrounds(room, room.map_id)


## The childhood memories borrow the set without its present-day actors.
static func surrounds(room: Node3D, place: String) -> void:
	var set_root := Node3D.new()
	set_root.name = "Surrounds"
	room.get_node("World").add_child(set_root)
	if room.has_node("World/Cut-1") and room.has_meta("walkable"):
		_joinery(set_root, room.get_meta("walkable"), place == "laundry_row")
	match place:
		"cottage":
			_prop(set_root, "room_plant", Vector3(1.27, 0.99, -3.28))
			_prop(set_root, "city_daffodils", Vector3(-1.48, 0.99, -3.29))
			_prop(set_root, "room_herbs", Vector3(-3.82, 2.24, -3.32))
		"laundry_row":
			_prop(set_root, "laundry_folded", Vector3(2, 2.16, -2.27))
			_prop(set_root, "cottage_books", Vector3(3.56, 1.49, -2.46))
			_prop(set_root, "room_herbs", Vector3(-1.8, 2.22, -2.56))
		"city_flat":
			_prop(set_root, "room_plant", Vector3(3.65, 0.94, -2.51))
			_prop(set_root, "room_herbs", Vector3(1.1, 2.14, -2.53))
		"inn":
			_prop(set_root, "room_herbs", Vector3(-2.37, 2.14, -4.31))
			_prop(set_root, "room_plant", Vector3(3.5, 0.99, -4.29))
			_prop(set_root, "inn_tankards", Vector3(-6.52, 1.12, -2.16))
		"inn_room":
			_prop(set_root, "city_daffodils", Vector3(-1.42, 0.99, -2.68))
		"bedroom":
			_prop(set_root, "city_daffodils", Vector3(-1.84, 0.99, -2.69))
		"office":
			_prop(set_root, "cannery_tins", Vector3(4.65, 0, -2.41))
		"city_walk":
			# Keep the lane to the bus shelter clear between the garden walls.
			for i in [-19,-17,-15,-13,-11,-3,-1,1,3,5,7,9,11,13,15,17]:
				_prop(set_root, "tuft_a" if i % 3 else "flowers_a", Vector3(i,0,5.48 + 0.16*sin(i)), true)
			# No tree at Alder's. It would stand in front of the whole bread scene.
			for x in [-17.5, -11.3, 6.6, 10.7]:
				_prop(set_root, "tree_a", Vector3(x, 0, 7.9), true)
				_prop(set_root, "gorse", Vector3(x + 0.5, 0, 5.75), true)
			_prop(set_root, "ivy", Vector3(-2.28, 3.34, -1.0), true)
		"churchyard":
			for x in [-13.1, -9.3, -2.4, 6.8, 11.6]:
				_prop(set_root, "gorse", Vector3(x, -0.16, 7.68), true)
				_prop(set_root, "bush", Vector3(x + 0.93, 0, 7.86), true)
			for x in [-10.8, -4.8, 2.52, 9.3]:
				_prop(set_root, "flowers_a", Vector3(x, 0.01, 5.37), true)
				_prop(set_root, "flowers_b", Vector3(x + 0.41, 0.01, 5.5), true)
		"harbour":
			_prop(set_root, "ivy", Vector3(-5.96, 4.31, -3.84), true)
			_prop(set_root, "ivy", Vector3(6.93, 3.12, -4.36), true)
			_prop(set_root, "gorse", Vector3(-2.6, 0, -4.01), true)
			_prop(set_root, "bush", Vector3(4.12, 0, -4.6), true)
			_prop(set_root, "lobster_pots", Vector3(11.26, 0, -3.71))
		"marsh":
			for x in [-17.7, -12.4, 3.1, 11.3, 22.2, 23.0, 23.8]:
				_prop(set_root, "marsh_reed_b", Vector3(x, -0.43, 7.6), true)
				_prop(set_root, "marsh_reed_a", Vector3(x + 0.85, -0.43, 7.95), true)
		"cannery":
			_prop(set_root, "fg_net_hanging", Vector3(-11.94, 0.49, -2.69))
			_prop(set_root, "fg_net_hanging", Vector3(3.86, 0.51, -2.69))


const SWAY_SHADER := preload("res://world/shaders/sway.gdshader")
static var _oak_mat: StandardMaterial3D
static var _boards_mat: StandardMaterial3D
static var _sway_cache := {}
static var _tex_cache := {}


## Panelling returns down the sides of each cutaway. The end grain on
## the short wall below the camera stays low enough to see the threshold.
static func _joinery(parent: Node3D, bounds: AABB, hall: bool) -> void:
	var wall := bounds.end.x
	var depth := bounds.end.z
	if _oak_mat == null:
		_oak_mat = WorldScale.block_material(preload("res://art/world/textures/step_tread.png"))
		_oak_mat.albedo_color = Color("#A57D60")
	if _boards_mat == null:
		_boards_mat = WorldScale.block_material(preload("res://art/world/textures/inn_panelling.png"))
		_boards_mat.albedo_color = Color("#907565")
	var oak := _oak_mat
	var boards := _boards_mat
	for side in [-1, 1]:
		var x: float = side * (wall - 0.04)
		var end := -0.14 if hall and side == 1 else depth
		var z := (end - depth) * 0.5
		_block(parent, boards, Vector3(x, 0.44, z), Vector3(0.09, 0.88, end + depth))
		_block(parent, oak, Vector3(x, 0.91, z), Vector3(0.19, 0.1, end + depth))
		_block(parent, oak, Vector3(x, 1.62, -depth * 0.45), Vector3(0.21, 3.24, 0.17))
		_block(parent, oak, Vector3(x, 1.62, depth - 0.08), Vector3(0.24, 3.24, 0.26))


static func _block(parent: Node3D, mat: Material, at: Vector3, size: Vector3) -> void:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	block.mesh = mesh
	block.material_override = mat
	block.position = at
	parent.add_child(block)


static func _prop(parent: Node3D, key: String, at: Vector3, wind := false) -> void:
	var tex: Texture2D = _tex_cache.get(key)
	if tex == null:
		tex = load("res://art/world/%s/%s.png" % ["backdrops" if key == "tree_a" else "props", key])
		_tex_cache[key] = tex
	var art := WorldScale.sprite(tex)
	art.name = key
	art.position = at
	art.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if wind:
		var mat: ShaderMaterial = _sway_cache.get(key)
		if mat == null:
			mat = ShaderMaterial.new()
			mat.shader = SWAY_SHADER
			mat.set_shader_parameter("tex", tex)
			mat.set_shader_parameter("amp_px", 2.0)
			mat.set_shader_parameter("hang", key == "ivy")
			mat.set_shader_parameter("billboard_y", false)
			_sway_cache[key] = mat
		art.material_override = mat
	parent.add_child(art)
