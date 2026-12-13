extends RefCounted
## A bot plays the slice through the title screen on the real quay: it walks
## with the movement keys along routes found by harbour_nav.gd, presses
## confirm at people and doors, fights, saves, quits and continues. No
## teleports and no flags set by hand. ShotDirector drives the talking.

const Nav := preload("res://tests/harbour_nav.gd")
const SAVE := "user://test_bot_save.json"
const LUNGE := 1
const LOW_GROWL := 2
const ALL_CLUES := ["changed_lock", "keepers_lamp", "new_boards", "sawn_planks", "working_late"]

var h: Harbour
var asked: Array[String] = []
## One flood for each set of people standing about: nothing else moves.
static var _navs := {}
var _old_story: Dictionary
var _old_save: String
var _old_state: GameStateData


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Title -> the menu item -> the harbour, like a fresh launch.
func _launch(item: String) -> void:
	Game.state = GameStateData.new()
	Game.busy = false
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	T.eq(title.selected_item(), item, "title offers")
	title.choose(item)
	for i in 10:
		await _tree().process_frame
		if _tree().current_scene is Harbour:
			break
	title.free()
	h = _tree().current_scene as Harbour
	T.ok(h != null, "%s opens the harbour" % item)
	h.dialogue_requested.connect(func(label): asked.append(label))


## Quit to the desktop and come back.
func _relaunch() -> void:
	var at := h.rook.global_position
	var facing := h.rook.facing
	var clues: Array[String] = Game.state.case_file.clues.duplicate()
	var flags: Dictionary = Game.state.flags.duplicate()
	var party := Game.state.party.map(func(c): return c.to_dict())
	h.free()
	await _launch("Continue")
	T.ok(h.rook.global_position.distance_to(at) < 0.06, "back at %s, got %s" % [at, h.rook.global_position])
	T.eq(h.rook.facing, facing)
	T.eq(Game.state.case_file.clues, clues)
	T.eq(Game.state.flags, flags)
	# Through JSON both times, so whole numbers compare alike.
	T.eq(JSON.stringify(Game.state.party.map(func(c): return c.to_dict())), JSON.stringify(party))
	for i in 5:
		await _tree().physics_frame


func _cross(facing: Vector2, destination: String) -> void:
	_hold(facing)
	for i in 3:
		await _tree().physics_frame
	_hold(Vector2.ZERO)
	await _steps([{"door": destination}])
	h = _tree().current_scene
	T.eq(h.map_id, destination)
	h.dialogue_requested.connect(func(label): asked.append(label))


## Feed and city scenes use their own input driver. Wait through the map
## change, including the second visit to the cottage for the ticket hunt.
func _play_part(actor: String, destination: String) -> void:
	var part := h.get_node(actor)
	part.auto = true
	part.fast = true
	var old := h.get_instance_id()
	for frame in 9000:
		await _tree().process_frame
		var room := _tree().current_scene as Harbour
		if room and room.get_instance_id() != old and not _tree().root.has_node("MapPassage"):
			h = room
			T.eq(h.map_id, destination)
			return
	T.ok(false, "did not reach " + destination)


func _start(quiet := false) -> void:
	_old_story = Game.story
	_old_save = Game.save_path
	_old_state = Game.state
	Game.save_path = SAVE
	_clean()
	await _launch("New Game")
	T.eq(h.map_id, "cottage")
	await _play_part("Feed", "cottage")
	var memory: Array = ShotDirector.load_shot_file("tools/shots/prologue.json").shots[0].steps
	# The old shot waits for the funeral after the bus. The new route
	# gets off at Laundry Row, where the next director takes over.
	while not memory.back().has("talk"):
		memory.pop_back()
	for step in memory:
		step.beat = 0.01
	await _steps(memory)
	for frame in 600:
		await _tree().process_frame
		h = _tree().current_scene as Harbour
		if h and h.has_node("Night") and not _tree().root.has_node("MapPassage"):
			break
	await _play_part("Night", "city_walk")
	await _play_part("Years", "city_flat")
	await _play_part("Years", "last_bus")
	await _play_part("Years", "churchyard")
	T.ok(Game.state.has_flag("heard_pike"))
	h.dialogue_requested.connect(func(label): asked.append(label))
	T.eq(h.map_id, "churchyard")
	T.ok(Game.state.has_flag("prologue_done") and Game.busy)
	await _steps([{"talk": true, "timeout": 6}])
	T.ok(Game.state.has_flag("bus_arrived"))
	if not quiet:
		await _relaunch()
		T.ok(not Game.busy and not h.get_node("World/Bus").visible)
	await _walk([Vector3(0,0,3.7), Vector3(0,0,-4.39)])
	await _cross(Vector2.UP, "chapel")
	T.ok(h.dialogue.is_open() and h.find_npc("mayor_yard").visible)
	await _steps([{"talk": true}])
	T.ok(Game.state.has_flag("service_done"))
	if not quiet:
		await _relaunch()
		T.ok(not Game.busy and not h.find_npc("mayor_yard").visible)
	await _walk([Vector3(0,0,0), Vector3(0,0,4.92)])
	await _cross(Vector2.DOWN, "churchyard")
	T.ok(h.find_npc("grace_yard").visible)
	T.ok(not MapPassage.available("quay_road"))
	await _walk([Vector3(0,0,-0.32), Vector3(7,0,-0.32), Vector3(7,0,-0.9)])
	await _steps([{"talk": true}, {"choose": 1 if quiet else 0}, {"talk": true}])
	T.ok(Game.state.has_flag("sat_with_wick" if quiet else "told_ada"))
	T.ok(MapPassage.available("quay_road"))
	if not quiet:
		await _relaunch()
	await _walk([Vector3(7,0,0.14), Vector3(0,0,0.14), Vector3(0,0,6.11)])
	await _cross(Vector2.DOWN, "harbour")
	T.ok(not Game.state.has_flag("funeral_pending"))
	T.ok(h.dialogue.is_open(), "the intro plays")
	await _steps([{"talk": true}])
	T.ok(Game.state.has_flag("intro_done") and not Game.busy)


func _finish() -> void:
	h.free()
	_clean()
	Game.busy = false
	Game.save_path = _old_save
	Game.state = _old_state
	Game.story = _old_story


func _clean() -> void:
	for tail in ["", ".tmp", ".finished", ".finished.tmp"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)


func _steps(list: Array) -> void:
	var d := ShotDirector.new()
	d.shot_data = {"beat": 0.0, "steps": list}
	d.quit_on_finish = false
	h.add_child(d)
	var report: Dictionary = await d.finished
	T.eq(report.timed_out, [], str(list))
	T.eq(report.stuck, [], str(list))
	# Let its signal finish before a test frees the harbour it sits in.
	await _tree().process_frame
	d.queue_free()


func _hold(v: Vector2) -> void:
	for row in [["move_left", v.x < 0], ["move_right", v.x > 0], ["move_up", v.y < 0], ["move_down", v.y > 0]]:
		if row[1]:
			Input.action_press(row[0])
		else:
			Input.action_release(row[0])


func _nav() -> Nav:
	var here := str(h.npcs().filter(func(n): return n.visible).map(func(n): return n.dlg_label))
	if not _navs.has(here):
		_navs[here] = Nav.new(h, HarbourLayout.SPAWN)
	return _navs[here]


## Walks the corners with the arrow keys. Stops early if a scene starts.
func _walk(path: Array[Vector3]) -> bool:
	for corner in path:
		var still := 0
		while not Game.busy:
			var d := Vector2(corner.x - h.rook.global_position.x, corner.z - h.rook.global_position.z)
			if d.length() < 0.12:
				break
			var keys := Vector2(signf(d.x) if absf(d.x) > 0.07 else 0.0, signf(d.y) if absf(d.y) > 0.07 else 0.0)
			_hold(keys)
			var before := h.rook.global_position
			await _tree().physics_frame
			still = still + 1 if h.rook.global_position.distance_to(before) < 0.005 else 0
			if still > 30:
				_hold(Vector2.ZERO)
				T.ok(false, "stuck at %s walking to %s" % [h.rook.global_position, corner])
				return false
	_hold(Vector2.ZERO)
	for i in 12:
		await _tree().physics_frame
	return true


## Walks to a person or hotspot, turns to it with one key and presses
## confirm. A step hotspot starts by itself.
func _visit(target: Node3D, label: String) -> void:
	asked.clear()
	var nav := _nav()
	var spots := nav.spots_for(target)
	if target is Npc or target.kind != "step":
		# Stop well inside reach, square on, the way a player walks up.
		spots = spots.filter(func(c):
			var d: Vector3 = target.global_position - nav.point(c)
			var off := minf(absf(d.x), absf(d.z))
			return off < 0.3 and (target is Npc or target.distance_to_point(nav.point(c)) < 1.0))
	var path := nav.path_to(spots, h.rook.global_position)
	T.ok(not path.is_empty(), "a way to %s" % label)
	if path.is_empty() or not await _walk(path):
		return
	if target is Trigger and target.kind == "step":
		T.eq(asked, [label], "walking in starts %s" % label)
		return
	var d := target.global_position - h.rook.global_position
	_hold(Vector2(signf(d.x), 0) if absf(d.x) > absf(d.z) else Vector2(0, signf(d.z)))
	await _tree().physics_frame
	await _tree().physics_frame
	_hold(Vector2.ZERO)
	await _steps([{"talk": true}])
	T.eq(asked, [label], "confirm at %s" % label)


func _fight(move: int) -> void:
	T.ok(h.dialogue.waiting_for_battle(), "the lad picks a fight")
	await _steps([{"battle": [move], "beat": 0.0, "text_time": 0.01}, {"talk": true}])
	T.ok(not Game.busy, "control back after the fight")


func _connect_clues(a: String, b: String) -> void:
	await _steps([{"open": "case_file"}])
	for id in [a, b]:
		var rows := posmod(Game.state.case_file.clues.find(id) - h.case_ui._index, Game.state.case_file.clues.size())
		if rows > 0:
			await _steps([{"press": "move_down", "repeat": rows, "gap": 0.0}])
		await _steps([{"press": "confirm"}])
	T.eq(h.case_ui.marked(), [a, b])
	await _steps([{"press": "confirm"}])
	T.ok(h.case_ui.card_visible(), "the pair connects")
	await _steps([{"press": "confirm"}, {"talk": true}])


func _check_ending() -> void:
	T.ok(Game.state.has_flag("slice_complete"))
	T.eq(Game.state.case_file.deductions, ["d_sabotage"])
	T.eq(Game.state.party.map(func(c): return c.species_id), ["wick", "gull"])
	T.ok(not Game.busy and not h.dialogue.is_open(), "Rook can walk on")
	await _relaunch()
	T.ok(not h.dialogue.is_open(), "nothing replays")
	await _walk(_nav().path_to([Nav.cell_of(HarbourLayout.SPAWN)], h.rook.global_position))
	T.ok(h.rook.global_position.distance_to(HarbourLayout.SPAWN) < 0.3, "and can walk home")


## Looks into everything, loses the fight first, upsets Gull once, and
## quits and continues at each turn of the story.
func test_thorough_player_finishes_the_slice():
	await _start()
	await _walk([Vector3(-9,0,0.1), Vector3(-9,0,-2.85)])
	await _cross(Vector2.UP, "inn")
	await _relaunch()
	await _walk([Vector3(0,0,3.73)])
	await _cross(Vector2.DOWN, "harbour")
	await _relaunch()
	await _visit(h.find_npc("keeper"), "keeper")
	await _visit(h.get_node("Triggers/PierEnd"), "pier_end")
	await _relaunch()
	await _visit(h.get_node("Triggers/AdaDoor"), "ada_door")
	await _visit(h.find_npc("lad"), "lad")
	await _fight(LOW_GROWL)
	T.ok(not Game.state.has_flag("lad_gone"), "lost")
	await _relaunch()
	await _visit(h.find_npc("lad"), "lad")
	await _fight(LUNGE)
	T.ok(Game.state.has_flag("lad_gone"), "won the retry")
	await _relaunch()
	await _visit(h.find_npc("gull"), "gull")
	await _steps([{"choose": 0, "beat": 0.0}, {"talk": true}])
	T.ok(not Game.state.has_flag("gull_befriended"), "Gull wants patience")
	await _relaunch()
	await _visit(h.find_npc("gull"), "gull")
	await _steps([{"choose": 1, "beat": 0.0}, {"talk": true}, {"choose": 1, "beat": 0.0}, {"talk": true}])
	T.ok(Game.state.has_flag("gull_befriended"))
	await _relaunch()
	await _visit(h.get_node("Triggers/QuaySteps"), "quay_steps")
	await _steps([{"talk": true}])
	await _relaunch()
	var held := Game.state.case_file.clues.duplicate()
	held.sort()
	T.eq(held, ALL_CLUES)
	await _connect_clues("sawn_planks", "new_boards")
	await _check_ending()
	_finish()


## Straight for the fight, then back for the one clue the ending needs.
func test_hasty_player_finishes_out_of_order():
	await _start(true)
	await _visit(h.find_npc("lad"), "lad")
	await _fight(LUNGE)
	await _visit(h.find_npc("gull"), "gull")
	await _steps([{"choose": 1, "beat": 0.0}, {"talk": true}, {"choose": 1, "beat": 0.0}, {"talk": true}])
	await _visit(h.get_node("Triggers/QuaySteps"), "quay_steps")
	await _steps([{"talk": true}])
	await _visit(h.get_node("Triggers/PierEnd"), "pier_end")
	T.eq(Game.state.case_file.clues, ["working_late", "sawn_planks", "new_boards"])
	await _connect_clues("new_boards", "sawn_planks")
	await _check_ending()
	_finish()
