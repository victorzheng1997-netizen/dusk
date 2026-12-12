extends RefCounted
## The road from the marsh to Coyle's office: map ids, door conditions,
## arrivals, saves and Continue. The story inside belongs to its own tests.

const NAV := preload("res://tests/harbour_nav.gd")
const SAVE := "user://test_cannery_travel.json"
const IDS := ["cannery", "office"]
## Label: [map it's on, map it opens, arrival, facing].
const DOORS := {
	"works_path": ["marsh", "cannery", Vector3(-8.4, 0, 1), Vector2.RIGHT],
	"works_out": ["cannery", "marsh", Vector3(28.75, 0, 2), Vector2.LEFT],
	"office_door": ["cannery", "office", Vector3(0, 0, 2.2), Vector2.UP],
	"office_out": ["office", "cannery", Vector3(6, 0, -1.65), Vector2.DOWN],
}
const FLAGS := ["intro_done", "lad_gone", "quay_steps_searched", "ded_sabotage",
	"marsh_arrived", "marsh_gate_won", "gate_open", "ded_shift"]
const CLUES := ["new_boards", "sawn_planks", "working_late", "punch_cards"]
## A save from past the marsh gate, written before the cannery existed. Kept
## as text so today's code can't quietly change the fixture.
const OLD_MARSH := '{"version":2,"flags":["intro_done","lad_gone","quay_steps_searched","ded_sabotage","marsh_arrived","marsh_gate_won","gate_open","ded_shift"],"party":[{"species_id":"wick","level":13,"xp":2300,"hp":9,"moves":["ember","lunge"],"status":"","status_turns":0},{"species_id":"gull","level":10}],"case_file":{"clues":["new_boards","sawn_planks","working_late","punch_cards"],"deductions":["d_sabotage","d_shift"]},"map":"marsh","position":[24.5,0,2],"facing":[1,0]}'

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _remove_saves() -> void:
	for tail in ["", ".tmp"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)


## Past the marsh gate, with everything earned so far.
func _start() -> void:
	_remove_saves()
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	for f in FLAGS:
		Game.state.set_flag(f)
	for c in CLUES:
		T.ok(Game.state.case_file.add_clue(c), c)
	Game.state.case_file.try_deduce("new_boards", "sawn_planks")
	Game.state.case_file.try_deduce("working_late", "punch_cards")
	Game.state.party.append(Creature.create("gull", 10))
	Game.state.party[0].hp = 9


func _beat_pike_and_ring() -> void:
	Game.state.set_flag("pike_won")
	Game.state.set_flag("ring_won")
	T.ok(Game.state.case_file.add_clue("early_report"), "early_report is in clues.json")


func _clean() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.busy = old_busy
	Game.state = old_state
	Game.save_path = old_path
	_remove_saves()


func _check_progress(s: GameStateData, msg: String) -> void:
	T.ok(s != null, "%s: no save" % msg)
	if s == null:
		return
	for f in FLAGS:
		T.ok(s.has_flag(f), "%s: %s" % [msg, f])
	for c in CLUES:
		T.ok(s.case_file.has_clue(c), "%s: %s" % [msg, c])
	for d in ["d_sabotage", "d_shift"]:
		T.ok(s.case_file.deductions.has(d), "%s: %s" % [msg, d])
	T.eq(s.party.map(func(c): return c.species_id), ["wick", "gull"], msg)
	T.eq(s.party[0].hp, 9, msg)


func _check_rook(h: Harbour, at: Vector3, look: Vector2, msg: String) -> void:
	T.ok(h.rook.global_position.distance_to(at) < 0.08, "%s: %s vs %s" % [msg, h.rook.global_position, at])
	T.ok(h.rook.facing_vec.is_equal_approx(look), "%s facing %s" % [msg, h.rook.facing_vec])


func _open_map(id: String, at: Vector3, look: Vector2) -> Harbour:
	var err := Game.travel(id, at, look)
	T.eq(err, OK, id)
	if err != OK:
		return null  # no scene change is coming, so don't wait for one
	await tree.scene_changed
	return tree.current_scene as Harbour


## Plays out any first-visit lines, so a room may greet Rook or stay quiet.
func _settle(h: Harbour, msg: String) -> void:
	for i in 5:
		await tree.process_frame
	for i in 1200:
		if not Game.busy and not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()
		await tree.process_frame
	T.ok(not Game.busy and not h.dialogue.is_open(), "%s: control returned" % msg)


func _spot(h: Harbour, label: String) -> Trigger:
	for t in h.triggers():
		if t.dlg_label == label:
			return t
	return null


## Walks nobody: stands Rook on ground they can reach, where confirm would
## pick this door over Wick or anything else nearby.
func _stand_at(h: Harbour, label: String) -> bool:
	var door := _spot(h, label)
	T.ok(door != null, "%s is on the %s map" % [label, h.map_id])
	if door == null:
		return false
	await tree.physics_frame
	await tree.physics_frame
	var nav := NAV.new(h, h.rook.global_position)
	for cell in nav.spots_for(door):
		h.rook.global_position = nav.point(cell)
		h.rook.face_toward(door.global_position)
		if h._interaction_target().get("label", "") == label:
			h.rook.velocity = Vector3.ZERO
			h.rook.reset_physics_interpolation()
			return true
	T.ok(false, "%s can't be reached and used" % label)
	return false


## Presses confirm at a door and waits for the curtain to lift next door.
func _cross(h: Harbour, label: String) -> Harbour:
	if not await _stand_at(h, label):
		return null
	T.ok(h.interact(), label)
	T.ok(Game.busy and not h.interact(), "%s: only one transition" % label)
	for i in 300:
		await tree.process_frame
		if not tree.root.has_node("MapPassage"):
			break
	T.ok(not tree.root.has_node("MapPassage"), "%s: the curtain lifts" % label)
	var next := tree.current_scene as Harbour
	var door: Array = DOORS[label]
	T.eq(next.map_id if next else "", door[1], label)
	if next == null or next.map_id != door[1]:
		return null
	_check_rook(next, door[2], door[3], label)
	T.eq(Game.state.map, door[1], label)
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.map if saved else "", door[1], "%s saves the new map" % label)
	_check_progress(saved, label)
	await _settle(next, label)
	return next


func test_map_ids_open_their_own_scenes():
	for id in IDS:
		var path := "res://maps/%s.tscn" % id
		T.eq(Game.map_path(id), path)
		T.ok(ResourceLoader.exists(path), path)
		if not ResourceLoader.exists(path):
			continue
		var map: Node = load(path).instantiate()
		T.ok(map is Harbour, "%s uses the shared story layer" % id)
		T.eq(map.get_meta("map_id", ""), id, "or its saves would name another map")
		map.free()


func test_door_destinations():
	for label in DOORS:
		var want: Array = DOORS[label]
		var door: Array = MapPassage.DOORS.get(label, [])
		T.eq(door.slice(0, 3), want.slice(1), label)
		T.ok(door.size() == 4 and door[3] != "", "%s has a prompt" % label)


func test_works_path_waits_for_the_gate():
	_start()
	Game.state = GameStateData.new()
	T.ok(not MapPassage.available("works_path"), "new game")
	Game.state.set_flag("marsh_gate_won")
	T.ok(not MapPassage.available("works_path"), "Ferris still has to step aside")
	Game.state.set_flag("gate_open")
	T.ok(MapPassage.available("works_path"))
	T.ok(not MapPassage.available("office_door"), "the gate opens only the path")
	_clean()


func test_office_door_needs_the_ring_and_the_report():
	for ring in [false, true]:
		for report in [false, true]:
			_start()
			Game.state.set_flag("pike_won")
			Game.state.set_flag("ring_won", ring)
			if report:
				T.ok(Game.state.case_file.add_clue("early_report"), "early_report is in clues.json")
			T.eq(MapPassage.available("office_door"), ring and report, "ring %s, report %s" % [ring, report])
			_clean()


func test_ways_out_never_lock():
	_start()
	Game.state = GameStateData.new()
	for label in ["works_out", "office_out"]:
		T.ok(MapPassage.available(label), "%s with no progress" % label)
	_start()
	_beat_pike_and_ring()
	for f in ["ded_payoff", "chapter1_complete"]:
		Game.state.set_flag(f)
		for label in DOORS:
			T.ok(MapPassage.available(label), "%s after %s" % [label, f])
	_clean()


## Examining a shut office door must say something and never open it.
func test_locked_office_door_answers_with_a_line():
	T.ok(Game.story.has("office_door"), "a line for the locked door")
	_start()
	# Both fights done, so nobody stands in the way. Only the report is missing.
	Game.state.set_flag("pike_won")
	Game.state.set_flag("ring_won")
	var h: Harbour = await _open_map("cannery", DOORS.office_out[2], Vector2.UP)
	if h == null:
		_clean()
		return
	var asked := []
	h.dialogue_requested.disconnect(h._run_dialogue)
	h.dialogue_requested.connect(func(label): asked.append(label))
	await _settle(h, "cannery")
	if await _stand_at(h, "office_door"):
		asked.clear()
		T.ok(h.interact())
		T.eq(asked, ["office_door"])
	T.ok(not tree.root.has_node("MapPassage"))
	T.eq(Game.state.map, "cannery")
	_clean()


func test_saves_stay_version_2_and_keep_everything():
	for id in IDS:
		_start()
		_beat_pike_and_ring()
		Game.state.map = id
		Game.state.position = Vector3(1.5, 0, -2.25)
		Game.state.facing = Vector2.LEFT
		T.eq(Game.save_now(), OK)
		T.eq(int(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).version), 2)
		Game.new_game()
		T.ok(Game.continue_game(), id)
		T.eq(Game.state.map, id)
		T.ok(Game.state.position.is_equal_approx(Vector3(1.5, 0, -2.25)), str(Game.state.position))
		T.eq(Game.state.facing, Vector2.LEFT)
		_check_progress(Game.state, id)
		T.ok(Game.state.has_flag("pike_won") and Game.state.has_flag("ring_won"), id)
		T.ok(MapPassage.available("office_door"), "%s: the office stays open" % id)
		_clean()


func test_marsh_save_from_before_the_cannery_can_go_on():
	_start()
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(OLD_MARSH)
	f.close()
	Game.new_game()
	T.ok(Game.continue_game())
	T.eq(Game.state.map, "marsh")
	T.eq(Game.state.position, Vector3(24.5, 0, 2))
	T.eq(Game.state.party[0].xp, 2300)
	_check_progress(Game.state, "old marsh save")
	T.ok(MapPassage.available("works_path"), "nothing to replay")
	T.ok(not MapPassage.available("office_door"))
	_clean()


## The title's real Continue, for someone who quit after making the last
## deduction. The ending waits for the ledger, so loading must not play it.
func test_continue_indoors_opens_the_room_without_the_ending():
	for label in ["office_out", "office_door"]:
		_start()
		_beat_pike_and_ring()
		T.ok(Game.state.case_file.add_clue("ledger"), "ledger is in clues.json")
		T.eq(Game.make_deduction("ledger", "early_report"), "d_payoff")
		T.ok(Game.state.has_flag("ded_payoff"))
		var id: String = DOORS[label][1]
		Game.state.map = id
		Game.state.position = DOORS[label][2]
		Game.state.facing = Vector2.LEFT
		T.eq(Game.save_now(), OK)
		Game.new_game()
		var title: Node = load("res://ui/title_screen.tscn").instantiate()
		tree.root.add_child(title)
		title.choose("Continue")
		for i in 10:
			await tree.process_frame
			if tree.current_scene is Harbour:
				break
		title.free()
		var h := tree.current_scene as Harbour
		T.eq(h.map_id if h else "", id)
		if h:
			_check_rook(h, DOORS[label][2], Vector2.LEFT, "Continue in the %s" % id)
			await _settle(h, id)
			T.ok(tree.current_scene == h, "still in the %s" % id)
			T.ok(not Game.state.has_flag("chapter1_complete"), "%s: no ending on load" % id)
			T.ok(Game.state.has_flag("ded_payoff"))
			var saved := SaveSystem.load_state(SAVE)
			T.eq(saved.map if saved else "", id)
			_check_progress(saved, id)
		_clean()


## Every arrival has to be solid ground inside the map's walkable bounds, or
## Harbour quietly drops Rook at the spawn instead.
func test_arrivals_have_footing():
	_start()
	_beat_pike_and_ring()
	for label in DOORS:
		var h: Harbour = load(Game.map_path(DOORS[label][1])).instantiate()
		h.run_dialogue = false
		tree.root.add_child(h)
		await tree.physics_frame
		await tree.physics_frame
		var at: Vector3 = DOORS[label][2]
		T.ok(h._footing(h.rook, at).distance_to(at) < 0.06, "%s: %s" % [label, h._footing(h.rook, at)])
		h.free()
	_clean()


func test_round_trip_from_the_marsh_to_the_office():
	_start()
	_beat_pike_and_ring()
	var h: Harbour = await _open_map("marsh", Vector3(24.5, 0, 2), Vector2.RIGHT)
	for label in ["works_path", "office_door", "office_out", "works_out"]:
		if h == null:
			break
		T.eq(h.map_id, DOORS[label][0], label)
		h = await _cross(h, label)
	T.ok(not Game.state.has_flag("chapter1_complete"), "walking through ends nothing")
	_clean()
