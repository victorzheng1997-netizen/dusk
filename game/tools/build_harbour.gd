extends SceneTree
## Builds res://maps/harbour.tscn from the ASCII layout below.
## godot --headless --path game --import
## godot --headless --path game --script res://tools/build_harbour.gd
##
## Ground tiles come from Sol's harbour terrain atlas (16 px cells).
## Buildings and props are sprites cut from the props atlas, depth-sorted
## with the characters. The layout chars only decide the ground tile and
## whether a cell is solid.

const W := 40
const TERRAIN := "res://art/tiles/harbour_terrain.png"
const PROPS := "res://art/tiles/harbour_props.png"

const LAYOUT := [
	",#########,,,,,pppp,,,,,,,,,,,,,,r,,,,,,",
	",#########,,r,,pppp,,,,,,,######,r,,,,,,",
	",#########,,,,,pppp,,r,,,,######,r,,r,,,",
	",#########,,,,,pppp,,,,,,,######,r,,,,,,",
	",#########,,,,,pppp,,,,,,,######,r,,,,,,",
	",####D####,,,,,pppp,,,,,,,###D##,r,,,,,,",
	"bb.........bbbb........l........bb..uuu.",
	"........................................",
	".................................o......",
	"wwwwwwwwwwwwwwwwwwwPPwwwwwwwwwwwwwwwwssw",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~ss~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~NN~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~NN~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]

const SOLID := "#Drwb~lou"

# Props atlas: name -> [atlas cell rect, map cell of the top-left, below]
# "below" props draw under the characters (steps); the rest are y-sorted.
const PROP_LIST := [
	["Inn", Rect2i(0, 0, 9, 6), Vector2i(1, 0), false],
	["Cottage", Rect2i(9, 0, 6, 5), Vector2i(26, 1), false],
	["Crates", Rect2i(2, 6, 2, 2), Vector2i(0, 5), false],
	["Barrels", Rect2i(0, 6, 2, 2), Vector2i(11, 5), false],
	["Nets", Rect2i(4, 6, 2, 2), Vector2i(13, 5), false],
	["LampPostProp", Rect2i(6, 6, 1, 2), Vector2i(23, 5), false],
	["BarrelsGap", Rect2i(0, 6, 2, 2), Vector2i(32, 5), false],
	["Boat", Rect2i(7, 6, 3, 2), Vector2i(36, 5), false],
	["Steps", Rect2i(10, 6, 2, 2), Vector2i(37, 9), true],
]

const PLAYER_START := Vector2i(17, 7)

const NPCS := [
	["Tobias", "keeper", Vector2i(26, 8), Vector2i.DOWN, "", Color("#7d8a96")],
	["Lad", "lad", Vector2i(33, 7), Vector2i.LEFT, "lad_gone", Color("#8a4a3a")],
	["Gull", "gull", Vector2i(36, 7), Vector2i.LEFT, "gull_befriended", Color("#d8d4cc")],
]

# [id, label, cell, kind, requires, hidden_if, required, width]
const TRIGGERS := [
	["pier_end", "pier_end", Vector2i(19, 16), "examine", "", "", true, 2],
	["ada_door", "ada_door", Vector2i(29, 5), "examine", "", "", true, 1],
	["inn_door", "inn_door", Vector2i(5, 5), "examine", "", "", false, 1],
	["quay_steps", "quay_steps", Vector2i(37, 10), "step", "gull_befriended", "", true, 2],
]

# Lamp lights: [name, parent ("" = map, or an entity name), position, colour, energy, radius, flicker, mirror]
const LIGHTS := [
	["InnWindowWest", "", Vector2(56, 74), Color(1.0, 0.75, 0.4), 1.0, 0.8, 0.0, false],
	["InnWindowEast", "", Vector2(120, 74), Color(1.0, 0.75, 0.4), 1.0, 0.8, 0.0, false],
	["InnUpper", "", Vector2(88, 40), Color(1.0, 0.75, 0.4), 0.8, 0.9, 0.0, false],
	["InnDoor", "", Vector2(88, 96), Color(1.0, 0.72, 0.38), 1.1, 1.0, 0.0, false],
	["LampPost", "", Vector2(376, 84), Color(1.0, 0.76, 0.42), 1.25, 1.7, 0.04, false],
	["KeeperLantern", "Tobias", Vector2(6, -6), Color(1.0, 0.78, 0.45), 1.0, 1.1, 0.15, false],
	["WickFlame", "Wick", Vector2(-8, -10), Color(1.0, 0.62, 0.25), 0.5, 0.45, 0.25, true],
]
const REFLECTIONS := [56.0, 120.0, 376.0]


func _init() -> void:
	_build.call_deferred()


func _build() -> void:
	var root := Node2D.new()
	root.name = "Harbour"
	root.set_script(load("res://world/overworld.gd"))

	var ts := _tileset()
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	root.add_child(ground)
	var decor := TileMapLayer.new()
	decor.name = "Decor"
	decor.tile_set = ts
	root.add_child(decor)
	for y in LAYOUT.size():
		assert(LAYOUT[y].length() == W, "row %d is %d wide" % [y, LAYOUT[y].length()])
		for x in W:
			var c := Vector2i(x, y)
			ground.set_cell(c, _src_for(c), _ground_tile(c))
			if _ch(c) == "o":
				decor.set_cell(c, 1, Vector2i(7, 2))

	var below := Node2D.new()
	below.name = "BelowProps"
	root.add_child(below)
	var ents := Node2D.new()
	ents.name = "Entities"
	ents.y_sort_enabled = true
	root.add_child(ents)
	var props_tex: Texture2D = load(PROPS)
	for p in PROP_LIST:
		var s := Sprite2D.new()
		s.name = p[0]
		var at := AtlasTexture.new()
		at.atlas = props_tex
		var r: Rect2i = p[1]
		at.region = Rect2(r.position * 16, r.size * 16)
		s.texture = at
		s.centered = false
		var cell: Vector2i = p[2]
		s.position = Vector2(cell.x * 16, (cell.y + r.size.y) * 16)
		s.offset = Vector2(0, -r.size.y * 16)
		(below if p[3] else ents).add_child(s)
		if not p[3] and p[0] != "LampPostProp":
			# Base of the prop occludes lamplight (buildings: the wall band).
			var occ := LightOccluder2D.new()
			occ.name = "Occluder"
			var band := 24.0 if r.size.y >= 5 else 8.0
			var poly := OccluderPolygon2D.new()
			var w := r.size.x * 16.0
			poly.polygon = PackedVector2Array([Vector2(2, -band), Vector2(w - 2, -band), Vector2(w - 2, 0), Vector2(2, 0)])
			occ.occluder = poly
			s.add_child(occ)

	ents.add_child(_actor("Rook", "rook", Color("#8a6a4a"), Vector2i(10, 20)))
	ents.add_child(_actor("Wick", "wick", Color("#3a4466"), Vector2i(12, 10)))
	for n in NPCS:
		var small: bool = n[0] == "Gull"
		var npc := _actor(n[0], n[0].to_lower(), n[5], Vector2i(10, 10) if small else Vector2i(10, 20))
		npc.set_script(load("res://world/npc.gd"))
		npc.sprite_set = n[0].to_lower()
		npc.placeholder_color = n[5]
		npc.placeholder_size = Vector2i(10, 10) if small else Vector2i(10, 20)
		npc.dlg_label = n[1]
		npc.position = Actor.cell_to_pos(n[2])
		npc.start_facing = n[3]
		npc.hidden_if_flag = n[4]
		ents.add_child(npc)

	var trig := Node2D.new()
	trig.name = "Triggers"
	root.add_child(trig)
	for t in TRIGGERS:
		var m := Marker2D.new()
		m.set_script(load("res://world/trigger.gd"))
		m.name = t[0].to_pascal_case()
		m.trigger_id = t[0]
		m.dlg_label = t[1]
		m.position = Vector2(t[2] * 16) + Vector2(8, 8)
		m.kind = t[3]
		m.requires_flag = t[4]
		m.hidden_if_flag = t[5]
		m.required_for_slice = t[6]
		m.width = t[7]
		trig.add_child(m)

	var atmo: Node = load("res://world/atmosphere.tscn").instantiate()
	atmo.water_rect = Rect2i(0, 10, W, LAYOUT.size() - 10)
	atmo.reflections = PackedFloat32Array(REFLECTIONS)
	root.add_child(atmo)
	var lights := Node2D.new()
	lights.name = "Lights"
	root.add_child(lights)
	for l in LIGHTS:
		var light := PointLight2D.new()
		light.set_script(load("res://world/lamp_light.gd"))
		light.name = l[0]
		light.position = l[2]
		light.light_color = l[3]
		light.base_energy = l[4]
		light.radius = l[5]
		light.flicker = l[6]
		light.mirror_with_actor = l[7]
		light.cast_shadows = l[0] in ["LampPost", "KeeperLantern"]
		var parent: Node = lights if l[1] == "" else ents.get_node(l[1])
		parent.add_child(light)

	var start := Marker2D.new()
	start.name = "PlayerStart"
	start.position = Vector2(PLAYER_START * 16) + Vector2(8, 8)
	root.add_child(start)

	_own(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, "res://maps/harbour.tscn")
	print("harbour.tscn: ", error_string(err))
	root.free()
	quit(0 if err == OK else 1)


func _ch(c: Vector2i) -> String:
	if c.y < 0 or c.y >= LAYOUT.size() or c.x < 0 or c.x >= W:
		return ""
	return LAYOUT[c.y][c.x]


func _h(c: Vector2i, n: int) -> int:
	return absi(hash(c * 7919 + Vector2i(13, 101))) % n


## Source 0 holds the walkable/solid variants of each atlas tile, keyed by
## custom data; source 1 is the same atlas with every tile solid.
func _src_for(c: Vector2i) -> int:
	return 1 if SOLID.contains(_ch(c)) else 0


func _ground_tile(c: Vector2i) -> Vector2i:
	var ch := _ch(c)
	match ch:
		".", "b", "l", "u", "o":
			if _ch(c + Vector2i.DOWN) == "w" or _ch(c + Vector2i.DOWN) == "s":
				return Vector2i(4 + c.x % 2, 0)  # quay lip
			return Vector2i(_h(c, 4), 0)  # cobble A to D
		",", "#", "D":
			var k := _h(c, 10)
			if k < 2:
				return Vector2i(k, 3)  # dark grass
			return Vector2i(6 + k % 2, 1)  # grass
		"r":
			return Vector2i(2 + _h(c, 2), 3)
		"p":
			if _ch(c + Vector2i.LEFT) != "p":
				return Vector2i(5, 3)
			if _ch(c + Vector2i.RIGHT) != "p":
				return Vector2i(6, 3)
			return Vector2i(4 if _h(c, 2) == 0 else 7, 3)
		"w", "s":
			if ch == "s" and c.y > 9:
				return _water(c)
			return _wall(c)
		"P":
			return Vector2i(3 if _ch(c + Vector2i.LEFT) != "P" else 4, 2)
		"N":
			return Vector2i(5 if _ch(c + Vector2i.LEFT) != "N" else 6, 2)
		"~":
			return _water(c)
	return Vector2i(0, 0)


func _wall(c: Vector2i) -> Vector2i:
	# ring, chain, chain, ring ... with posts between
	match posmod(c.x, 9):
		1:
			return Vector2i(3, 4)  # ring, chain right
		2:
			return Vector2i(2, 1)  # chain left half
		3:
			return Vector2i(3, 1)  # chain right half
		4:
			return Vector2i(4, 4)  # ring, chain left
		6:
			return Vector2i(4, 1)  # face post
		7:
			return Vector2i(5, 1)  # wet face
	return Vector2i(0, 1)


func _water(c: Vector2i) -> Vector2i:
	if _ch(c + Vector2i.UP) == "w":
		return Vector2i(5 + c.x % 2, 5)  # waterline
	return Vector2i(0, [2, 4, 5, 6][posmod(c.y, 4)])


func _tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "solid")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var tex: Texture2D = load(TERRAIN)
	for solid in [false, true]:
		var src := TileSetAtlasSource.new()
		src.texture = tex
		src.texture_region_size = Vector2i(16, 16)
		ts.add_source(src, 1 if solid else 0)
		var animated := [Vector2i(0, 2), Vector2i(0, 4), Vector2i(0, 5), Vector2i(0, 6)]
		var skip := {}
		for a in animated:
			skip[a + Vector2i(1, 0)] = true
			skip[a + Vector2i(2, 0)] = true
		for y in 7:
			for x in 8:
				var at := Vector2i(x, y)
				if skip.has(at):
					continue
				if tex.get_image().get_region(Rect2i(at * 16, Vector2i(16, 16))).is_invisible():
					continue
				src.create_tile(at)
				src.get_tile_data(at, 0).set_custom_data("solid", solid)
				if animated.has(at):
					src.set_tile_animation_columns(at, 3)
					src.set_tile_animation_frames_count(at, 3)
					for f in 3:
						src.set_tile_animation_frame_duration(at, f, 0.45)
	return ts


func _actor(n: String, sprite_set: String, col: Color, size: Vector2i) -> Node2D:
	var a := Node2D.new()
	a.set_script(load("res://world/actor.gd"))
	a.name = n
	a.sprite_set = sprite_set
	a.placeholder_color = col
	a.placeholder_size = size
	return a


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)
