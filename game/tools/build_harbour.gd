extends SceneTree
## Builds res://maps/harbour.tscn from HarbourLayout.
## godot --headless --path game --import && godot --headless --path game --script res://tools/build_harbour.gd

const OUT := "res://maps/harbour.tscn"
const ART := "res://art/world/"

var _root: Node3D
var _materials := {}


func _init() -> void:
	_root = Node3D.new()
	_root.name = "Harbour"
	var world := _add(_root, Node3D.new(), "World")
	_build_blocks(world)
	_build_slopes(world)
	_build_steps(world)
	_build_posts(world)
	_build_roofs(world)
	_build_facades(world)
	_build_water(world)
	_build_walls(world)
	_build_props(_add(_root, Node3D.new(), "Props"))
	_build_lights(_add(_root, Node3D.new(), "Lights"))
	_build_environment()
	_build_fog(_add(_root, Node3D.new(), "Fog"))
	var spawn := _add(_root, Marker3D.new(), "Spawn")
	spawn.position = HarbourLayout.SPAWN
	_extend(_root)
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		DirAccess.make_dir_recursive_absolute("res://maps")
		err = ResourceSaver.save(packed, OUT)
	print("harbour.tscn: ", "OK" if err == OK else error_string(err))
	_root.free()
	quit(0 if err == OK else 1)


## The cast and the camera.
func _extend(r: Node3D) -> void:
	var rook := Walker.new()
	rook.frames_dir = "res://art/world/chars/rook"
	rook.foot_inset_px = 4
	rook.position = HarbourLayout.SPAWN
	_add(r, rook, "Rook")
	_capsule(rook, 0.3, 1.6)
	var wick := Follower.new()
	wick.frames_dir = "res://art/world/chars/wick"
	wick.foot_inset_px = 4
	wick.position = HarbourLayout.SPAWN + Vector3(-1, 0, 0)
	_add(r, wick, "Wick")
	wick.target_path = wick.get_path_to(rook)
	_capsule(wick, 0.25, 0.8)
	# Characters sit on layer 2 and only collide with the world (layer 1),
	# so Wick never shoves Rook.
	for c in [rook, wick]:
		c.collision_layer = 2
		c.collision_mask = 1
	var flame := FlickerLight.new()
	flame.light_color = Color("#EEA964")
	flame.base_energy = 0.6
	flame.light_energy = 0.6
	flame.omni_range = 2.5
	flame.flicker = 0.25
	flame.shadow_enabled = false
	flame.position = Vector3(0, 0.6, 0)
	_add(wick, flame, "Flame")
	var rig := CameraRig.new()
	_add(r, rig, "CameraRig")
	rig.target_path = rig.get_path_to(rook)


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


func _block_mat(tex_name: String, rough: float) -> StandardMaterial3D:
	var key := "%s/%s" % [tex_name, rough]
	if not _materials.has(key):
		_materials[key] = WorldScale.block_material(_tex("textures/" + tex_name), rough)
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


func _build_slopes(world: Node) -> void:
	for sl in HarbourLayout.SLOPES:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = _slab_size(sl.x, sl.z_from, sl.z_to, sl.y_from, sl.y_to)
		mi.mesh = mesh
		mi.material_override = _block_mat(sl.tex, 0.9)
		mi.transform = _tilted(sl.x, sl.z_from, sl.z_to, sl.y_from, sl.y_to)
		_add(world, mi, sl.name)
		_collider(mi, mesh.size)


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


func _build_steps(world: Node) -> void:
	var i := 0
	for f in HarbourLayout.STEPS:
		var n: int = f.count
		for k in n:
			var z0: float = lerpf(f.z_from, f.z_to, float(k) / n)
			var z1: float = lerpf(f.z_from, f.z_to, float(k + 1) / n)
			var top: float = lerpf(f.y_from, f.y_to, float(k + 1) / n)
			_box(world, "Steps%d" % i, Vector3(f.x.x, 0, z1), Vector3(f.x.y, top, z0), _block_mat("steps", 0.85), false)
			i += 1
		# Characters have no step-up, so each flight walks as one smooth ramp.
		_ramp(world, "StepsRamp%d" % i, f.x, f.z_from, f.z_to, f.y_from, f.y_to)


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
		mi.material_override = _block_mat("slate_roof", 0.7)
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
		mi.material_override = WorldScale.facade_material(tex, glow)
		mi.position = Vector3(f.centre.x, size.y / 2.0, f.centre.y)
		mi.rotation = Vector3(0, Vector3.BACK.signed_angle_to(f.facing, Vector3.UP), 0)
		_add(world, mi, f.name)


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
	mi.material_override = m
	mi.position = Vector3(0, -1.6, 16.3)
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
		_add(props, s, p.name)
		if HarbourLayout.PROP_GLOWS.has(p.tex):
			# A lamp's own post would block its light, so lit props cast no shadow.
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add_glass(s, HarbourLayout.PROP_GLOWS[p.tex])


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
	g.modulate = Color(2.2, 1.9, 1.5)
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
		fl.flicker = l.flicker
		fl.light_volumetric_fog_energy = 1.5
		_add(lights, fl, l.name)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#1B1E2F")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#5F7880")
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.8
	e.glow_bloom = 0.1
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.012
	e.volumetric_fog_albedo = Color("#5F7880")
	e.volumetric_fog_anisotropy = 0.3
	e.volumetric_fog_length = 48.0
	e.fog_enabled = true
	e.fog_light_color = Color("#262C3C")
	e.fog_density = 0.012
	e.fog_sky_affect = 1.0
	e.ssr_enabled = true
	e.ssr_max_steps = 48
	we.environment = e
	_add(_root, we, "Environment")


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
