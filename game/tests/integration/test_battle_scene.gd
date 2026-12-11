extends RefCounted

const SCENE := "res://battle/battle_scene.tscn"
const HARBOUR := "res://maps/harbour.tscn"


func _scene() -> Node:
	Game.new_game()
	var b: Node = load(SCENE).instantiate()
	b.autoplay = true
	b.text_time = 0.0
	(Engine.get_main_loop() as SceneTree).root.add_child(b)
	return b


func test_autoplay_fight_finishes():
	var b := _scene()
	var result: String = await b.start("lad_quay")
	T.ok(result == "won" or result == "lost", result)
	T.ok(not b.visible_now())
	b.free()


func test_low_growl_only_can_lose_without_game_over():
	var b := _scene()
	b.autoplay_move = 2  # Low Growl: no damage
	var result: String = await b.start("lad_quay")
	T.eq(result, "lost")
	var label := Game.handle_battle_end("lad_quay", result)
	T.eq(label, "lad_after_lose")
	T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp())
	b.free()


func test_loss_puts_rook_in_front_of_lad():
	Game.new_game()
	var ow: Node = load(HARBOUR).instantiate()
	ow.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	ow.place_player(Vector2i(5, 7), Vector2i.UP)
	ow.place_after_loss("lad_quay")
	var lad: Node = ow.find_npc("lad")
	T.eq(ow.player.cell + ow.player.facing, lad.cell)
	T.ok(not ow.grid.is_solid(ow.player.cell))
	T.ok(ow.follower.cell != ow.player.cell)
	ow.free()
