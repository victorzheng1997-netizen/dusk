extends RefCounted

const GameScript := preload("res://autoload/game.gd")


func _game() -> Node:
	var g = GameScript.new()
	g.save_path = "user://test_flow_save.json"
	g.new_game()
	return g


func test_lost_heals_and_returns_on_lose():
	var g := _game()
	var w: Creature = g.state.party[0]
	w.hp = 0
	w.status = "Burned"
	w.stages.def = 2
	T.eq(g.handle_battle_end("lad_quay", "lost"), "lad_after_lose")
	T.eq(w.hp, w.max_hp())
	T.eq(w.status, "")
	T.eq(w.stages.def, 0)
	T.ok(not g.state.has_flag("lad_quay_won"))
	g.free()


func test_won_sets_flag_and_returns_on_win():
	var g := _game()
	T.eq(g.handle_battle_end("lad_quay", "won"), "lad_after_win")
	T.ok(g.state.has_flag("lad_quay_won"))
	T.ok(SaveSystem.load_state(g.save_path) != null, "autosaved")
	DirAccess.remove_absolute(g.save_path)
	g.free()
