extends RefCounted
## The churchyard uses the same stone, slate, timber and pixel scale as
## the quay. Ground is continuous. Low kerbs and side aisles stay walkable.

var b
var world: Node3D
var lights: Node3D
var spots := []
var ashlar: Material
var cap: Material
var slate: Material
var oak: Material
var walnut: Material
var brass: Material
var dark: Material
var road: Material


func build(builder, root: Node3D, inside: bool) -> void:
	b = builder
	world = b._add(root, Node3D.new(), "World")
	lights = b._add(root, Node3D.new(), "Lights")
	ashlar = b._block_mat("stone_wall", 0.86, Color("#CCC1B3"))
	cap = b._block_mat("step_tread", 0.91, Color("#E4DACC"))
	slate = b._block_mat("slate_roof_v2", 0.89)
	oak = b._block_mat("planks", 0.88, Color("#D4A076"))
	walnut = b._block_mat("planks", 0.95, Color("#8A6351"))
	brass = b._block_mat("plaster_wall", 0.76, Color("#F3B563"))
	dark = b._block_mat("stone_wall", 0.97, Color("#403746"))
	road = b._block_mat("cobbles", 0.94, Color("#D7CDC4"))
	var rig := root.get_node("CameraRig") as CameraRig
	var env: Environment = root.get_node("Environment").environment
	var at := Vector3(0, 0, 4.4) if inside else Vector3(-7, 0, 3.7)
	root.get_node("Rook").position = at
	root.get_node("Wick").position = at + Vector3.LEFT
	b._add(root, Marker3D.new(), "Spawn").position = at
	if inside:
		env.background_color = Color("#110F1A")
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		env.ambient_light_color = Color("#9094B4")
		env.ambient_light_energy = 0.73
		rig.fov = 23
		rig.distance = 22
		rig.pitch_deg = 31
		rig.limits_x = Vector2(-0.58, 0.58)
		rig.limits_z = Vector2(-3.55, 0.55)
		rig.look_ahead_z = -1.65
		_nave(root)
		# The same dark-between-lights pass as the other rooms. The windows
		# and the door stay cool; the candles make the warm pools. The
		# service light is a soft wash now, so the candles lead.
		preload("res://tools/build_interior.gd").pools_of_light(root, ["Rose", "Glass-1", "Glass1", "Door", "Service"])
		var service := lights.get_node("Service") as FlickerLight
		service.base_energy = 2.0
		service.light_energy = 2.0
		for candle in lights.get_children():
			if world.has_node(NodePath(candle.name)) and candle.flicker > 0.1:
				(world.get_node(NodePath(candle.name)).material_override as ShaderMaterial).set_shader_parameter("self_glow", 1.55)
	else:
		rig.fov = 27.0
		rig.distance = 26.0
		rig.pitch_deg = 28
		rig.limits_x = Vector2(-6.1, 6.1)
		rig.limits_z = Vector2(-5.4, 0.67)
		rig.look_ahead_z = -3.65
		b._build_moon(lights)
		var sky: Node3D = b._add(root.get_node("CameraRig/Camera"), Node3D.new(), "Sky")
		b._build_sky(sky)
		sky.get_node("Moon").position = Vector3(-37, 26.7, -99.5)
		sky.get_node("Lighthouse").hide()
		env.fog_height = 0.28
		env.fog_height_density = 0.42
		_yard(root)
	b._build_triggers(root.get_node("Triggers"), spots)


func _box(id: String, centre: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	b._box(world, id, centre-size/2, centre+size/2, mat, solid)


func _fence(id: String, x: float, z: float, width: float, depth: float) -> void:
	var barrier := Node3D.new()
	barrier.position = Vector3(x, 1, z)
	b._add(world, barrier, id)
	b._collider(barrier, Vector3(width, 2, depth))


func _bounds(root: Node3D, x: float, z: float) -> void:
	root.set_meta("walkable", AABB(Vector3(-x, -0.1, -z), Vector3(x*2, 0.4, z*2)))
	for s in [-1, 1]:
		_fence("End%d" % s, 0, s*(z+0.1), x*2, 0.2)
		_fence("Edge%d" % s, s*(x+0.1), 0, 0.2, z*2)


func _spot(label: String, x: float, z: float, width: float, depth := 0.55) -> void:
	spots.append({"name": label.to_pascal_case(), "id": label, "label": label,
		"kind": "examine", "pos": Vector3(x, 0, z), "size": Vector3(width, 1.7, depth)})


func _prop(id: String, key: String, pos: Vector3, sway := 0.0) -> Sprite3D:
	var sprite := WorldScale.sprite(b._tex("props/" + key))
	sprite.position = pos
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if sway > 0:
		sprite.material_override = b._sway_mat(sprite.texture, false, sway)
	if key in ["chapel_rose", "chapel_window", "chapel_candles", "chapel_bus", "lamp_post"]:
		var mat: ShaderMaterial = b._sway_mat(sprite.texture, false, 0.0).duplicate()
		if key in ["chapel_rose", "chapel_window"]:
			mat.set_shader_parameter("glow", b._tex("props/" + key + "_glow"))
			mat.set_shader_parameter("glow_energy", 1.68)
		else:
			mat.set_shader_parameter("self_glow", 0.6 if key == "chapel_bus" else 1.4)
			mat.set_shader_parameter("glass", key == "chapel_candles")
			mat.set_shader_parameter("self_glow_min", 0.76)
		sprite.material_override = mat
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._add(world, sprite, id)
	return sprite


func _light(id: String, pos: Vector3, power: float, radius: float, shadow := false, colour := Color("#FFB66C")) -> void:
	var source := FlickerLight.new()
	source.position = pos
	source.light_color = colour
	source.light_energy = power
	source.base_energy = power
	source.omni_range = radius
	source.omni_attenuation = 0.94
	source.light_specular = 0.0
	source.light_volumetric_fog_energy = 1.0
	source.shadow_enabled = shadow
	source.flicker = 0.055
	b._add(lights, source, id)


## Mist low between the graves, leaves from the yews, embers off the
## votives and moths at the lamps.
const YARD_AIR := [
	{"name": "Mist", "frames": ["mist_wisp"], "pos": Vector3(-2, 0.22, -4.7), "box": Vector3(26, 0.1, 4.5),
		"amount": 10, "life": 40.0, "dir": Vector3.RIGHT, "spread": 4.0, "speed": Vector2(0.15, 0.3),
		"energy": 1.1, "billboard": 2, "fade": true},
	{"name": "GraveMist", "frames": ["mist_wisp"], "pos": Vector3(0, 0.1, -1.5), "box": Vector3(12, 0.04, 1.4),
		"amount": 12, "life": 32.0, "dir": Vector3.LEFT, "spread": 4.0, "speed": Vector2(0.08, 0.16),
		"energy": 1.4, "billboard": 2, "fade": true},
	{"name": "Leaves", "frames": ["leaf_0", "leaf_1"], "pos": Vector3(-3, 6.5, -3), "box": Vector3(20, 1, 1.5),
		"amount": 5, "life": 9.0, "dir": Vector3(1, -0.2, 0.4), "spread": 20.0, "speed": Vector2(0.6, 1.0),
		"gravity": Vector3(0, -0.15, 0), "fps": 6.0, "energy": 0.8, "turb": 1.0, "fade": true},
	{"name": "YewLeaves", "frames": ["leaf_0", "leaf_1"], "pos": Vector3(0, 3.6, -5.9), "box": Vector3(9, 0.6, 0.6),
		"amount": 3, "life": 6.0, "dir": Vector3(0.3, -1, 0.5), "spread": 25.0, "speed": Vector2(0.3, 0.5),
		"gravity": Vector3(0, -0.1, 0), "fps": 6.0, "energy": 0.8, "turb": 0.8, "fade": true},
]
const YARD_GLINTS := [Vector4(-3.36, -5.01, 1.4, 1.3), Vector4(3.36, -5.01, 1.4, 1.3), Vector4(0, -4.95, 1.1, 1.0),
	Vector4(-2.5, 6.71, 1.6, 1.2), Vector4(2.5, 6.71, 1.6, 1.2), Vector4(-8.07, 4.85, 1.3, 1.2),
	Vector4(5.53, -1.45, 0.9, 0.7), Vector4(10.91, -1.95, 0.7, 0.7)]
const VOTIVES := [Vector3(5.53, 0, -1.65), Vector3(10.91, 0, -2.15), Vector3(-8.04, 0, -3.13)]
const YARD_LAMPS := [Vector3(-2.5, 2.84, 6.71), Vector3(2.5, 2.84, 6.71), Vector3(-8.07, 2.65, 4.85)]


func _air(root: Node3D) -> void:
	var air: Node3D = b._add(root, Node3D.new(), "Air")
	for d in YARD_AIR:
		b._add(air, b._particles(d), d.name)
	for i in VOTIVES.size():
		var embers: Dictionary = HarbourLayout.EMBERS.duplicate()
		embers.pos = VOTIVES[i] + Vector3(0, 0.42, 0.05)
		embers.box = Vector3(0.18, 0.02, 0.05)
		b._add(air, b._particles(embers), "Embers%d" % i)
	for i in YARD_LAMPS.size():
		var moths: Dictionary = HarbourLayout.LAMP_FX.moths.duplicate()
		moths.pos = YARD_LAMPS[i]
		b._add(air, b._particles(moths), "Moths%d" % i)


func _votive(id: String, pos: Vector3, strength := 1.25) -> void:
	_prop(id, "chapel_candles", pos)
	_light(id, pos + Vector3(0, 0.48, 0.2), strength, 3.6)
	# Candle flames gutter more than lamps.
	(lights.get_node(id) as FlickerLight).flicker = 0.16


func _roof(id: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var m := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = size
	m.mesh = prism
	m.position = pos
	m.material_override = material
	b._add(world, m, id)


func _front() -> void:
	_box("Chapel", Vector3(0, 2.73, -10.5), Vector3(10.8, 5.46, 9.8), ashlar, true)
	_roof("Gable", Vector3(0, 7.29, -10.48), Vector3(10.82, 3.68, 9.8), ashlar)
	for side in [-1, 1]:
		var x: float = side*3.36
		_box("Foot%d" % side, Vector3(x, 0.27, -5.53), Vector3(4.32, 0.54, 0.32), dark)
		_box("Course%d" % side, Vector3(x, 0.55, -5.5), Vector3(4.39, 0.14, 0.46), cap)
		_prop("Glass%d" % side, "chapel_window", Vector3(x, 1.23, -5.55))
		_light("Glass%d" % side, Vector3(x, 2.54, -5.01), 1.83, 4.65, false, Color("#FFBE88"))
		for offset in [-1.54, 1.54]:
			var name := "Buttress%d%d" % [side, signi(int(offset))]
			var bx: float = x+offset
			_box(name, Vector3(bx, 2.45, -5.46), Vector3(0.52, 4.9, 0.72), ashlar)
			_box(name+"Base", Vector3(bx, 0.51, -5.36), Vector3(0.75, 1.02, 0.99), dark)
			for y in [1.06, 3.84, 4.92]:
				_box(name+str(int(y)), Vector3(bx, y, -5.36), Vector3(0.78, 0.18, 1.04), cap)
		var roof: MeshInstance3D = b._box(world, "Roof%d" % side, Vector3(side*2.87-3.64, 6.97, -15.92), Vector3(side*2.87+3.64, 7.3, -5.08), slate, false)
		roof.rotation.z = -side * 0.604
		_box("Eaves%d" % side, Vector3(side*5.43, 5.17, -10.4), Vector3(0.76, 0.33, 10.63), dark)
	_prop("Door", "chapel_door", Vector3(0, 0.065, -5.51))
	_box("Sill", Vector3(0, 0.045, -5.26), Vector3(2.8, 0.09, 0.68), cap)
	_prop("Rose", "chapel_rose", Vector3(0, 3.9, -5.47))
	_light("Rose", Vector3(0, 5.25, -4.95), 1.4, 4.2)
	# Bell tower, offset on the west side so it reads against the sky.
	_box("Tower", Vector3(-6.24, 4.07, -8.2), Vector3(3.38, 8.14, 4.0), ashlar, true)
	for y in [0.28, 5.24, 8.13, 10.36]:
		_box("Band%d" % int(y), Vector3(-6.24, y, -8.2), Vector3(3.75, 0.31, 4.38), cap)
	for s in [-1, 1]:
		_box("Belfry%d" % s, Vector3(-6.24+1.4*s, 9.24, -8.2), Vector3(0.59, 2.25, 4), ashlar)
	_prop("Bell", "chapel_bell", Vector3(-6.24, 8.57, -6.45))
	_roof("BelfryRoof", Vector3(-6.24, 11.35, -8.2), Vector3(4.25, 2.01, 4.8), slate)
	_prop("TowerGlass", "chapel_window", Vector3(-6.24, 1.39, -6.16))
	_prop("Ivy", "ivy", Vector3(-6.61, 4.05, -6.0), 2.0)
	_spot("chapel_door", 0, -5.48, 2.45)


func _yard(root: Node3D) -> void:
	_bounds(root, 14, 7)
	_box("Downs", Vector3(0,-0.6,-3), Vector3(86,1.2,78), b._block_mat("grass_v2", 0.94), true)
	_box("Lane", Vector3(0,0,2.43), Vector3(54,0.026,3.15), road)
	_box("Walk", Vector3(0,0,1.8), Vector3(3,0.046,15), road)
	_box("Path", Vector3(4.65,0,-0.28), Vector3(6.3,0.034,1.66), road)
	_front()
	_prop("Bus", "chapel_bus", Vector3(-5.7,0.018,2.36))
	_prop("Stop", "chapel_stop", Vector3(-9,0,4.13))
	_spot("quay_road", 0, 7.05, 3.1)
	for side in [-1,1]:
		var x: float = side*2.1
		_box("Gate%d" % side, Vector3(x,0.69,7.18), Vector3(0.65,1.38,0.65), ashlar)
		_box("Cap%d" % side, Vector3(x,1.42,7.18), Vector3(0.8,0.12,0.8), cap)
		_prop("Post%d" % side, "lamp_post", Vector3(side*2.5,0,6.84))
		_light("Post%d" % side, Vector3(side*2.5,2.84,6.71), 3.9, 7.0)
		_box("Wall%d" % side, Vector3(side*11.4,0.34,7.48), Vector3(18,0.68,0.52), ashlar)
		_box("Coping%d" % side, Vector3(side*11.4,0.724,7.48), Vector3(18.1,0.11,0.64), cap)
		_box("Border%d" % side, Vector3(side*1.53,0,-2.35), Vector3(0.17,0.13,6.4), cap)
		_box("Kerb%d" % side, Vector3(side*1.53,0,5.58), Vector3(0.17,0.13,3.16), cap)
		_prop("Shrub%d" % side, "bush", Vector3(side*4.7,0,-4.72), 1.4)
		_votive("Welcome%d" % side, Vector3(side*1.5,0.09,-4.84))
		# Stagger a second line of yews behind the gaps at the edge of the yard.
		for i in 10:
			var far := _prop("Grove%d_%d" % [side,i], "chapel_yew", Vector3(side*(5+i*2.8),-0.45,-14.4-cos(i*1.7)*2), 1.6)
			far.scale *= 0.78 + 0.18*cos(i*2.3)
			far.flip_h = i%2 == 0
		for i in 8:
			var tree := _prop("Yew%d_%d" % [side,i], "chapel_yew", Vector3(side*(6.3+i*2.35),0,-8.2-absf(sin(i*2))*3), 2.2)
			tree.flip_h = i%3 == 2
			tree.position.y -= 0.36 * (i%4)
		for i in 4:
			var edge := _prop("EdgeTree%d_%d" % [side,i], "chapel_yew", Vector3(side*(15.3+i%2),0,-5.8+i*2.18), 2.2)
			edge.flip_h = i%2 == 0
			edge.position.y -= 0.42 * (i%3)
	for i in 11:
		var x: float = [-12.9,-10.3,-8.4,-12.2,-9.65,7.25,9.5,12.8,10.5,12.3,-5.9][i]
		var z: float = [-5.1,-4.45,-3.3,-1.45,-0.7,-5.2,-4.73,-5.45,-2.34,-0.86,-1.0][i]
		_prop("Stone%d" % i, "chapel_stone_a" if i%2 else "chapel_stone_b", Vector3(x,0,z))
		_fence("Footing%d" % i,x,z,0.78,0.36)
		_prop("Flowers%d" % i, "flowers_a" if i%3 else "flowers_b", Vector3(x+0.39,0,z+0.2), 1.44)
	_prop("YewWest", "chapel_yew", Vector3(-9,0,-5.9), 2.0)
	_prop("YewEast", "chapel_yew", Vector3(8.68,0,-5.95), 2.0)
	_prop("Ada", "chapel_marker", Vector3(7,0,-1.8))
	_prop("Wreath", "chapel_wreath", Vector3(7.6,0,-1.63))
	_prop("Gorse", "gorse", Vector3(10.8,0,-5.9), 2.0)
	_fence("Marker", 7.09,-1.8,1.31,0.48)
	_spot("ada_grave",7,-1.8,1.66,0.76)
	_votive("ForAda",Vector3(5.53,0,-1.65),1.61)
	_votive("East",Vector3(10.91,0,-2.15),1.05)
	_votive("West",Vector3(-8.04,0,-3.13))
	_light("Stop",Vector3(-8.07,2.65,4.85),2.1,6.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 361
	for i in 148:
		var x := rng.randf_range(1.72,15.2) * (1 if i%2 else -1)
		var z := rng.randf_range(4.2,8.6) if i%3 == 0 else rng.randf_range(-6.2,-1.23 if x>0 else 0.66)
		var key: String = ["tuft_a","tuft_b","tuft_c","flowers_b","tuft_b","flowers_a"][i%6]
		_prop("Grass%d" % i,key,Vector3(x,0,z),1.8)
	_air(root)
	# Damp paths catch the chapel windows, the lamps and Ada's candles.
	for id in ["Lane", "Walk", "Path"]:
		b._wet_stone(world.get_node(id), PackedVector4Array(YARD_GLINTS))
	b._build_npcs(root.get_node("Npcs"), [
		{"name":"Harrow","frames":"harrow","label":"mayor_yard","pos":Vector3(-2.4,0,-2.92),"facing":"right"},
		{"name":"Grace","frames":"grace","label":"grace_yard","pos":Vector3(3,0,-1.86),"facing":"left"},
		{"name":"Tobias","frames":"tobias","label":"keeper_yard","pos":Vector3(-3.65,0,1),"facing":"right"},
	])


## Face the existing joinery, leaving the aisle and seat collisions alone.
func _carving(id: String, at: Vector3, side: int) -> void:
	var back := side == 0
	var tex: Texture2D = b._tex("textures/pew_back" if back else "textures/pew_end")
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.5, WorldScale.px(34)) if back else Vector2(0.72, 1.04)
	face.mesh = quad
	var mat := WorldScale.facade_material(tex)
	if back:
		mat.texture_repeat = true
		mat.uv1_scale.x = quad.size.x / WorldScale.px(tex.get_width())
	face.material_override = mat
	face.position = at
	face.rotation.y = side * PI / 2
	b._add(world, face, id)


func _nave(root: Node3D) -> void:
	_bounds(root,6.4,5.8)
	_box("Floor",Vector3(0,-0.34,0),Vector3(13,0.68,11.74),oak,true)
	_box("Apse",Vector3(0,3.75,-6.08),Vector3(13.65,7.5,0.56),ashlar)
	_box("Wainscot",Vector3(0,0.7,-5.72),Vector3(13,1.4,0.2),walnut)
	_box("Rail",Vector3(0,1.42,-5.66),Vector3(13.15,0.15,0.3),oak)
	_prop("Rose","chapel_rose",Vector3(0,2.45,-5.69))
	_light("Rose",Vector3(0,3.62,-5.1),2.4,6.1,false,Color("#FFA271"))
	_box("Altar",Vector3(0,0.47,-4.72),Vector3(4.22,0.94,1.18),walnut,true)
	_box("Cloth",Vector3(0,0.96,-4.72),Vector3(4.39,0.14,1.26),b._block_mat("plaster_wall",0.89,Color("#FADCAF")))
	_box("Inlay",Vector3(0,0.72,-4.1),Vector3(4.23,0.08,0.07),brass)
	_prop("Wreath","chapel_wreath",Vector3(0,1.03,-4.55))
	_box("Carpet",Vector3(0,0,1.42),Vector3(2.94,0.026,8.8),b._block_mat("plaster_wall",0.98,Color("#963849")))
	for side in [-1,1]:
		var x: float = 4.42*side
		_box("Aisle%d"%side,Vector3(6.64*side,2.25,0),Vector3(0.5,4.5,11.88),ashlar)
		_box("Trim%d"%side,Vector3(1.32*side,0.016,1.42),Vector3(0.071,0.012,8.78),brass)
		_prop("Glass%d"%side,"chapel_window",Vector3(x,1.75,-5.69))
		_light("Glass%d"%side,Vector3(x,2.63,-4.8),2.8,6,false,Color("#A1ADC9"))
		_votive("Altar%d"%side,Vector3(1.48*side,1.03,-4.55),1.25)
		_prop("Flowers%d"%side,"flowers_b",Vector3(0.83*side,1.03,-4.21))
		for j in 2:
			var col := "Column%d_%d"%[side,j]
			var cx: float = (2.84+3.13*j)*side
			_box(col,Vector3(cx,3.65,-5.52),Vector3(0.53,7.3,0.64),dark)
			for y in [0.32,1.43,5.03,6.67]:
				_box(col+str(int(y)),Vector3(cx,y,-5.51),Vector3(0.73,0.2,0.83),cap)
		for j in 3:
			var pew := "Pew%d_%d"%[side,j]
			var z := 0.52+1.95*j
			var mid: float = 3.78*side
			_box(pew,Vector3(mid,0.23,z),Vector3(3.42,0.46,0.64),walnut,true)
			_box(pew+"Seat",Vector3(mid,0.47,z),Vector3(3.5,0.12,0.72),oak)
			_box(pew+"Back",Vector3(mid,0.76,z+0.28),Vector3(3.5,0.53,0.13),walnut)
			_carving(pew+"Rail", Vector3(mid,0.76,z+0.351), 0)
			_box(pew+"Top",Vector3(mid,1.04,z+0.28),Vector3(3.52,0.09,0.17),oak)
			for end in [-1,1]:
				_carving(pew+"Carving"+str(end), Vector3(mid+1.776*end,0.52,z), end)
				_box(pew+str(end),Vector3(mid+1.7*end,0.52,z),Vector3(0.14,1.04,0.72),oak)
			_box(pew+"Stand",Vector3(side*6.05,0.57,z),Vector3(0.56,1.14,0.58),walnut,true)
			_votive(pew+"Wax",Vector3(side*6.05,1.14,z),2.3)
	_light("Service",Vector3(0,3.49,0.5),4.0,9.0,true,Color("#FFDEAA"))
	_light("Door",Vector3(0,2.18,6.1),2.2,5.8,false,Color("#B0C9FA"))
	_box("Sill",Vector3(0,0.034,5.65),Vector3(2.6,0.06,0.32),cap)
	_spot("chapel_out",0,5.83,2.6)
	b._build_npcs(root.get_node("Npcs"), [
		{"name":"Harrow","frames":"harrow","label":"mayor_yard","pos":Vector3(0.88,0,-2.69),"facing":"left"},
		{"name":"Grace","frames":"grace","label":"grace_yard","pos":Vector3(2.9,0,-0.43),"facing":"up"},
		{"name":"Tobias","frames":"tobias","label":"keeper_yard","pos":Vector3(-3.21,0,-0.53),"facing":"up"},
		{"name":"Kit","frames":"kit","label":"kit_service","pos":Vector3(-4.67,0,-0.49),"facing":"up"},
	])
