extends RefCounted
## Every person and hotspot can be walked to, the lad really does shut the
## east quay until he's gone, and no corner traps Rook or their save.

const HARBOUR := "res://maps/harbour.tscn"
const Nav := preload("res://tests/harbour_nav.gd")
const BEHIND_LAD := ["gull", "quay_steps", "marsh_path"]

var _old_state: GameStateData


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _spawn(flags := []) -> Harbour:
	_old_state = Game.state
	Game.new_game()
	for f in flags:
		Game.state.set_flag(f)
	var h: Harbour = load(HARBOUR).instantiate()
	h.run_dialogue = false
	_tree().root.add_child(h)
	for i in 2:
		await _tree().physics_frame
	return h


func _done(h: Harbour) -> void:
	h.free()
	Game.state = _old_state


## id -> node, for everyone and everything the story needs, plus extras.
func _hotspots(h: Harbour) -> Dictionary:
	var out := {}
	for n in h.npcs():
		if n.is_present(Game.state):
			out[n.dlg_label] = n
	for t in h.triggers():
		out[t.trigger_id] = t
	return out


func test_first_half_is_open_and_the_rest_is_gated():
	var h := await _spawn()
	var spots := _hotspots(h)
	var sure := Nav.new(h, HarbourLayout.SPAWN)
	for id in spots:
		if not BEHIND_LAD.has(id):
			T.ok(not sure.spots_for(spots[id]).is_empty(), "%s reachable" % id)
	# The stairs lead up to the sky view.
	for level in HarbourLayout.STEPS:
		T.ok(sure.ground.values().any(func(y): return absf(y - level.y_to) < 0.02), "terrace at %.0f m reachable" % level.y_to)
	for id in ["keeper", "pier_end", "ada_door", "lad", "gull", "quay_steps"]:
		T.ok(spots.has(id), "%s exists" % id)
	var thin := Nav.new(h, HarbourLayout.SPAWN, Nav.SLIM)
	T.ok(thin.ground.size() > sure.ground.size(), "the slim flood is the larger one")
	for id in BEHIND_LAD:
		T.ok(thin.spots_for(spots[id]).is_empty(), "%s is gated by the lad" % id)
	var east := thin.ground.keys().filter(func(c): return c.x * Nav.STEP > 17.0)
	T.eq(east.size(), 0, "no way round him, by the hill or the water's edge")
	_done(h)


func test_everything_opens_when_the_lad_has_gone():
	var h := await _spawn(["lad_gone"])
	var nav := Nav.new(h, HarbourLayout.SPAWN)
	var spots := _hotspots(h)
	T.ok(not spots.has("lad"))
	for id in spots:
		T.ok(not nav.spots_for(spots[id]).is_empty(), "%s reachable" % id)
	_done(h)


func test_steps_stay_reachable_once_gull_has_joined():
	var h := await _spawn(["lad_gone", "gull_befriended"])
	var nav := Nav.new(h, HarbourLayout.SPAWN)
	T.ok(not nav.spots_for(_hotspots(h)["quay_steps"]).is_empty())
	_done(h)


## Rook can walk off a terrace. Wherever they land, the stairs must be
## reachable again, and Continue must accept anywhere the player can be,
## whether or not the lad is there.
func test_no_corner_traps_rook_or_their_save():
	for flags in [[], ["lad_gone", "gull_befriended"]]:
		var h := await _spawn(flags)
		var nav := Nav.new(h, HarbourLayout.SPAWN)
		T.ok(nav.ground.size() > 5000, "flood covers the harbour: %d" % nav.ground.size())
		var stuck := nav.pockets()
		T.ok(stuck.is_empty(), "flags %s: %d cells with no way back, e.g. %s" % [flags, stuck.size(),
			nav.point(stuck[0]) if stuck else ""])
		var space := h.get_world_3d().direct_space_state
		var refused := []
		var moved := []
		for cell in nav.ground:
			var p := nav.point(cell)
			var at := h._footing(h.rook, p)
			if not at.is_finite():
				refused.append(p)
			elif at.distance_to(p) > 0.06:
				# Half off a ledge Rook slides down anyway. On a floor they stay put.
				var under := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.1, 1)
				if not space.intersect_ray(under).is_empty():
					moved.append(p)
		T.ok(refused.is_empty(), "flags %s: %d places refused, e.g. %s" % [flags, refused.size(), refused.slice(0, 3)])
		T.ok(moved.is_empty(), "flags %s: %d places shifted, e.g. %s" % [flags, moved.size(), moved.slice(0, 3)])
		_done(h)
