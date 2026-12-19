extends RefCounted
## The city street: Alder's Bread, a newsagent and a café, a lane down to
## the main road, and a bus shelter. Rook's door is at x 0.

const LAMPS := [Vector3(-4.2, 0, 3.6), Vector3(10.2, 0, 3.6), Vector3(-12.6, 0, 3.6), Vector3(-3.2, 0, 10.1), Vector3(11.5, 0, 10.1)]
## Steam, gutter mist and leaves, in HarbourLayout.FX's shape.
const AIR := [
	{"name": "LaundrySteam", "frames": ["mist_wisp"], "pos": Vector3(-6.4, 0.6, -1.7), "box": Vector3(0.6, 0.1, 0.3),
		"amount": 5, "life": 6.0, "dir": Vector3(0.15, 1, 0), "spread": 8.0, "speed": Vector2(0.18, 0.28),
		"energy": 1.6, "turb": 0.4, "fade": true},
	{"name": "BakerySteam", "frames": ["mist_wisp"], "pos": Vector3(15, 2.2, -0.45), "box": Vector3(1.2, 0.05, 0.1),
		"amount": 4, "life": 5.0, "dir": Vector3(0.1, 1, 0.2), "spread": 10.0, "speed": Vector2(0.15, 0.25),
		"energy": 1.6, "turb": 0.4, "fade": true},
	{"name": "GutterMist", "frames": ["mist_wisp"], "pos": Vector3(0, 0.08, 3.5), "box": Vector3(18, 0.04, 0.5),
		"amount": 12, "life": 30.0, "dir": Vector3.RIGHT, "spread": 4.0, "speed": Vector2(0.1, 0.2),
		"energy": 1.4, "billboard": 2, "fade": true},
	{"name": "StreetMist", "frames": ["mist_wisp"], "pos": Vector3(0, 0.06, 1.2), "box": Vector3(18, 0.03, 1.4),
		"amount": 8, "life": 34.0, "dir": Vector3.LEFT, "spread": 4.0, "speed": Vector2(0.08, 0.16),
		"energy": 1.2, "billboard": 2, "fade": true},
	{"name": "Leaves", "frames": ["leaf_0", "leaf_1"], "pos": Vector3(-4, 4.5, 2), "box": Vector3(14, 1, 2),
		"amount": 4, "life": 9.0, "dir": Vector3(1, -0.2, 0.4), "spread": 20.0, "speed": Vector2(0.6, 1.0),
		"gravity": Vector3(0, -0.15, 0), "fps": 6.0, "energy": 0.8, "turb": 1.0, "fade": true},
]

## Wind lean of each swaying prop, in texels, and whether it hangs from its top.
const SWAY := {"tuft_a": [3.0, false], "tuft_b": [3.0, false], "tuft_c": [3.0, false],
	"flowers_a": [2.0, false], "flowers_b": [2.0, false], "bush": [1.0, false], "gorse": [2.0, false],
	"weeds_wall": [2.0, false], "ivy": [2.0, true], "washing_line": [2.0, true]}
## The gardens either side of the lane: x spans, the planted depth, and what
## grows there. Clumps come from a fixed seed so the street never changes.
const GARDENS := [Vector2(-24.5, -9.4), Vector2(-4.6, 24.5)]
const GARDEN_Z := Vector2(4.6, 8.9)
const GARDEN_SEED := 11
const GARDEN_CLUMPS := 52
const CLUMP_KINDS := ["tuft_a", "tuft_b", "tuft_b", "tuft_c", "flowers_a", "flowers_b", "pebbles"]
## Hand-set beds of flowers by the garden wall, stones, and gorse kept back
## by the verge wall where it can't hide anyone on the street.
const BEDS := [Vector2(-14.4, 5.0), Vector2(-1.2, 5.1), Vector2(5.0, 5.0), Vector2(12.6, 5.1), Vector2(-20.2, 5.0)]
const STONES := [Vector3(-10.4, 0, 7.9), Vector3(3.6, 0, 6.9), Vector3(16.8, 0, 8.1)]
const GORSE := [Vector3(-19.6, 0, 8.6), Vector3(-10.45, 0, 8.7), Vector3(3.0, 0, 8.7), Vector3(13.2, 0, 8.6), Vector3(21.0, 0, 8.7)]
const BUSHES := [Vector3(-22.4, 0, 6.8), Vector3(-10.35, 0, 5.4), Vector3(4.2, 0, 7.4), Vector3(9.2, 0, 5.2), Vector3(17.8, 0, 6.6), Vector3(-0.6, 0, 8.2)]
## Lit windows and lamps the wet cobbles catch: x, z, energy, spread.
const STREET_GLINTS := [Vector4(15, -0.72, 1.6, 1.6), Vector4(-1.8, -1.1, 1.0, 1.2), Vector4(2.1, -1.1, 1.0, 1.2),
	Vector4(7.0, -1.1, 0.8, 1.1), Vector4(-9.8, -1.1, 0.8, 1.1), Vector4(-4.2, 3.6, 1.4, 1.3),
	Vector4(10.2, 3.6, 1.4, 1.3), Vector4(-12.6, 3.6, 1.4, 1.3)]
const ROAD_GLINTS := [Vector4(-3.2, 10.1, 1.5, 1.3), Vector4(11.5, 10.1, 1.5, 1.3)]

var b
var world: Node3D
var lights: Node3D


func build(builder, root: Node3D) -> void:
	b = builder
	world = b._add(root, Node3D.new(), "World")
	lights = b._add(root, Node3D.new(), "Lights")
	root.set_meta("walkable", AABB(Vector3(-20, -0.1, -2), Vector3(44, 0.4, 18)))
	var env: Environment = root.get_node("Environment").environment
	env.background_color = Color("#59627F")
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.ambient_light_color = Color("#A9B2CE")
	env.ambient_light_energy = 0.95
	env.glow_intensity = 0.5
	var rig := root.get_node("CameraRig") as CameraRig
	rig.pitch_deg = 31
	rig.distance = 25
	rig.fov = 25.0
	rig.look_ahead_z = -1.6
	rig.limits_x = Vector2(-14.5, 14.5)
	rig.limits_z = Vector2(-1.5, 12.0)
	var spawn := Vector3(0, 0, 0.6)
	root.get_node("Rook").position = spawn
	root.get_node("Wick").position = spawn + Vector3.LEFT
	b._add(root, Marker3D.new(), "Spawn").position = spawn
	b._build_moon(lights)
	var sun := lights.get_node("Moon") as DirectionalLight3D
	sun.light_color = Color("#C6CBE6")
	sun.light_energy = 0.8

	var cobbles: Material = b._block_mat("cobbles", 0.92, Color("#CFC8C4"))
	var grass: Material = b._block_mat("grass_v2", 0.95)
	var stone: Material = b._block_mat("stone_wall", 0.9, Color("#B8AFAA"))
	var wood: Material = b._block_mat("planks", 0.9, Color("#8F6B58"))
	var paint: Material = b._block_mat("plaster_wall", 0.8, Color("#3E6A66"))
	_box("Ground", Vector3(0, -0.2, 6), Vector3(64, 0.38, 26), grass, true)
	_box("Street", Vector3(0, -0.1, 1.5), Vector3(54, 0.22, 5), cobbles, true)
	_box("Lane", Vector3(-7, -0.1, 7), Vector3(4, 0.22, 6), cobbles, true)
	_box("Road", Vector3(0, -0.1, 12.6), Vector3(64, 0.22, 5.2), cobbles, true)

	# A dark stone gutter separates the wet kerb from the garden wall.
	var kerb: Material = b._block_mat("step_tread", 0.9, Color("#888996"))
	var drain: Material = b._block_mat("cobbles_wet", 0.6, Color("#858597"))
	for side in [[-25.0, -9.0], [-5.0, 25.0]]:
		var mid: float = (side[0] + side[1]) * 0.5
		var span: float = side[1] - side[0]
		_box("Gutter%d" % int(mid), Vector3(mid, 0, 3.42), Vector3(span, 0.03, 0.55), drain)
		for z in [3.08, 9.98]:
			_box("Kerb%d_%d" % [int(mid), int(z)], Vector3(mid, 0.01, z), Vector3(span, 0.04, 0.15), kerb)

	# Shops along the back of the street.
	_house("inn_front", 0.0, 10.0)
	for x in [-25.8, -21.8, -17.8, -13.8, -9.8, 7.0, 11.0, 15.0, 19.0, 23.0, 27.0]:
		_house("inn_side", x, 4.0)
	# The lane faces a recessed yard. Keep the far horizon out of the gap.
	_house("inn_side", -6.4, 4.0, -3.0)
	_box("Yard", Vector3(-6.4, 0, -2), Vector3(2.85, 0.035, 2.05), cobbles)
	_prop("fence", Vector3(-6.85, 0, -1.26))
	_prop("crates", Vector3(-5.62, 0, -1.55))
	_prop("washing_line", Vector3(-6.45, 2.1, -1.6))
	_prop("ivy", Vector3(3.4, 3.95, -1.02))
	_prop("ivy", Vector3(-13.3, 3.75, -1.02))
	_prop("weeds_wall", Vector3(-8.65, 0, -0.93))
	_prop("weeds_wall", Vector3(4.55, 0, -0.93))
	_shopfront("Alder", 15.0, Color("#9D493B"), true)
	_shopfront("Cafe", -17.8, Color("#427570"), false)
	_city_prop("Loaves", "city_bread", Vector3(13.72, 0.02, -0.59))
	for px in [-16.45, -1.3, 8.45, 17.48]:
		_city_prop("Pot%d" % int(px * 10), "city_daffodils", Vector3(px, 0.02, -0.68))
	# Painted fascia boards, each in its shop's own colour. Wick's "good
	# bakery" is twenty minutes away, so the near shop is a newsagent.
	_sign("Cafe", "sign_cafe", "CAFÉ", -17.8, Color("#4C847C"))
	_sign("Near", "sign_news", "NEWSAGENT", 7.0, Color("#4A5A92"))
	_sign("Good", "sign_alder", "ALDER'S BREAD", 15.0, Color("#A2483C"))
	_plaque("Home", "6", 1.35, 2.0)

	_wall("Back", Vector3(0, 1, -1.0), Vector3(44, 2, 0.2))
	_wall("West", Vector3(-19.2, 1, 6), Vector3(0.2, 2, 20))
	_wall("East", Vector3(18.2, 1, 6), Vector3(0.2, 2, 20))
	_wall("South", Vector3(0, 1, 15.1), Vector3(44, 2, 0.2))
	# Low garden walls either side of the lane.
	for part in [[-25.0, -9.0], [-5.0, 25.0]]:
		var mid: float = (part[0] + part[1]) * 0.5
		var span: float = part[1] - part[0]
		_box("Garden%d" % int(mid), Vector3(mid, 0.3, 4.1), Vector3(span, 0.6, 0.3), stone, true)
		_wall("GardenStop%d" % int(mid), Vector3(mid, 1, 6.6), Vector3(span, 2, 5.4))
		_box("Verge%d" % int(mid), Vector3(mid, 0.3, 9.3), Vector3(span, 0.6, 0.3), stone, true)
	for at in [Vector3(-12, 0, 6.4), Vector3(-15.5, 0, 7.6), Vector3(-2.5, 0, 6.2), Vector3(1.5, 0, 7.7), Vector3(6, 0, 6.5), Vector3(11, 0, 7.4), Vector3(15, 0, 6.2)]:
		_prop("bush", at)
	for at in LAMPS:
		_prop("lamp_post", at)
		_lamp(at + Vector3(0, 2.9, 0.2))

	# Layer the gardens without obscuring the turn, the bench or the slipper.
	for px in [-16.5, -11.7, -3.4, 0.25, 8.75, 13.4]:
		_prop("bush", Vector3(px, 0, 5.65))
	_plant_gardens()
	# The shelter. The advert is the only part you can't see through.
	for px in [2.9, 4.45, 6.35]:
		_box("Post%d" % int(px * 10), Vector3(px, 1.15, 10.75), Vector3(0.1, 2.3, 0.1), paint)
	_box("Roof", Vector3(4.6, 2.36, 11.05), Vector3(3.9, 0.12, 1.25), paint)
	_box("Bench", Vector3(3.65, 0.45, 10.95), Vector3(1.4, 0.1, 0.42), wood, true)
	for s in [-1, 1]:
		_box("BenchLeg%d" % s, Vector3(3.65 + s * 0.55, 0.2, 10.95), Vector3(0.1, 0.4, 0.36), wood)
	_box("Advert", Vector3(5.4, 1.28, 10.75), Vector3(1.8, 1.9, 0.08), b._block_mat("plaster_wall", 0.7, Color("#F7D39E")), true)
	_city_prop("Poster", "city_poster", Vector3(5.4, 0.77, 10.81))
	_label("AdvertText", "BY THE SEA", Vector3(5.4, 0.56, 10.82), Color("#2D3550"))
	_wall("ShelterStop", Vector3(2.8, 1, 10.1), Vector3(0.2, 2, 1.4))
	_prop("chapel_stop", Vector3(7.4, 0, 11.6))
	# His slipper, for anyone who gets down low enough.
	var slipper := WorldScale.sprite(load("res://art/world/props/city_slipper.png"))
	slipper.offset.y -= 8
	slipper.position = Vector3(5.0, 0, 10.5)
	b._add(world, slipper, "Slipper")
	_air(root)
	# The night has been damp. The cobbles catch the lamps and the lit windows.
	for id in ["Street", "Lane"]:
		b._wet_stone(world.get_node(id), PackedVector4Array(STREET_GLINTS))
	b._wet_stone(world.get_node("Road"), PackedVector4Array(ROAD_GLINTS))
	# A warm pool on the cobbles under each street lamp, as on the quay.
	b._night_pools(lights, "city_walk")


## Moths and dust at the lamps, steam from the laundry yard and the open
## bakery, mist along the gutter and a few leaves down the street.


func _air(root: Node3D) -> void:
	var air: Node3D = b._add(root, Node3D.new(), "Air")
	for at in LAMPS:
		var head: Vector3 = at + Vector3(0, 2.9, 0.2)
		var moths: Dictionary = HarbourLayout.LAMP_FX.moths.duplicate()
		moths.pos = head
		b._add(air, b._particles(moths), "Moths%d%d" % [int(at.x * 10), int(at.z)])
		var dust: Dictionary = HarbourLayout.LAMP_FX.dust.duplicate()
		dust.pos = head + Vector3(0, -1.4, 0.3)
		b._add(air, b._particles(dust), "Dust%d%d" % [int(at.x * 10), int(at.z)])
	for d in AIR:
		b._add(air, b._particles(d), d.name)


func _box(id: String, centre: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	b._box(world, id, centre - size / 2, centre + size / 2, mat, solid)


func _wall(id: String, at: Vector3, size: Vector3) -> void:
	var block := Node3D.new()
	block.position = at
	b._add(world, block, id)
	b._collider(block, size)


func _house(tex: String, x: float, width: float, front := -1.1) -> void:
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, 6)
	face.mesh = quad
	var mat := WorldScale.facade_material(b._tex("facades/" + tex), b._tex("facades/" + tex + "_glow"))
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission = Color("#FFA352")
	mat.emission_energy_multiplier = 0.8
	face.material_override = mat
	face.position = Vector3(x, 3, front)
	var id := "House%d" % int(x * 10)
	b._add(world, face, id)
	_box(id + "Body", Vector3(x, 3, front - 2.1), Vector3(width, 6, 4.1), b._block_mat("plaster_wall", 0.95, Color("#8C7A74")))
	var roof := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(4.8, 2.2, width + 0.2)
	roof.mesh = prism
	roof.rotation_degrees.y = 90
	roof.position = Vector3(x, 7.1, front - 2.0)
	roof.material_override = b._block_mat("slate_roof_v2", 0.85)
	b._add(world, roof, id + "Roof")


func _city_prop(id: String, key: String, at: Vector3) -> void:
	var art := WorldScale.sprite(b._tex("props/" + key))
	art.offset.y -= 8
	art.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	art.position = at
	b._add(world, art, id)


func _shopfront(id: String, x: float, tint: Color, open: bool) -> void:
	var canvas: Material = b._block_mat("plaster_wall", 0.95, tint)
	var trim: Material = b._block_mat("planks", 0.95, Color("#E8C491"))
	_box(id + "Canopy", Vector3(x, 2.56, -0.74), Vector3(3.74, 0.13, 0.69), canvas)
	_box(id + "Valance", Vector3(x, 2.44, -0.42), Vector3(3.74, 0.22, 0.07), canvas)
	_box(id + "Trim", Vector3(x, 2.34, -0.42), Vector3(3.74, 0.045, 0.09), trim)
	for side in [-1, 1]:
		_box(id + "Bracket" + str(side), Vector3(x + side * 1.72, 2.24, -0.96), Vector3(0.11, 0.64, 0.15), canvas)
	if open:
		var oven := FlickerLight.new()
		oven.position = Vector3(x, 1.32, -0.72)
		oven.light_color = Color("#FFB365")
		oven.light_energy = 1.6
		oven.base_energy = 1.6
		oven.flicker = 0.12
		oven.omni_range = 3.6
		oven.light_specular = 0.0
		b._add(lights, oven, "BakeryWindow")


## A shop's fascia: a painted board in a gilt moulding, lettered in gold
## with a dark shadow, at the world's own pixel size.
func _sign(id: String, icon: String, words: String, x: float, paint: Color, y := 3.05) -> void:
	# Mount the bracket on the right corner, clear of the lettering and awning.
	_city_prop(id + "HangingSign", icon, Vector3(x + 2.54, y - 0.54, -0.89))
	var wide := 0.5 + words.length() * 0.2
	var gilt: Material = b._block_mat("plaster_wall", 0.6, Color("#E0B463"))
	_box(id + "Moulding", Vector3(x, y, -1.01), Vector3(wide + 0.16, 0.6, 0.08), gilt)
	_box(id + "Board", Vector3(x, y, -0.99), Vector3(wide, 0.46, 0.08), b._block_mat("plaster_wall", 0.85, paint))
	_label(id + "Shadow", words, Vector3(x + 2.0 / 64.0, y - 2.0 / 64.0, -0.945), Color("#1C1418"))
	_label(id + "Sign", words, Vector3(x, y, -0.94), Color("#F2D592"))


## The enamel number on Rook's door.
func _plaque(id: String, words: String, x: float, y: float) -> void:
	_box(id + "Board", Vector3(x, y, -1.0), Vector3(0.36, 0.42, 0.06), b._block_mat("plaster_wall", 0.6, Color("#3A4C82")))
	_label(id + "Sign", words, Vector3(x, y, -0.965), Color("#ECE6D8"))


## Pixel lettering on a two-texel grid, hard edges: bold enough to read as
## painted letters from the street.
func _label(id: String, words: String, at: Vector3, tint: Color, points := 20) -> void:
	var text := Label3D.new()
	text.text = words
	text.font = load("res://ui/fonts/Jersey10-Regular.ttf")
	text.font_size = points
	text.pixel_size = 1.0 / WorldScale.TEXELS_PER_METRE
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	text.modulate = tint
	text.outline_size = 0
	text.position = at
	b._add(world, text, id)


func _prop(key: String, at: Vector3) -> void:
	var sprite := WorldScale.sprite(b._tex("props/" + key))
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if SWAY.has(key):
		var m: ShaderMaterial = b._sway_mat(sprite.texture, false, SWAY[key][0])
		if SWAY[key][1]:
			m = m.duplicate()
			m.set_shader_parameter("hang", true)
		sprite.material_override = m
	sprite.position = at
	b._add(world, sprite, "%s%d%d" % [key, int(at.x * 10), int(at.z)])


## Clumps of tufts, flowers and pebbles, beds by the wall, stones and gorse.
func _plant_gardens() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GARDEN_SEED
	var placed := 0
	while placed < GARDEN_CLUMPS:
		var span: Vector2 = GARDENS[rng.randi() % GARDENS.size()]
		var at := Vector3(rng.randf_range(span.x, span.y), 0, rng.randf_range(GARDEN_Z.x, GARDEN_Z.y))
		if LAMPS.any(func(l: Vector3) -> bool: return Vector2(l.x - at.x, l.z - at.z).length() < 0.8):
			continue
		placed += 1
		for i in rng.randi_range(1, 3):
			var off := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.2, 0.2))
			_prop(CLUMP_KINDS[rng.randi() % CLUMP_KINDS.size()], at + off)
	for bed in BEDS:
		for i in 9:
			var key := "flowers_a" if i % 2 == 0 else "flowers_b"
			_prop(key, Vector3(bed.x - 0.9 + (i % 5) * 0.42 + (0.2 if i >= 5 else 0.0), 0, bed.y + (0.34 if i >= 5 else 0.0)))
	for at in BUSHES:
		_prop("bush", at)
	for at in STONES:
		_prop("rock_small", at)
	for at in GORSE:
		_prop("gorse", at)


func _lamp(at: Vector3) -> void:
	var light := FlickerLight.new()
	light.light_color = Color("#FFB66C")
	light.light_energy = 1.8
	light.base_energy = 1.8
	light.flicker = 0.06
	light.omni_range = 5.0
	light.light_specular = 0.0
	light.position = at
	b._add(lights, light, "Lamp%d%d" % [int(at.x * 10), int(at.z)])
