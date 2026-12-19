extends RefCounted
## Shared inn and cottage cutaway sets. The same builder, actors, materials and physics
## scale as the quay. Front walls end at the sill to leave the view open.

var b
var room: Node3D
var lights: Node3D
var spots := []
var timber: Material
var oak: Material
var wall: Material
var floor_mat: Material
var ink: Material
var brass: Material
## The lit glass of props/cottage_lamp.png (chimney and flame), in texels.
const LAMP_FLAME := Rect2(7, 8, 18, 14)


func _prepare(builder, root: Node3D, upstairs: bool, width: float, depth: float, spawn: Vector3) -> void:
	b = builder
	room = b._add(root, Node3D.new(), "World")
	lights = b._add(root, Node3D.new(), "Lights")
	timber = b._block_mat("planks", 0.95, Color("#966C55"))
	oak = b._block_mat("planks", 0.88, Color("#FAC388"))
	# Keep the same finishes upstairs. The city rooms retain their original set.
	match root.get_meta("map_id", ""):
		"cottage", "bedroom":
			wall = b._block_mat("whitewash", 0.99, Color("#D9D9E0"))
			floor_mat = b._block_mat("planks_quiet", 0.93, Color("#F2CFAB"))
		"inn", "inn_room":
			wall = b._block_mat("inn_panelling", 0.92)
			floor_mat = b._block_mat("planks_quiet", 0.93, Color("#D9AB8D"))
		"office":
			wall = b._block_mat("office_boards", 0.96, Color("#BCCEE0"))
			floor_mat = b._block_mat("planks_quiet", 0.93, Color("#D2C8C1"))
		_:
			wall = b._block_mat("plaster_wall", 0.99, Color("#E4C6A3"))
			floor_mat = b._block_mat("planks", 0.93, Color("#DBAD86"))
	ink = b._block_mat("planks", 0.97, Color("#443748"))
	brass = b._block_mat("plaster_wall", 0.78, Color("#F7B567"))
	var env: Environment = root.get_node("Environment").environment
	env.volumetric_fog_enabled = false
	env.fog_enabled = false
	env.background_color = Color("#100F1A")
	env.ambient_light_color = Color("#8990AE")
	env.ambient_light_energy = 0.89
	var rig := root.get_node("CameraRig") as CameraRig
	rig.pitch_deg = 33
	rig.distance = 20
	rig.fov = 20.0 if upstairs else 23.5
	rig.look_ahead_z = -1.25
	rig.limits_x = Vector2(-0.25, 0.25) if upstairs else Vector2(-0.75, 0.75)
	rig.limits_z = Vector2(-1.55, -0.96)
	root.get_node("Rook").position = spawn
	root.get_node("Wick").position = spawn + Vector3.LEFT
	root.get_node("Rook/Fill").light_energy = 1.55
	b._add(root, Marker3D.new(), "Spawn").position = spawn
	_shell(width, depth, spawn.x)


## Octopath rooms are dark between their lights. Drop the fill so the
## corners and the front fall away, push the fire and lamps so each throws
## its own pool, and darken the edges of the frame. Faces keep their own
## fills (Rook/Fill and the rooms' character lights), so people stay
## readable in the dark. Lights named in keep (windows, a door) are left alone.
static func pools_of_light(root: Node3D, keep := []) -> void:
	var env: Environment = root.get_node("Environment").environment
	env.ambient_light_color = Color("#6E7CA8")
	env.ambient_light_energy = 0.42
	for light in root.get_node("Lights").get_children():
		if not light is FlickerLight or light.name in keep:
			continue
		var fl := light as FlickerLight
		if fl.name == "Firelight":
			fl.base_energy = 5.2
			fl.omni_range = 8.6
		else:
			# Brighter but quicker to fall off: a pool on the table, not a wash.
			# Capped, or a lamp close to a cabinet burns a white patch on it.
			fl.base_energy = minf(fl.base_energy * 1.6, 4.5)
			fl.omni_attenuation = 1.7
		fl.light_energy = fl.base_energy
	# Everyone away from Rook's own fill: a soft key from the lamps' side,
	# on characters only, so faces don't sink with the room.
	var room_lights := root.get_node("Lights")
	if not room_lights.has_node("BarFill"):
		var fill := DirectionalLight3D.new()
		fill.name = "CharFill"
		fill.rotation_degrees = Vector3(-24, -12, 0)
		fill.light_color = Color("#FFDABB")
		fill.light_energy = 0.55
		fill.light_specular = 0
		fill.light_cull_mask = Walker.CHAR_LAYER
		room_lights.add_child(fill)
		fill.owner = root
	var grade := root.get_node("Grade/Rect").material as ShaderMaterial
	grade.set_shader_parameter("vignette", 0.42)
	grade.set_shader_parameter("vignette_soft", 0.55)


func _box(id: String, centre: Vector3, size: Vector3, mat: Material, solid := false) -> void:
	b._box(room, id, centre - size * 0.5, centre + size * 0.5, mat, solid)


func _solid(id: String, at: Vector3, size: Vector3) -> void:
	var block := Node3D.new()
	block.position = at
	b._add(room, block, id)
	b._collider(block, size)


func _spot(id: String, x: float, z: float, width: float, depth := 0.5) -> void:
	spots.append({"name": id.to_pascal_case(), "id": id, "label": id,
		"kind": "examine", "pos": Vector3(x, 0, z), "size": Vector3(width, 1.8, depth)})


func _prop(id: String, key: String, x: float, y: float, z: float) -> void:
	var tex: Texture2D = b._tex("props/cottage_" + key)
	var sprite := WorldScale.sprite(tex)
	sprite.position = Vector3(x, y, z)
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if key in ["lamp", "window"]:
		sprite.shaded = false
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate = Color(1.45, 1.22, 1.02) if key == "lamp" else Color(0.9, 1.03, 1.25)
	b._add(room, sprite, id)
	if key in ["note", "photo", "kettle", "books", "boots", "basket"]:
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _furnishing(id: String, key: String, at: Vector3) -> Sprite3D:
	var piece := WorldScale.sprite(b._tex("props/" + key))
	piece.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	piece.position = at
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._add(room, piece, id)
	return piece


func _cloth(key: String, x: float, z: float, fabric := "") -> void:
	var tex: Texture2D = b._tex("props/" + (fabric if fabric != "" else "cottage_" + key))
	var runner: MeshInstance3D = b._flat_quad(tex)
	runner.position = Vector3(x, 0.011, z)
	runner.material_override = WorldScale.facade_material(tex)
	b._add(room, runner, key.capitalize())


func _lamp(id: String, x: float, y: float, z: float, energy := 3.0, fixture := "lamp") -> void:
	var flame := LAMP_FLAME
	var source := Vector3(x, y + 0.42, z + 0.19)
	if fixture == "lamp":
		_prop(id, "lamp", x, y, z)
	else:
		var fitting := _furnishing(id, fixture, Vector3(x, y, z))
		fitting.shaded = false
		flame = Rect2(19, 2, 9, 11) if fixture == "sconce" else Rect2(7, 52, 26, 22)
		var centre := flame.get_center()
		source.x += WorldScale.px(centre.x - fitting.texture.get_width() / 2.0)
		source.y = y + WorldScale.px(fitting.texture.get_height() - centre.y)
	# Flames drawn over-bright so the glow pass puts a halo on them.
	b._add_glass(room.get_node(id), flame)
	var glass := room.get_node(id + "/Glass") as Sprite3D
	(glass.material_override as ShaderMaterial).set_shader_parameter("self_glow", 1.75)
	glass.set_script(preload("res://world/lamp_glass.gd"))
	glass.set("light_path", NodePath("../../../Lights/" + id))
	var light := FlickerLight.new()
	light.light_color = Color("#FFB368")
	light.position = source
	light.light_energy = energy * 0.58 if fixture == "lamp" else energy
	light.base_energy = light.light_energy
	light.flicker = 0.065
	light.omni_range = 5.2
	light.omni_attenuation = 0.85
	light.light_specular = 0.0
	light.shadow_enabled = id in ["DeskLight", "BedLight"]
	light.shadow_bias = 0.05
	b._add(lights, light, id)


## What each window looks out on, so no two in a room match. "sea" keeps
## the painted moonlit sea, "sea_mirrored" flips it; the rest swap the painted view for backdrop
## art at true pixel size (shaders/window_view.gdshader). sky_at and
## roofs_at are the texels shown at the top-left of the glass.
const VIEWS := {
	"sea": {},
	# The same sea from the other side of the bay: lighthouse right, moon left.
	"sea_mirrored": {"mirror": true},
	# From the hill: the town's roofs below and the sea horizon behind.
	"horizon": {"sky": "sky_a", "sky_at": Vector2(420, 690), "roofs_at": Vector2(180, 50)},
	"clouds": {"sky": "sky_b", "sky_at": Vector2(1100, 300)},
	"high_cloud": {"sky": "sky_b", "sky_at": Vector2(2410, 250)},
	"roofs": {"sky": "sky_a", "sky_at": Vector2(900, 300), "roofs_at": Vector2(418, 96)},
	"roofs_cloud": {"sky": "sky_b", "sky_at": Vector2(620, 220), "roofs_at": Vector2(266, 74)},
}


func _window(id: String, x: float, back: float, view := "sea") -> void:
	_prop(id, "window", x, 0.99, back + 0.11)
	var look: Dictionary = VIEWS[view]
	if look.get("mirror", false):
		(room.get_node(id) as Sprite3D).flip_h = true
	elif not look.is_empty():
		var pane := room.get_node(id) as Sprite3D
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/shaders/window_view.gdshader")
		mat.set_shader_parameter("tex", pane.texture)
		mat.set_shader_parameter("sky", load("res://art/world/backdrops/%s.png" % look.sky))
		mat.set_shader_parameter("sky_at", look.sky_at)
		if look.has("roofs_at"):
			mat.set_shader_parameter("roofs", load("res://art/world/backdrops/hill_roofs.png"))
			mat.set_shader_parameter("roofs_at", look.roofs_at)
			mat.set_shader_parameter("use_roofs", true)
		pane.material_override = mat
	_box(id + "Sill", Vector3(x, 0.94, back + 0.16), Vector3(1.94, 0.1, 0.33), oak)
	var light := OmniLight3D.new()
	light.light_color = Color("#82B3FD")
	light.light_energy = 3.15
	light.omni_range = 4.6
	light.position = Vector3(x, 1.91, back + 0.62)
	light.light_specular = 0.0
	b._add(lights, light, id)


## The roofs across the street, seen through a window: a sprite cropped to
## the opening at true pixel size, just in front of the pane, shaded from the
## pane's colour every frame (WindowView). crop is the texel rectangle of
## backdrops/hill_roofs.png to show.
func _view_through(pane_front: Vector3, crop: Rect2) -> void:
	var view := WindowView.new()
	view.pane_path = NodePath("../Pane")
	b._add(room, view, "View")
	var roofs := WorldScale.sprite(load("res://art/world/backdrops/hill_roofs.png"))
	roofs.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	roofs.shaded = false
	roofs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roofs.region_enabled = true
	roofs.region_rect = crop
	roofs.offset = Vector2.ZERO
	roofs.position = pane_front + Vector3(0, 0, 0.005)
	b._add(view, roofs, "Roofs")


func _shell(w: float, d: float, door: float) -> void:
	room.get_parent().set_meta("walkable", AABB(Vector3(-w, -0.05, -d), Vector3(2*w, 0.25, 2*d)))
	_box("Floor", Vector3(0, -0.15, 0), Vector3(2*w, 0.30, 2*d), floor_mat, true)
	_box("Plaster", Vector3(0, 1.7, -d-0.12), Vector3(2*w, 3.4, 0.24), wall, true)
	_box("Panels", Vector3(0, 0.45, -d+0.03), Vector3(2*w, 0.90, 0.07), timber)
	_box("Rail", Vector3(0, 0.89, -d+0.08), Vector3(2*w, 0.11, 0.12), oak)
	_box("Skirt", Vector3(0, 0.11, -d+0.08), Vector3(2*w, 0.22, 0.12), timber)
	_box("Header", Vector3(0, 3.32, -d), Vector3(2*w+0.6, 0.27, 0.57), timber)
	_box("Cap", Vector3(0, 3.54, -d), Vector3(2*w+0.66, 0.18, 0.6), ink)
	for i in range(-2, 3):
		_box("Upright%d" % i, Vector3(i * w * 0.5, 1.6, -d+0.065), Vector3(0.17, 3.2, 0.19), timber)
	_solid("Front", Vector3(0, 1, d+0.1), Vector3(2*w, 2, 0.2))
	for s in [-1, 1]:
		_box("Return%d" % s, Vector3(s*(w+0.13), 1.65, 0), Vector3(0.26, 3.3, 2*d+0.44), wall, true)
		_box("Beam%d" % s, Vector3(s*(w+0.1), 3.38, 0), Vector3(0.43, 0.3, 2*d+0.5), timber)
		# One solid corner post from under the floor to the beam's top. It covers
		# the ends of the side wall, the beam and the floor, so a low or wide
		# cutscene shot sees one clean edge instead of loose slabs.
		_box("Post%d" % s, Vector3(s*(w+0.07), 1.62, d+0.02), Vector3(0.52, 3.94, 0.5), ink)
		var span: float = w-1-s*door
		_box("Cut%d" % s, Vector3(door+s*(1+span*0.5), 0.11, d), Vector3(span, 0.22, 0.22), timber)


func _table(id: String, x: float, z: float, width: float, depth: float, drawer := false) -> void:
	_box(id, Vector3(x, 0.77, z), Vector3(width, 0.12, depth), oak)
	_box(id+"Apron", Vector3(x, 0.62, z), Vector3(width-0.16, 0.18, depth-0.14), timber)
	for side in [-1, 1]:
		for end in [-1, 1]:
			_box(id+"Leg%d%d" % [side,end], Vector3(x+side*(width*0.5-0.15), 0.31, z+end*(depth*0.5-0.14)), Vector3(0.13, 0.62, 0.13), timber)
	if drawer:
		_box(id+"Drawer", Vector3(x, 0.58, z+depth*0.5+0.07), Vector3(width-0.65, 0.24, 0.32), oak)
		_box(id+"Pull", Vector3(x, 0.58, z+depth*0.5+0.25), Vector3(0.21, 0.07, 0.06), brass)
	_solid(id+"Body", Vector3(x, 0.41, z), Vector3(width, 0.82, depth))


func _stairs(x: float, label: String) -> void:
	# Steep enclosed flight up to the landing. Interact at the bottom tread.
	_box("Stairwell", Vector3(x+0.01, 1.59, -3.39), Vector3(2.52, 3.18, 0.14), ink)
	for i in 11:
		_box("Riser%d" % i, Vector3(x, 0.115*(i+1), 0.25-0.32*i), Vector3(2, 0.23*(i+1), 0.32), timber)
		_box("Tread%d" % i, Vector3(x, 0.23*(i+1), 0.28-0.32*i), Vector3(2.07, 0.065, 0.34), oak)
	_solid("Flight", Vector3(x+0.36, 1.4, -1.57), Vector3(2.87, 2.8, 4.02))
	for s in [-1, 1]:
		for i in range(0, 11, 2):
			_box("Spindle%d%d" % [s,i], Vector3(x+s*1.02, 0.68+0.23*i, 0.25-0.32*i), Vector3(0.13, 0.91, 0.13), timber)
		var rail: MeshInstance3D = b._box(room, "Bannister%d" % s, Vector3(x-0.08+s*1.02, 2.2, -3.44), Vector3(x+0.08+s*1.02, 2.36, 0.74), oak, false)
		rail.rotation.x = atan2(0.23, 0.32)
	_box("Newel", Vector3(x+1.07, 0.6, 0.25), Vector3(0.26, 1.2, 0.26), timber)
	_box("NewelCap", Vector3(x+1.07, 1.22, 0.25), Vector3(0.48, 0.10, 0.48), oak)
	_lamp("StairLight", x+1.07, 1.27, 0.25, 2.0)
	_spot(label, x, 0.35, 2.12)
