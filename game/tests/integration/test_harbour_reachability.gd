extends RefCounted
## Every story hotspot in the harbour can be reached on foot, and the lad
## really does gate the east quay until he's gone.

const BEHIND_LAD := ["gull", "quay_steps"]

var map: Node
var grid: MapGrid
var start: Vector2i


func _load() -> void:
	map = load("res://maps/harbour.tscn").instantiate()
	grid = MapGrid.from_tilemap(map.get_node("Ground"))
	var s: Node2D = map.get_node("PlayerStart")
	start = Vector2i((s.position / 16.0).floor())


func _npc_cell(n: Node2D) -> Vector2i:
	return Vector2i(floori(n.position.x / 16.0), floori((n.position.y - 1.0) / 16.0))


func _occupied(state: GameStateData) -> Dictionary:
	var occ := {}
	for n in map.get_node("Entities").get_children():
		if n is Npc and n.blocks and n.is_present(state):
			occ[_npc_cell(n)] = true
	return occ


func _hotspots() -> Dictionary:
	# id -> [kind, cells]
	var out := {}
	for t in map.get_node("Triggers").get_children():
		if t is Trigger and t.required_for_slice:
			out[t.trigger_id] = [t.kind, t.cells()]
	for n in map.get_node("Entities").get_children():
		if n is Npc:
			out[n.dlg_label] = ["examine", [_npc_cell(n)]]
	return out


func _reaches(reach: Dictionary, kind: String, cells: Array) -> bool:
	for c in cells:
		if kind == "step" and reach.has(c):
			return true
		if kind == "examine":
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if reach.has(c + d):
					return true
	return false


func test_start_cell_is_open():
	_load()
	T.ok(not grid.is_solid(start))
	map.free()


func test_hotspots_reachable_before_lad():
	_load()
	var s := GameStateData.new()
	var reach := grid.reachable_from(start, _occupied(s))
	var spots := _hotspots()
	for id in ["keeper", "pier_end", "ada_door", "lad"]:
		T.ok(spots.has(id), "hotspot %s exists" % id)
		T.ok(_reaches(reach, spots[id][0], spots[id][1]), "%s reachable" % id)
	for id in BEHIND_LAD:
		T.ok(not _reaches(reach, spots[id][0], spots[id][1]), "%s is gated by the lad" % id)
	map.free()


func test_east_quay_opens_when_lad_gone():
	_load()
	var s := GameStateData.new()
	s.set_flag("lad_gone")
	var reach := grid.reachable_from(start, _occupied(s))
	var spots := _hotspots()
	for id in BEHIND_LAD:
		T.ok(_reaches(reach, spots[id][0], spots[id][1]), "%s reachable with lad gone" % id)
	map.free()
