extends SceneTree
## Builds res://maps/harbour.tscn from the ASCII layout below.
## godot --headless --path game --script res://tools/build_harbour.gd
##
## Placeholder tiles for now. Task A6 swaps TILES for Sol's harbour atlas.

const W := 40
const LAYOUT := [
	",##########,,,,pppp,,,,,,,,,,,,,,r,,,,,,",
	",##########,r,,pppp,,,,,,#######,r,,,,,,",
	",##########,,,,pppp,r,,,,#######,r,,r,,,",
	",##########,,,,pppp,,,,,,#######,r,,,,,,",
	",##########,,,,pppp,,,,,,#######,r,,,,,,",
	",####D#####,,,,pppp,,,,,,###D###,r,,,,,,",
	"bb.........bb..........l.........b..buu.",
	"........................................",
	".................................b......",
	"wwwwwwwwwwwwwwwwwwwPPwwwwwwwwwwwwwwwwsww",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~s~~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~s~~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~PP~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~NN~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~NN~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]

# char: [atlas x, solid, colour]
const TILES := {
	".": [0, false, Color("#5d5a6b")],  # cobble
	",": [1, false, Color("#3c4a3a")],  # grass verge
	"p": [2, false, Color("#6b6676")],  # slope path
	"P": [3, false, Color("#5a4636")],  # old pier planks
	"N": [4, false, Color("#b08d62")],  # new pale planks
	"s": [5, false, Color("#4d5446")],  # quay steps
	"#": [6, true, Color("#3a3440")],   # building
	"D": [7, true, Color("#6e4a2e")],   # door
	"r": [8, true, Color("#2a2a33")],   # rock / fence
	"w": [9, true, Color("#3b3946")],   # quay wall
	"~": [10, true, Color("#141a26")],  # sea
	"b": [11, true, Color("#7a5a3a")],  # barrels, crates
	"l": [12, true, Color("#c9933e")],  # lamp post
	"u": [13, true, Color("#4b3f3a")],  # upturned boat
}

const PLAYER_START := Vector2i(17, 7)

# [node name, script, props]
const NPCS := [
	["Tobias", "keeper", Vector2i(26, 8), Vector2i.DOWN, "", Color("#7d8a96")],
	["Lad", "lad", Vector2i(33, 7), Vector2i.LEFT, "lad_gone", Color("#8a4a3a")],
	["Gull", "gull", Vector2i(36, 7), Vector2i.LEFT, "gull_befriended", Color("#d8d4cc")],
]

# [id, label, cell, kind, requires, hidden_if, required, width]
const TRIGGERS := [
	["pier_end", "pier_end", Vector2i(19, 16), "examine", "", "", true, 2],
	["ada_door", "ada_door", Vector2i(28, 5), "examine", "", "", true, 1],
	["inn_door", "inn_door", Vector2i(5, 5), "examine", "", "", false, 1],
	["quay_steps", "quay_steps", Vector2i(37, 11), "step", "gull_befriended", "", true, 1],
]


func _init() -> void:
	_build.call_deferred()


func _build() -> void:
	var root := Node2D.new()
	root.name = "Harbour"
	root.set_script(load("res://world/overworld.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = _tileset()
	root.add_child(ground)
	for y in LAYOUT.size():
		assert(LAYOUT[y].length() == W, "row %d is %d wide" % [y, LAYOUT[y].length()])
		for x in W:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(TILES[LAYOUT[y][x]][0], 0))

	var ents := Node2D.new()
	ents.name = "Entities"
	ents.y_sort_enabled = true
	root.add_child(ents)
	ents.add_child(_actor("Rook", "rook", Color("#8a6a4a"), Vector2i(10, 20)))
	ents.add_child(_actor("Wick", "wick", Color("#3a4466"), Vector2i(12, 10)))
	for n in NPCS:
		var npc := _actor(n[0], n[0].to_lower(), n[5], Vector2i(10, 20) if n[0] != "Gull" else Vector2i(10, 10))
		npc.set_script(load("res://world/npc.gd"))
		npc.sprite_set = n[0].to_lower()
		npc.placeholder_color = n[5]
		npc.placeholder_size = Vector2i(10, 20) if n[0] != "Gull" else Vector2i(10, 10)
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


func _actor(n: String, sprite_set: String, col: Color, size: Vector2i) -> Node2D:
	var a := Node2D.new()
	a.set_script(load("res://world/actor.gd"))
	a.name = n
	a.sprite_set = sprite_set
	a.placeholder_color = col
	a.placeholder_size = size
	return a


func _tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "solid")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var img := Image.create(16 * TILES.size(), 16, false, Image.FORMAT_RGBA8)
	for ch in TILES:
		var t: Array = TILES[ch]
		var c: Color = t[2]
		img.fill_rect(Rect2i(t[0] * 16, 0, 16, 16), c)
		# a little texture so movement reads against flat colour
		for i in 6:
			img.set_pixel(t[0] * 16 + (i * 7) % 16, (i * 5 + 3) % 16, c.lightened(0.12))
			img.set_pixel(t[0] * 16 + (i * 11 + 4) % 16, (i * 3 + 9) % 16, c.darkened(0.15))
	img.save_png("res://art/placeholder/harbour_placeholder.png")
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)
	for ch in TILES:
		var t: Array = TILES[ch]
		src.create_tile(Vector2i(t[0], 0))
		src.get_tile_data(Vector2i(t[0], 0), 0).set_custom_data("solid", t[1])
	return ts


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own(c, owner_node)
