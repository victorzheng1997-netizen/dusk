class_name MapGrid
extends RefCounted
## Walkability for a map. Out-of-bounds cells count as solid.

var size := Vector2i.ZERO
var _solid := PackedByteArray()
var origin := Vector2i.ZERO  # tilemap cell that maps to grid (0, 0)


static func from_rows(rows: PackedStringArray) -> MapGrid:
	var g := MapGrid.new()
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	g.size = Vector2i(w, rows.size())
	g._solid.resize(w * rows.size())
	for y in rows.size():
		for x in w:
			g._solid[y * w + x] = 1 if x >= rows[y].length() or rows[y][x] == "#" else 0
	return g


## Uses the tile custom data "solid": bool. Empty cells are solid.
static func from_tilemap(layer: TileMapLayer) -> MapGrid:
	var g := MapGrid.new()
	var rect := layer.get_used_rect()
	g.origin = rect.position
	g.size = rect.size
	g._solid.resize(rect.size.x * rect.size.y)
	for y in rect.size.y:
		for x in rect.size.x:
			var td := layer.get_cell_tile_data(rect.position + Vector2i(x, y))
			var solid: bool = td == null or td.get_custom_data("solid") == true
			g._solid[y * rect.size.x + x] = 1 if solid else 0
	return g


func is_solid(c: Vector2i) -> bool:
	var p := c - origin
	if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
		return true
	return _solid[p.y * size.x + p.x] == 1


func can_enter(c: Vector2i, occupied: Dictionary) -> bool:
	return not is_solid(c) and not occupied.has(c)


func reachable_from(start: Vector2i, occupied: Dictionary) -> Dictionary:
	var seen := {}
	if not can_enter(start, {}):
		return seen
	var queue: Array[Vector2i] = [start]
	seen[start] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if not seen.has(n) and can_enter(n, occupied):
				seen[n] = true
				queue.append(n)
	return seen
