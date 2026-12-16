extends RefCounted
## Which map a save opens, and moving between maps. Positions inside each
## room belong to that map's own tests.

const SAVE := "user://test_map_travel.json"
const CLUES := ["keepers_lamp", "new_boards", "sawn_planks"]
const FLAGS := ["intro_done", "met_keeper", "lad_quay_won", "lad_gone", "gull_befriended",
	"quay_steps_searched", "ded_sabotage", "slice_complete"]
## A finished slice as the harbour-only build wrote it: version 2, kept as
## text so today's code can't quietly change the fixture.
const OLD_V2 := '{"version":2,"flags":["intro_done","met_keeper","lad_quay_won","lad_gone","gull_befriended","quay_steps_searched","ded_sabotage","slice_complete"],"party":[{"species_id":"wick","level":13,"xp":2300,"hp":21,"moves":["ember","lunge"],"status":"","status_turns":0},{"species_id":"gull","level":10}],"case_file":{"clues":["keepers_lamp","new_boards","sawn_planks"],"deductions":["d_sabotage"]},%s"position":[-11,0,1],"facing":[-1,0]}'
const V1 := '{"version":1,"flags":["intro_done","lad_gone"],"party":[{"species_id":"wick","level":12}],"case_file":{"clues":["keepers_lamp"],"deductions":[]},"map":"harbour","cell":[43,7],"facing":[0,-1]}'

var _old_save := Game.save_path
var _old_state := Game.state
var _old_busy := Game.busy
var _old_story := Game.story


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _begin() -> void:
	_clean()
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false


func _clean() -> void:
	for tail in ["", ".tmp", ".v1", SaveSystem.PREV]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)


func _done() -> void:
	if _tree().current_scene:
		_tree().current_scene.free()
	_clean()
	Game.busy = _old_busy
	Game.state = _old_state
	Game.save_path = _old_save
	Game.story = _old_story


func _write(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## Waits for the scene change, then says which scene is open.
func _opened(path: String) -> String:
	for i in 10:
		await _tree().process_frame
		if _tree().current_scene and _tree().current_scene.scene_file_path == path:
			break
	return _tree().current_scene.scene_file_path if _tree().current_scene else ""


func _choose(items: Array, path: String) -> String:
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	for item in items:
		title.choose(item)
	var got: String = await _opened(path)
	title.free()
	return got


func _finish_slice() -> void:
	for f in FLAGS:
		Game.state.set_flag(f)
	for c in CLUES:
		Game.state.case_file.add_clue(c)
	Game.state.case_file.try_deduce("new_boards", "sawn_planks")
	Game.state.party.append(Creature.create("gull", 10))
	Game.state.party[0].hp = 9


func _check_progress(s: GameStateData, msg: String) -> void:
	for f in FLAGS:
		T.ok(s.has_flag(f), "%s: %s" % [msg, f])
	T.eq(s.case_file.clues, CLUES, msg)
	T.eq(s.case_file.deductions, ["d_sabotage"], msg)
	T.eq(s.party.map(func(c): return c.species_id), ["wick", "gull"], msg)


func test_map_paths():
	T.eq(Game.map_path("harbour"), "res://maps/harbour.tscn")
	T.eq(Game.map_path("cottage"), "res://maps/cottage.tscn")
	T.eq(Game.map_path("bedroom"), "res://maps/bedroom.tscn")
	for bad in ["", "pier", "Cottage", "../cottage", "res://maps/cottage.tscn"]:
		T.eq(Game.map_path(bad), "res://maps/harbour.tscn", "from '%s'" % bad)


func test_indoor_saves_stay_version_2_and_keep_everything():
	for id in ["cottage", "bedroom"]:
		_begin()
		_finish_slice()
		Game.state.map = id
		Game.state.position = Vector3(1.5, 0.05, -2.25)
		Game.state.facing = Vector2.LEFT
		T.eq(Game.save_now(), OK)
		T.eq(int(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).version), 2)
		Game.new_game()
		T.ok(Game.continue_game())
		T.eq(Game.state.map, id)
		T.ok(Game.state.position.is_equal_approx(Vector3(1.5, 0.05, -2.25)), str(Game.state.position))
		T.eq(Game.state.facing, Vector2.LEFT)
		T.eq(Game.state.party[0].hp, 9)
		_check_progress(Game.state, id)
		_done()


func test_old_finished_slice_still_continues_where_it_was():
	for map in ['"map":"harbour",', ""]:  # no map at all means the harbour too
		_begin()
		_write(OLD_V2 % map)
		T.ok(Game.continue_game())
		T.eq(Game.state.map, "harbour")
		T.eq(Game.state.position, Vector3(-11, 0, 1))
		T.eq(Game.state.facing, Vector2.LEFT)
		T.eq(Game.state.party[0].hp, 21)
		T.eq(Game.state.party[0].xp, 2300)
		_check_progress(Game.state, "old v2")
		_done()


func test_v1_save_goes_to_the_harbour_spawn():
	_begin()
	_write(V1)
	T.ok(Game.continue_game())
	T.eq(Game.state.map, "harbour")
	T.ok(not Game.state.has_position())
	T.ok(Game.state.has_flag("lad_gone"))
	T.eq(Game.state.case_file.clues, ["keepers_lamp"])
	_done()


## The saved position is a fine spot on the quay, but it was never meant as
## one: it must be dropped along with the map.
func test_unknown_maps_go_to_the_harbour_spawn_with_the_story():
	for map in ['"lighthouse"', '""', "null", "7", '["cottage"]', '{"id":"cottage"}']:
		_begin()
		_write(OLD_V2 % ('"map":%s,' % map))
		T.ok(Game.continue_game(), map)
		T.eq(Game.state.map, "harbour", map)
		T.ok(not Game.state.has_position(), "%s: no position" % map)
		T.eq(Game.state.facing, Vector2.DOWN, map)
		_check_progress(Game.state, map)
		_done()


func test_title_continue_opens_the_saved_room():
	for id in ["cottage", "bedroom"]:
		_begin()
		_finish_slice()
		Game.state.map = id
		T.eq(Game.save_now(), OK)
		Game.new_game()
		T.eq(await _choose(["Continue"], Game.map_path(id)), Game.map_path(id))
		T.eq(Game.state.map, id)
		_check_progress(Game.state, "Continue in the %s" % id)
		_done()


func test_title_continue_from_an_unknown_map_opens_the_harbour_spawn():
	_begin()
	_write(OLD_V2 % '"map":"lighthouse",')
	T.eq(await _choose(["Continue"], Game.map_path("harbour")), Game.map_path("harbour"))
	var h := _tree().current_scene as Harbour
	if h:
		T.ok(h.rook.global_position.distance_to(HarbourLayout.SPAWN) < 0.06, str(h.rook.global_position))
	_check_progress(Game.state, "unknown map")
	_done()


func test_new_game_over_an_indoor_save_starts_in_the_prologue():
	_begin()
	_finish_slice()
	Game.state.map = "bedroom"
	T.eq(Game.save_now(), OK)
	T.eq(await _choose(["New Game", "Yes"], Game.map_path("cottage")), Game.map_path("cottage"))
	T.eq(Game.state.map, "cottage")
	T.ok(Game.state.has_flag("prologue_pending") and _tree().current_scene.has_node("Feed"))
	T.ok(not Game.state.has_flag("slice_complete"))
	_done()


func test_travel_to_an_unknown_map_changes_nothing():
	_begin()
	Game.state.map = "cottage"
	Game.state.position = Vector3(1, 0, 2)
	Game.state.facing = Vector2.LEFT
	var scene := _tree().current_scene
	T.eq(Game.travel("lighthouse", Vector3.ZERO, Vector2.UP), ERR_DOES_NOT_EXIST)
	await _tree().process_frame
	T.ok(_tree().current_scene == scene, "same map still open")
	T.eq(Game.state.map, "cottage")
	T.eq(Game.state.position, Vector3(1, 0, 2))
	T.eq(Game.state.facing, Vector2.LEFT)
	T.ok(not FileAccess.file_exists(SAVE), "and saves nothing")
	_done()


## Harbour to cottage and back with the real scenes. The map being left also
## listens to Game.saving, so this catches it claiming the new map's save.
func test_travel_in_and_out_saves_the_new_map():
	_begin()
	_finish_slice()
	T.eq(Game.travel("harbour", Vector3(8.5, 0.05, -4.1), Vector2.UP), OK)
	T.eq(await _opened(Game.map_path("harbour")), Game.map_path("harbour"))

	Game.busy = true
	T.eq(Game.travel("cottage", Vector3.INF, Vector2(0, -3)), OK)
	T.ok(Game.busy, "busy is the caller's")
	T.eq(Game.state.map, "cottage")
	T.ok(not Game.state.has_position(), "INF asks for the spawn")
	T.eq(Game.state.facing, Vector2.UP, "facing is a unit vector")
	T.eq(await _opened(Game.map_path("cottage")), Game.map_path("cottage"))
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved != null, "the cottage saved on arrival")
	if saved:
		T.eq(saved.map, "cottage")
		_check_progress(saved, "in the cottage")

	T.eq(Game.travel("harbour", Vector3(-11, 0, 1), Vector2.LEFT), OK)
	T.eq(await _opened(Game.map_path("harbour")), Game.map_path("harbour"))
	var h := _tree().current_scene as Harbour
	if h:
		T.ok(h.rook.global_position.distance_to(Vector3(-11, 0, 1)) < 0.06, str(h.rook.global_position))
		T.eq(h.rook.facing, "left")
	saved = SaveSystem.load_state(SAVE)
	T.eq(saved.map if saved else "", "harbour")
	if saved:
		_check_progress(saved, "back outside")
	_done()


func test_every_map_has_its_place():
	for id in Game.MAPS:
		T.ok(Harbour.PLACES.has(id), "%s needs a script in world/places" % id)
