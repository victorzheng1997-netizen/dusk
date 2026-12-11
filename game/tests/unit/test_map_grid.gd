extends RefCounted

const ROWS := ["#####", "#..##", "#.#.#", "#...#", "#####"]


func test_solid_and_bounds():
	var g := MapGrid.from_rows(PackedStringArray(ROWS))
	T.eq(g.size, Vector2i(5, 5))
	T.ok(g.is_solid(Vector2i(0, 0)))
	T.ok(not g.is_solid(Vector2i(1, 1)))
	T.ok(g.is_solid(Vector2i(2, 2)))
	T.ok(g.is_solid(Vector2i(-1, 2)), "out of bounds is solid")
	T.ok(g.is_solid(Vector2i(5, 1)))
	T.ok(g.is_solid(Vector2i(1, 99)))


func test_can_enter_respects_occupied():
	var g := MapGrid.from_rows(PackedStringArray(ROWS))
	T.ok(g.can_enter(Vector2i(1, 1), {}))
	T.ok(not g.can_enter(Vector2i(1, 1), {Vector2i(1, 1): true}))
	T.ok(not g.can_enter(Vector2i(0, 1), {}))


func test_reachable_flood_fill():
	var g := MapGrid.from_rows(PackedStringArray(ROWS))
	var r := g.reachable_from(Vector2i(1, 1), {})
	T.eq(r.size(), 7)
	T.ok(r.has(Vector2i(3, 2)))
	var blocked := g.reachable_from(Vector2i(1, 1), {Vector2i(1, 3): true, Vector2i(1, 2): true})
	T.eq(blocked.size(), 2, "only (1,1) and (2,1)")
	T.eq(g.reachable_from(Vector2i(0, 0), {}).size(), 0, "solid start reaches nothing")


func test_from_tilemap():
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "solid")
	ts.set_custom_data_layer_type(0, TYPE_BOOL)
	var src := TileSetAtlasSource.new()
	var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)
	src.create_tile(Vector2i(0, 0))
	src.create_tile(Vector2i(1, 0))
	src.get_tile_data(Vector2i(1, 0), 0).set_custom_data("solid", true)
	var layer := TileMapLayer.new()
	layer.tile_set = ts
	for x in 3:
		layer.set_cell(Vector2i(x, 0), 0, Vector2i(0, 0))
		layer.set_cell(Vector2i(x, 1), 0, Vector2i(1, 0) if x == 1 else Vector2i(0, 0))
	var g := MapGrid.from_tilemap(layer)
	T.eq(g.size, Vector2i(3, 2))
	T.ok(not g.is_solid(Vector2i(0, 1)))
	T.ok(g.is_solid(Vector2i(1, 1)))
	layer.free()
