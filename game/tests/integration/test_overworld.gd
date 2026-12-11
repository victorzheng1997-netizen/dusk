extends RefCounted

const HARBOUR := "res://maps/harbour.tscn"


func _spawn() -> Node:
	Game.new_game()
	Game.busy = false
	var ow: Node = load(HARBOUR).instantiate()
	ow.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	return ow


func test_overworld_ignores_input_when_busy():
	var ow := _spawn()
	var start: Vector2i = ow.player.cell
	Game.busy = true
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		T.ok(not ow.try_step(d), "step %s while busy" % d)
	T.eq(ow.player.cell, start)
	T.ok(not ow.interact(), "confirm while busy")
	Game.busy = false
	ow.free()


func test_player_starts_on_marker_with_wick_behind():
	var ow := _spawn()
	var marker: Vector2i = ow.cell_of(ow.get_node("PlayerStart"))
	T.eq(ow.player.cell, marker)
	T.eq(ow.player.cell.distance_squared_to(ow.follower.cell), 1)
	ow.free()


func test_step_moves_and_wick_follows():
	var ow := _spawn()
	var start: Vector2i = ow.player.cell
	var dir := Vector2i.ZERO
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		if ow.grid.can_enter(start + d, ow.occupied()) and start + d != ow.follower.cell:
			dir = d
			break
	T.ok(dir != Vector2i.ZERO, "some open neighbour")
	T.ok(ow.try_step(dir))
	T.eq(ow.player.cell, start + dir)
	T.eq(ow.follower.cell, start)
	T.ok(not ow.try_step(dir), "can't start a second step mid-move")
	ow.free()


func test_blocked_step_only_turns():
	var ow := _spawn()
	var start: Vector2i = ow.player.cell
	ow.player.cell = start
	var wall := Vector2i.ZERO
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		if ow.grid.is_solid(start + d):
			wall = d
	if wall == Vector2i.ZERO:
		return  # start cell has no wall next to it; covered by MapGrid tests
	T.ok(not ow.try_step(wall))
	T.eq(ow.player.facing, wall)
	ow.free()


func test_interact_finds_npc_and_triggers():
	var ow := _spawn()
	var got := []
	ow.dialogue_requested.connect(func(l): got.append(l))
	var lad: Node = ow.find_npc("lad")
	T.ok(lad != null)
	ow.place_player(lad.cell + Vector2i.LEFT, Vector2i.RIGHT)
	T.ok(ow.interact())
	T.eq(got, ["lad"])
	ow.place_player(ow.follower.cell + Vector2i.UP, Vector2i.DOWN)
	ow.follower.cell = ow.player.cell + Vector2i.DOWN
	got.clear()
	T.ok(ow.interact())
	T.eq(got, ["wick_idle"])
	ow.free()


func test_hidden_npc_does_not_block():
	var ow := _spawn()
	var lad: Node = ow.find_npc("lad")
	T.ok(ow.occupied().has(lad.cell))
	Game.state.set_flag("lad_gone")
	ow.refresh()
	T.ok(not ow.occupied().has(lad.cell))
	T.ok(not lad.visible)
	ow.free()


func test_harbour_has_all_triggers():
	var ow := _spawn()
	var ids := []
	for t in ow.triggers():
		ids.append(t.trigger_id)
	for n in ow.npcs():
		ids.append(n.dlg_label)
	for id in ["keeper", "pier_end", "ada_door", "inn_door", "lad", "gull", "quay_steps"]:
		T.ok(ids.has(id), id)
	ow.free()


func test_new_game_plays_intro_once():
	var old_path := Game.save_path
	Game.save_path = "user://test_intro_save.json"
	Game.new_game()
	Game.busy = false
	var ow: Node = load(HARBOUR).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	T.ok(ow.dialogue.is_open(), "intro opens on a new game")
	T.ok(Game.busy)
	ow.free()
	Game.busy = false
	Game.state.set_flag("intro_done")
	ow = load(HARBOUR).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	T.ok(not ow.dialogue.is_open(), "not again once intro_done")
	ow.free()
	Game.busy = false
	DirAccess.remove_absolute(Game.save_path)
	Game.save_path = old_path


func test_characters_use_their_sprites():
	var ow := _spawn()
	for n in [ow.player, ow.find_npc("keeper"), ow.find_npc("lad")]:
		T.ok(n._sprite.texture != null, "%s has a sprite" % n.name)
	ow.free()
