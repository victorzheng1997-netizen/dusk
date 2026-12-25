extends Node3D
## Shared world-scale props, surfaces and lighting for the walkable rooms and close-ups.
const Air := preload("res://world/light_air.gd")
const SWAY_SHADER := preload("res://world/shaders/sway.gdshader")
const ART := "res://art/world/"
static var _tex_cache := {}
static var _normal_cache := {}
static var _box_meshes := {}
static var _sway_mats := {}
var scenery: Node3D
var van: Node3D
var _materials := {}


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(ART + path + ".png")
	return _tex_cache[path]


func _box(at: Vector3, size: Vector3, finish := "planks", tint := "a57550") -> MeshInstance3D:
	var key := finish + tint
	if not _materials.has(key):
		var mat := WorldScale.block_material(_tex("textures/" + finish))
		mat.albedo_color = Color(tint)
		if not _normal_cache.has(finish):
			_normal_cache[finish] = ResourceLoader.exists(ART + "normals/" + finish + ".png")
		if _normal_cache[finish]:
			mat.normal_enabled = true
			mat.normal_texture = _tex("normals/" + finish)
			mat.normal_scale = 2.0
		_materials[key] = mat
	var block := MeshInstance3D.new()
	if not _box_meshes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_box_meshes[size] = mesh
	block.mesh = _box_meshes[size]
	block.material_override = _materials[key]
	block.position = at
	scenery.add_child(block)
	return block


func _prop(key: String, x: float, y: float, z: float, flip := false) -> Sprite3D:
	var sprite := WorldScale.sprite(_tex(key if "/" in key else "props/" + key))
	sprite.position = Vector3(x,y,z)
	sprite.flip_h = flip
	if key in ["marsh_reed_a", "marsh_reed_b", "marsh_sedge", "marsh_willow", "wild_iris"]:
		if not _sway_mats.has(key):
			var wind := ShaderMaterial.new()
			wind.shader = SWAY_SHADER
			wind.set_shader_parameter("tex", sprite.texture)
			wind.set_shader_parameter("amp_px", 2.0 if key == "marsh_willow" else 3.0)
			wind.set_shader_parameter("speed", 0.65)
			_sway_mats[key] = wind
		sprite.material_override = _sway_mats[key]
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(sprite)
	return sprite


func _floor_art(key: String, x: float, z: float, size := Vector2.ZERO) -> MeshInstance3D:
	var tex := _tex(key)
	var mesh := PlaneMesh.new()
	mesh.size = WorldScale.facade_size(tex) if size == Vector2.ZERO else size
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = Vector3(x, 0.012 if key.begins_with("props") else 0.026, z)
	var mat := WorldScale.facade_material(tex)
	if key.begins_with("fx"):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery.add_child(piece)
	return piece


func _light(at: Vector3, tint: String, power: float, reach: float, flame := false) -> OmniLight3D:
	var light := FlickerLight.new()
	light.position = at
	light.light_color = Color(tint)
	light.base_energy = power
	light.light_energy = power
	light.light_specular = 0.12
	light.flicker = 0.07 if flame else 0.0
	light.omni_range = reach
	light.omni_attenuation = 1.45
	scenery.add_child(light)
	return light


func _air(light: OmniLight3D, glass: bool) -> void:
	var haze := Air.new()
	haze.setup(light, glass)
	light.add_child(haze)


func _lamp(x: float, y: float, z: float, power := 3.4, fixture := "cottage_lamp") -> void:
	var lamp := _prop(fixture, x,y,z)
	lamp.shaded = false
	lamp.modulate = Color(1.8,1.45,1)
	var key := _light(Vector3(x,y+0.42,z+0.16), "ffb260", power, 5.4, true)
	_cast_shadow(key)


func _cast_shadow(light: OmniLight3D) -> void:
	light.set_meta("preset_shadow", true)
	light.shadow_enabled = Game.options.graphics != "low"
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	light.shadow_bias = 0.05


func _hanging_lantern(id: String, at: Vector3, glass: Sprite3D, offset: Vector3, power: float, reach: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = id
	pivot.position = at
	scenery.add_child(pivot)
	glass.shaded = false
	pivot.add_child(glass)
	var flame := _light(Vector3.ZERO, "ffb062", power, reach, true)
	flame.name = id + "Light"
	flame.reparent(pivot, false)
	flame.position = offset
	_cast_shadow(flame)
	return pivot


func _window(x: float, z: float, day := true, dim := 1.0, inland := false) -> void:
	var pane := _prop("cannery_window" if inland else ("day_window" if day else "cottage_window"), x, 0.96, z)
	if inland:
		pane.scale = Vector3(0.64,0.82,1)
	pane.shaded = false
	pane.modulate = Color(1.4,1.3,1.12) if day else Color(0.86,1.0,1.25)
	_box(Vector3(x,0.92,z), Vector3(1.98,0.1,0.34))
	var light := _light(Vector3(x,2.0,z+0.42), "ffe1aa" if day else "81afff", 4.1, 6.5)
	_air(light,true)
	light.get_node("LightAir").dim = dim


func _table(x: float, z: float, width: float) -> void:
	_box(Vector3(x,0.77,z),Vector3(width,0.12,1.08),"planks","ecc899")
	_box(Vector3(x,0.62,z),Vector3(width-0.1,0.2,0.98),"planks","94593d")
	for side in [-1,1]:
		for depth in [-0.39,0.39]:
			_box(Vector3(x+side*(width/2-0.17),0.34,z+depth),Vector3(0.14,0.68,0.14))


func _van() -> void:
	van = Node3D.new()
	scenery.add_child(van)
	var first := scenery.get_child_count()
	# Coach-built body. The side window faces the conversation.
	_box(Vector3(1.92,0.64,-1.1),Vector3(4.65,0.58,1.76),"office_boards","457380")
	_box(Vector3(2.69,1.54,-1.1),Vector3(3.06,1.58,1.74),"planks_quiet","f9dfac")
	_box(Vector3(0.74,1.4,-1.1),Vector3(1,1.03,1.66),"slate_roof","365166")
	for x in [0.23,1.18]:
		_box(Vector3(x,1.49,-1.1),Vector3(0.09,1.18,1.76),"office_boards","488583")
	_box(Vector3(0.71,1.98,-1.1),Vector3(1.15,0.15,1.83),"office_boards","528791")
	_box(Vector3(2.69,2.35,-1.1),Vector3(3.21,0.13,1.85),"planks","806044")
	_box(Vector3(1.89,0.91,-0.19),Vector3(4.56,0.11,0.08),"planks","e0b45a")
	_box(Vector3(0.75,1.26,-0.18),Vector3(0.98,0.075,0.14),"planks","e2c39a")
	_prop("cottage_note",0.72,1.29,-0.12)
	_box(Vector3(-0.45,0.37,-1.1),Vector3(0.18,0.12,1.95),"rock","656977")
	_box(Vector3(-0.44,0.73,-1.1),Vector3(0.12,0.52,0.93),"planks","241d29")
	_box(Vector3(-0.11,1.01,-1.1),Vector3(0.83,0.18,1.55),"office_boards","659795")
	for z in [-1.84,-0.36]:
		_box(Vector3(-0.49,0.84,z),Vector3(0.16,0.22,0.22),"plaster_wall","ffd391")
		_light(Vector3(-0.61,0.87,z),"ffda82",0.61,1.9)
	for x in [1.26,2.69,4.13]:
		_box(Vector3(x,1.66,-0.18),Vector3(0.1,1.38,0.11),"planks","6e4636")
	for y in [1.11,2.22]:
		_box(Vector3(2.69,y,-0.16),Vector3(3.01,0.09,0.1),"planks","7d5243")
	for slot in 5:
		_box(Vector3(1.57+slot*0.19,1.91,-0.21),Vector3(0.095,0.29,0.06),"planks","35293b")
	for x in [0.25,3.48]:
		_box(Vector3(x,0.82,-0.18),Vector3(1.1,0.17,0.34),"office_boards","416579")
		for i in 3:
			var rim := MeshInstance3D.new()
			var tyre := CylinderMesh.new()
			tyre.radial_segments = 16
			tyre.top_radius = [0.43,0.25,0.12][i]
			tyre.bottom_radius = tyre.top_radius
			tyre.height = 0.21
			rim.mesh = tyre
			rim.rotation.x = PI/2
			rim.position = Vector3(x,0.43,-0.21+i*0.05)
			var mat := WorldScale.block_material(_tex("textures/plaster_wall"))
			mat.albedo_color = Color(["#171629","#af9f88","#3c4359"][i])
			rim.material_override = mat
			scenery.add_child(rim)
	for piece in scenery.get_children().slice(first):
		piece.reparent(van,false)
