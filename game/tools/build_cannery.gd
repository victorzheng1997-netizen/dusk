extends "res://tools/build_interior.gd"
## A loading apron on the tide, with the weigh office behind it.
## The rail divides the two encounter spaces. Only Pike blocks the gap.

const ENTRY := Vector3(-8.4, 0, 1)
## The post by the bell stands between two windows: in front of one,
## its glow piled on the lit glass and burned it white.
const LAMPS := [Vector2(-9.62,-0.61), Vector2(-0.25,-2.58), Vector2(4.17,-2.72), Vector2(9.45,2.3)]
## Lit windows the wet apron catches after the lamps: x, z, energy, spread.
## The two bright panes are the ones still working late.
const WINDOW_GLINTS := [Vector4(-2,-3.0,2.0,1.6), Vector4(10,-3.0,2.0,1.6),
	Vector4(-10,-3.0,0.7,1.3), Vector4(2,-3.0,0.7,1.3)]
const AIR := [
	{"name": "WaterMist", "frames": ["mist_wisp"], "pos": Vector3(0,-0.6,6.2), "box": Vector3(16,0.08,1.6),
		"amount": 10, "life": 32.0, "dir": Vector3.RIGHT, "spread": 4.0, "speed": Vector2(0.12,0.24),
		"energy": 1.2, "billboard": 2, "fade": true},
	{"name": "YardMist", "frames": ["mist_wisp"], "pos": Vector3(0,0.06,1.6), "box": Vector3(9.5,0.03,1.8),
		"amount": 6, "life": 34.0, "dir": Vector3.LEFT, "spread": 4.0, "speed": Vector2(0.08,0.16),
		"energy": 1.1, "billboard": 2, "fade": true},
	{"name": "BoilerSteam", "frames": ["mist_wisp"], "box": Vector3(0.25,0.05,0.15),
		"amount": 5, "life": 5.0, "dir": Vector3(-0.15,1,0), "spread": 8.0, "speed": Vector2(0.2,0.3),
		"energy": 1.6, "turb": 0.4, "fade": true},
]


func build(builder, root: Node3D, inside: bool) -> void:
	if inside:
		_prepare(builder, root, true, 5.6, 3.3, Vector3(0,0,2.2))
		_office()
		pools_of_light(root)
		# The desk lamp sits against the pigeonholes; any brighter and it
		# burns a white patch on them.
		var desk := lights.get_node("DeskLight") as FlickerLight
		desk.base_energy = 2.9
		desk.light_energy = 2.9
	else:
		b = builder
		room = b._add(root, Node3D.new(), "World")
		lights = b._add(root, Node3D.new(), "Lights")
		b._add_stage(root)
		root.set_meta("walkable", AABB(Vector3(-10,-0.05,-3.2),Vector3(20,0.25,7.2)))
		root.get_node("Rook").position = ENTRY
		root.get_node("Wick").position = ENTRY + Vector3.LEFT
		b._add(root, Marker3D.new(), "Spawn").position = ENTRY
		var rig := root.get_node("CameraRig") as CameraRig
		rig.fov = 25.0
		rig.distance = 25.5
		rig.pitch_deg = 30.0
		rig.limits_x = Vector2(-6.5,6.5)
		rig.limits_z = Vector2(-2.3,0.55)
		rig.look_ahead_z = -1.85
		_yard()
		_air(root)
		b._build_npcs(root.get_node("Npcs"), [
			{"name":"Pike", "frames":"pike", "label":"pike", "pos":Vector3(-0.55,0,1),
				"facing":"left", "block_size":Vector3(1.19,2,2.18), "hidden_if":"pike_won"},
			{"name":"Drownbell", "frames":"drownbell", "label":"ring", "pos":Vector3(6,0,-0.52),
				"facing":"left", "shadow":"creature", "hidden_if":"ring_won"},
		])
	b._build_triggers(root.get_node("Triggers"), spots)


func _picture(id: String, key: String, x: float, y: float, z: float) -> Sprite3D:
	var s := WorldScale.sprite(b._tex("props/" + key))
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.position = Vector3(x,y,z)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._add(room,s,id)
	return s


func _yard() -> void:
	b._build_moon(lights)
	var stone: Material = b._block_mat("quay_wall", 0.88, Color("#A18882"))
	var red: Material = b._block_mat("terrace_wall", 0.94, Color("#D19176"))
	var steel: Material = b._block_mat("slate_roof_v2", 0.73, Color("#70727F"))
	var iron: Material = b._block_mat("planks", 0.85, Color("#674945"))
	_box("Apron",Vector3(0,-0.14,0.4),Vector3(20,0.28,7.2),b._block_mat("cobbles_wet",0.91),true)
	_box("Wharf",Vector3(0,-1.4,0.4),Vector3(20,2.24,7.2),stone)
	_solid("Lip",Vector3(0,1,4.12),Vector3(20,2,0.24))
	for side in [-1,1]:
		_solid("End",Vector3(side*10.1,1,0.4),Vector3(0.2,2,7.2))
	_box("Walk",Vector3(-14,-0.09,1),Vector3(8,0.18,2.1),b._block_mat("decking",0.91))
	_box("Works",Vector3(0,2.9,-7.2),Vector3(26,5.8,8),red,true)
	_box("Foot",Vector3(0,0.39,-3.15),Vector3(26,0.78,0.1),stone)
	_box("Eaves",Vector3(0,5.67,-3.15),Vector3(26.2,0.32,0.89),steel)
	_box("Roof",Vector3(0,6.0,-7.2),Vector3(26.5,0.36,8.9),steel)
	_box("Conduit",Vector3(0,3.73,-3.06),Vector3(26.1,0.15,0.21),iron)
	for x in range(-12,13,4):
		_box("Pier",Vector3(x,2.8,-3.03),Vector3(0.32,5.6,0.36),stone)
		_box("Base",Vector3(x,0.36,-2.91),Vector3(0.56,0.72,0.49),steel)
		_box("Cap",Vector3(x,3.58,-2.91),Vector3(0.57,0.25,0.5),steel)
		_picture("Vent","cannery_window",x,4.15,-2.82).scale = Vector3(0.8,0.52,1)
	for x in [-10,-2,2,10]:
		var glass := _picture("Glass","cannery_window",x,1.2,-3.07)
		var m: ShaderMaterial = b._sway_mat(glass.texture,false,0.0).duplicate()
		m.set_shader_parameter("glow",b._tex("props/cannery_window_glow"))
		m.set_shader_parameter("glow_energy",0.95 if x in [-2,10] else 0.23)
		glass.material_override = m
		_box("Sill",Vector3(x,1.16,-2.99),Vector3(3.33,0.14,0.32),steel)
	_picture("Freight","cannery_gate",-6,0,-3.04)
	_picture("OfficeDoor","chapel_door",6,0,-3.04)
	for x in [-6,6]:
		_box("Awning",Vector3(x,3.53,-2.68),Vector3(3.84,0.2,1.35),steel)
	_box("Gantry",Vector3(-6,3.96,-2.35),Vector3(6.3,0.24,0.31),iron)
	var pulley := _picture("Pulley","cannery_pulley",-6.3,2.04,-2.28)
	var swing: ShaderMaterial = b._sway_mat(pulley.texture,false,4.0).duplicate()
	swing.set_shader_parameter("hang",true)
	pulley.material_override = swing
	_picture("Bell","chapel_bell",-3.58,2.46,-2.36)
	for x in range(-10,11,2):
		_box("Pile",Vector3(x,-1.03,4.12),Vector3(0.25,2.65,0.28),iron)
		_box("Band",Vector3(x,0.17,4.12),Vector3(0.31,0.12,0.34),steel)
	for z in [-1.6,3.0]:
		var depth := 3.2 if z < 0 else 2.0
		_solid("Fence",Vector3(0,1,z),Vector3(0.21,2,depth))
		for y in [0.42,0.94]:
			_box("Rail",Vector3(0,y,z),Vector3(0.16,0.12,depth),iron)
	for z in [-3.0,-1.5,-0.1,2.1,3.91]:
		_box("Post",Vector3(0,0.63,z),Vector3(0.21,1.26,0.21),steel)
	_box("Latch",Vector3(0,0.84,1),Vector3(0.12,0.1,2.03),iron)
	_picture("Boiler","cannery_boiler",8.66,0,-1.86)
	_solid("Tank",Vector3(8.74,1,-2.5),Vector3(2.22,2,1.4))
	_picture("Tins","cannery_tins",-7.76,0,-1.91)
	_picture("Boxes","crates",-8.8,0,-2.21)
	_picture("Net","net",-3.2,0,-2.25)
	_picture("TeaChest","crates",-4.62,0,-2.16)
	_picture("TeaPot","cottage_kettle",-4.55,1.02,-2.11)
	_spot("yard_rest",-4.62,-2.16,1.4)
	_solid("Chest",Vector3(-4.62,0.5,-2.6),Vector3(1.56,1,0.95))
	_picture("Barrels","barrels",1.3,0,-2.02)
	_picture("MoreTins","cannery_tins",2.5,0,-1.82)
	_picture("Pots","lobster_pots",9.05,0,3.61)
	var sedge := _picture("Rest","marsh_sedge",9.68,0,3.78)
	sedge.material_override = b._sway_mat(sedge.texture,false,2.0)
	_picture("Mooring","marsh_skiff",-5.3,-0.85,5.86)
	_picture("Bowl","inn_bowl",7.55,0,-1.27)
	var seal := WorldScale.sprite(load("res://art/world/battle/drownbell/faint.png"))
	seal.position = Vector3(8.6,-0.125,-1.16)
	seal.flip_h = true
	b._add(room,seal,"Sleeper")
	_spot("ring_rest",8.6,-1.16,1.65)
	spots.back()["requires"] = "ring_won"
	_spot("works_out",-10,1,0.5,2.1)
	_spot("works_tins",-7.78,-1.91,1.48)
	_spot("works_pulley",-6.3,-2.28,1.15)
	_spot("office_door",6,-3.14,2.28)
	var sources := PackedVector4Array()
	for p in LAMPS:
		sources.append(Vector4(p.x,p.y,4.6,1.25))
	for g in WINDOW_GLINTS:
		sources.append(g)
	b._wet_stone(room.get_node("Apron"),sources)
	# The same timber apron runs all along the loading edge. A narrow
	# margin keeps the props out of both arenas.
	_box("Fender",Vector3(0,-0.04,3.94),Vector3(20,0.15,0.16),iron)
	for x in [-9.6,-6.8,-3.7,1.6,5.7,8.6]:
		_picture("Bollard","bollard",x,0,3.85)
	_picture("Catch","net",8.35,0,3.97)
	_picture("Tie","barrel",1.03,0,3.91)
	_picture("Tackle","crates",-9.49,0,3.65)
	_tide()


func _tide() -> void:
	b._build_water(room)
	var water := room.get_node("Water") as MeshInstance3D
	water.mesh.size = Vector2(76,52)
	water.position = Vector3(0,-0.82,2)
	var mat := water.material_override as ShaderMaterial
	var pos := PackedVector4Array()
	var colors := PackedVector4Array()
	for p in LAMPS:
		var lamp := _picture("Lamp","lamp_post",p.x,0,p.y)
		b._add_glass(lamp,HarbourLayout.PROP_GLOWS.lamp_post)
		var l := FlickerLight.new()
		l.base_energy = 3.8
		l.light_energy = l.base_energy
		l.position = Vector3(p.x,HarbourLayout.LAMP_HEAD,p.y+0.14)
		l.light_color = Color("#FFB568")
		l.light_volumetric_fog_energy = 1.32
		l.light_specular = 0.12
		l.omni_range = 8.1
		l.shadow_enabled = pos.size() in [1,2]
		if l.shadow_enabled:
			l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		b._add(lights,l,"Lamp")
		pos.append(Vector4(p.x,l.position.y,p.y,l.base_energy))
		var c := l.light_color.srgb_to_linear()
		colors.append(Vector4(c.r,c.g,c.b,1))
	mat.set_shader_parameter("reflect_count",pos.size())
	pos.resize(8)
	colors.resize(8)
	mat.set_shader_parameter("reflect_pos",pos)
	mat.set_shader_parameter("reflect_color",colors)
	mat.set_shader_parameter("water_y",water.position.y)
	mat.set_shader_parameter("edge_z",4.0)
	mat.set_shader_parameter("view_pitch_deg",30.0)
	var reed_tex: Texture2D = b._tex("props/marsh_reed_b")
	var rsz := WorldScale.facade_size(reed_tex)
	var rhw := rsz.x * 0.5
	var rarr := []
	rarr.resize(Mesh.ARRAY_MAX)
	rarr[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-rhw, rsz.y, 0.0), Vector3(rhw, rsz.y, 0.0),
		Vector3(rhw, 0.0, 0.0), Vector3(-rhw, 0.0, 0.0),
	])
	rarr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	rarr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	rarr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	rarr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var rmesh := ArrayMesh.new()
	rmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rarr)
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	rmm.mesh = rmesh
	var rpos := PackedVector3Array()
	for x in [-14, -11, 12, 15]:
		for i in 9:
			rpos.append(Vector3(x+sin(i*2.34),-0.86,3.4+i*0.41))
	var reeds := FoliageBatch.new()
	reeds.multimesh = rmm
	reeds.positions = rpos
	reeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reeds.material_override = b._sway_mat(reed_tex, false, 2.8)
	b._add(room, reeds, "Reeds")


## Moths and dust at each lamp, mist on the tide and the yard, steam off the boiler.
func _air(root: Node3D) -> void:
	var air: Node3D = b._add(root, Node3D.new(), "Air")
	for p in LAMPS:
		var head := Vector3(p.x,HarbourLayout.LAMP_HEAD,p.y+0.14)
		var moths: Dictionary = HarbourLayout.LAMP_FX.moths.duplicate()
		moths.pos = head
		b._add(air, b._particles(moths), "Moths%d" % int(p.x * 10))
		var dust: Dictionary = HarbourLayout.LAMP_FX.dust.duplicate()
		dust.pos = head + Vector3(0,-1.4,0.3)
		b._add(air, b._particles(dust), "Dust%d" % int(p.x * 10))
	for d in AIR:
		var e: Dictionary = d.duplicate()
		if e.name == "BoilerSteam":
			e.pos = Vector3(8.66,WorldScale.px(200),-1.9)
		b._add(air, b._particles(e), e.name)


func _office() -> void:
	_window("BackWindow",-3.96,-3.3)
	_window("EastWindow",3.92,-3.3,"high_cloud")
	_picture("Files","cannery_cabinet",-1.46,0,-2.73)
	_picture("TallFiles","cannery_cabinet",1.54,0,-2.73)
	_picture("Clock","cottage_clock",0,1.48,-3.11)
	_solid("Drawers",Vector3(0,1,-2.93),Vector3(4.7,2,0.71))
	_cloth("rug",0,0.26,"rug_rag")
	_cloth("mat",0,2.91)
	_picture("Desk","cannery_desk",0,0,-0.66)
	_solid("DeskBody",Vector3(0,0.65,-1.12),Vector3(3.2,1.3,0.94))
	_picture("Ledger","cannery_ledger",0,WorldScale.px(66),-0.625)
	_lamp("DeskLight",1.17,1.23,-0.56,3.75)
	_picture("Seat","chair_ladder",-2.17,0,-0.31).flip_h = true
	_solid("ChairBody",Vector3(-2.16,0.56,-0.58),Vector3(1,1.12,0.63))
	_table("SideTable",4.65,0.42,1.45,2.48)
	_prop("Books","books",4.59,0.83,1.04)
	_prop("Kettle","kettle",4.55,0.83,-0.26)
	_prop("Coat","coat",-5.19,0.75,-1.79)
	_picture("Stock","room_crates",-4.49,0,1.5)
	_picture("Samples","cannery_tins",-3.68,0,1.91)
	_solid("StockBody",Vector3(-4.21,0.48,1.27),Vector3(2.34,0.96,1.21))
	_spot("office_out",0,3.23,2.1)
	_spot("ledger",0,-0.7,1.9)
	_spot("office_files",-1.46,-2.65,1.72)
	_spot("office_coat",-5.19,-1.75,1.0)
	_spot("office_glass",3.92,-3.12,1.7)
