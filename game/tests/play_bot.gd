class_name PlayBot
extends RefCounted
## Plays the game the way a player does: through the title screen, walking
## with the movement keys along routes found by harbour_nav.gd, pressing
## confirm at people and doors, fighting, saving, quitting and continuing.
## No teleports and no flags set by hand. ShotDirector drives the talking.
## Used by the slice tests and the Chapter 1 playthrough.

const Nav := preload("res://tests/harbour_nav.gd")
const Chapters := preload("res://core/chapters.gd")
## Shot steps that skip play. A bot route may never use them.
const SHORTCUTS := ["teleport", "set_flags", "clear_flags", "add_clues", "dialogue", "party"]

var h: Harbour
var asked: Array[String] = []
## [section, milliseconds], in the order played.
var report: Array = []
var save_path: String
## Hammer Confirm through the prologue at real pace, taking whatever choice
## is highlighted, as a player skipping everything would. Walking and doors
## still happen the normal way.
var mash := false
## Hold Run through every line, as if they had all been read before.
var skip := false
## Let the lines move on by themselves (Options, Auto-advance).
var hands_free := false
## Answer with evidence by finding it in the case file, key by key.
var shows := false
## Frames between presses while mashing.
const MASH_EVERY := 3
## One flood for each map and set of people standing about.
static var _navs := {}
var _old_story: Dictionary
var _old_save: String
var _old_state: GameStateData
var _section := ""
var _began := 0
var _old_read
var _failures := -1  # how many failures there were when the run began


func _init(path: String) -> void:
	save_path = path


func _heard(label: String) -> void:
	asked.append(label)


func _listen() -> void:
	if h and not h.dialogue_requested.is_connected(_heard):
		h.dialogue_requested.connect(_heard)


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Title -> the menu item -> the map it opens, like a fresh launch.
func launch(item: String) -> void:
	Game.state = GameStateData.new()
	Game.busy = false
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	T.eq(title.selected_item(), item, "title offers")
	title.choose(item)
	# Headless it opens within a few frames. On screen, loading takes longer.
	for i in 600:
		await _tree().process_frame
		if _tree().current_scene is Harbour:
			break
	title.free()
	h = _tree().current_scene as Harbour
	T.ok(h != null, "%s opens a map" % item)
	_listen()


## Quit to the desktop and come back. Everything must be where it was.
func relaunch() -> void:
	if stuck():
		return
	var map := h.map_id
	var at := h.rook.global_position
	var facing := h.rook.facing
	var clues: Array[String] = Game.state.case_file.clues.duplicate()
	var flags: Dictionary = Game.state.flags.duplicate()
	var party := Game.state.party.map(func(c): return c.to_dict())
	h.free()
	await launch("Continue")
	T.eq(h.map_id, map, "%s: Continue opens the same map" % _section)
	# Within the step Continue may take out of a wall a scene left Rook in.
	T.ok(h.rook.global_position.distance_to(at) < 0.32, "%s: back at %s, got %s" % [_section, at, h.rook.global_position])
	T.eq(h.rook.facing, facing)
	T.eq(Game.state.case_file.clues, clues)
	T.eq(Game.state.flags, flags)
	# Through JSON both times, so whole numbers compare alike.
	T.eq(JSON.stringify(Game.state.party.map(func(c): return c.to_dict())), JSON.stringify(party))
	for i in 5:
		await _tree().physics_frame


func cross(facing: Vector2, destination: String) -> void:
	if stuck():
		return
	hold(facing)
	for i in 3:
		await _tree().physics_frame
	hold(Vector2.ZERO)
	await steps([{"door": destination}])
	h = _tree().current_scene
	T.eq(h.map_id, destination, "%s: through the door" % _section)
	_listen()


## Feed and city scenes use their own input driver. Wait through the map
## change, including the second visit to the cottage for the ticket hunt.
func play_part(actor: String, destination: String) -> void:
	var part := h.get_node(actor)
	part.auto = true
	part.fast = not mash
	if mash:
		part.pick = 0
		part.goodbye = 0
	var old := h.get_instance_id()
	for frame in (60000 if mash else 9000):
		await _mash_frame(frame)
		var room := _tree().current_scene as Harbour
		if room and room.get_instance_id() != old and not _tree().root.has_node("MapPassage"):
			h = room
			T.eq(h.map_id, destination)
			return
	T.ok(false, "did not reach " + destination)


## One frame of play. While mashing, Confirm goes down every MASH_EVERY
## frames and comes up on the next.
func _mash_frame(frame: int) -> void:
	var room := _tree().current_scene as Harbour
	var going := skip and room and room.dialogue and room.dialogue._skipping
	var down: bool = mash and frame % MASH_EVERY == 0 and not going
	if down:
		Input.action_press("confirm")
	await _tree().process_frame
	if down:
		Input.action_release("confirm")


## The bus memory with Confirm hammered: keep the shot's walking, facing and
## the door to the stop, and mash through every line, choice and gesture
## between them. From the stop on it plays without Rook walking, so the
## caller mashes on until Laundry Row.
func _mash_memory(memory: Array) -> void:
	for step: Dictionary in memory:
		if step.has("walk_to") or step.has("face") or step.has("door"):
			await _mash_while_busy()
			await steps([step])
			if step.has("door"):
				return
		elif step.has("talk"):
			await _mash_while_busy(true)


## Mash while a scene plays, and stop as soon as Rook is free, so no stray
## press opens a door. `start` presses once first to begin a conversation.
func _mash_while_busy(start := false) -> void:
	var frame := 0
	if start and not _playing():
		Input.action_press("confirm")
		await _tree().process_frame
		Input.action_release("confirm")
		while frame < 30 and not _playing():
			frame += 1
			await _tree().process_frame
	while _playing():
		await _mash_frame(frame)
		frame += 1
		if frame > 6000:
			T.ok(false, "%s: still busy after mashing" % _section)
			return
	h = _tree().current_scene as Harbour


func _playing() -> bool:
	var room := _tree().current_scene as Harbour
	return room == null or Game.busy or room.dialogue.is_open() or _tree().root.has_node("MapPassage")


func _set_up() -> void:
	_old_story = Game.story
	_old_save = Game.save_path
	_old_state = Game.state
	Game.save_path = save_path
	Game.keeps_chapters = true
	Game.options.auto_advance = "fast" if hands_free else "off"
	clean()


## Title, Chapters, a chapter and a slot, the way a player who has finished
## the story would start one.
func start_chapter(n: int) -> void:
	if h:
		h.free()
	else:
		_set_up()
		DirAccess.make_dir_recursive_absolute(Chapters.folder())
		FileAccess.open(Chapters.folder().path_join(Chapters.FINISHED), FileAccess.WRITE)
	_failures = T.failures.size()
	begin("chapter %d" % n)
	var title: Node = load("res://ui/title_screen.tscn").instantiate()
	_tree().root.add_child(title)
	for item in ["Chapters", Chapters.TITLES[n - 1], "Slot 1"]:
		T.ok(item in title._menu.items, "the title offers " + item)
		title.choose(item)
	if title.confirming():
		title.choose("Yes")
	for i in 600:
		await _tree().process_frame
		if _tree().current_scene is Harbour:
			break
	title.free()
	h = _tree().current_scene as Harbour
	T.ok(h != null and h.map_id == Game.state.map, "chapter %d opens its map" % n)
	_listen()


## New Game through the prologue and the funeral to the harbour intro.
## Unless `quiet`, quits and continues at each turn of the story.
func start(quiet := false) -> void:
	_set_up()
	if skip:
		_old_read = Game.read
		Game.read = AllRead.new()
		_tree().root.add_child(RunHeld.new())
	_failures = T.failures.size()
	begin("prologue")
	await launch("New Game")
	if stuck():
		return
	T.eq(h.map_id, "cottage")
	await play_part("Feed", "cottage")
	var memory: Array = ShotDirector.load_shot_file("tools/shots/prologue.json").shots[0].steps
	# The old shot waits for the funeral after the bus. The new route
	# gets off at Laundry Row, where the next director takes over.
	while not memory.back().has("talk"):
		memory.pop_back()
	for step in memory:
		step.beat = 0.01
	if mash:
		await _mash_memory(memory)
	else:
		await steps(memory)
	for frame in (30000 if mash else 600):
		await _mash_frame(frame)
		h = _tree().current_scene as Harbour
		if h and h.has_node("Night") and not _tree().root.has_node("MapPassage"):
			break
	await play_part("Night", "city_walk")
	await play_part("Years", "city_flat")
	await play_part("Years", "last_bus")
	await play_part("Years", "churchyard")
	T.ok(Game.state.has_flag("heard_pike"))
	_listen()
	T.eq(h.map_id, "churchyard")
	T.ok(Game.state.has_flag("prologue_done") and Game.busy)
	begin("funeral")
	await steps([{"talk": true, "timeout": 6}])
	T.ok(Game.state.has_flag("bus_arrived"))
	if not quiet:
		await relaunch()
		T.ok(not Game.busy and not h.get_node("World/Bus").visible)
	await walk([Vector3(0,0,3.7), Vector3(0,0,-4.39)])
	await cross(Vector2.UP, "chapel")
	T.ok(h.dialogue.is_open() and h.find_npc("mayor_yard").visible)
	await steps([{"talk": true}])
	T.ok(Game.state.has_flag("service_done"))
	if not quiet:
		await relaunch()
		T.ok(not Game.busy and not h.find_npc("mayor_yard").visible)
	await walk([Vector3(0,0,0), Vector3(0,0,4.92)])
	await cross(Vector2.DOWN, "churchyard")
	T.ok(h.find_npc("grace_yard").visible)
	T.ok(not MapPassage.available("quay_road"))
	await walk([Vector3(0,0,-0.32), Vector3(7,0,-0.32), Vector3(7,0,-0.9)])
	await steps([{"talk": true}, {"choose": 1 if quiet else 0}, {"talk": true}])
	T.ok(Game.state.has_flag("sat_with_wick" if quiet else "told_ada"))
	T.ok(MapPassage.available("quay_road"))
	if not quiet:
		await relaunch()
	await walk([Vector3(7,0,0.14), Vector3(0,0,0.14), Vector3(0,0,6.11)])
	await cross(Vector2.DOWN, "harbour")
	T.ok(not Game.state.has_flag("funeral_pending"))
	T.ok(h.dialogue.is_open(), "the intro plays")
	await steps([{"talk": true}])
	T.ok(Game.state.has_flag("intro_done") and not Game.busy)


## True once anything has gone wrong. A stuck player stops there, so the
## first failure is the one that's reported.
func stuck() -> bool:
	if _failures < 0:
		_failures = T.failures.size()
	return T.failures.size() > _failures


## Starts timing a new part of the route.
func begin(name: String) -> void:
	if stuck():
		return
	_close_section()
	_section = name
	_began = Time.get_ticks_msec()


func _close_section() -> void:
	if _section != "":
		report.append([_section, Time.get_ticks_msec() - _began])
		print("SECTION %s %d %s" % [T.current, Time.get_ticks_msec() - _began, _section])
	_section = ""


func finish() -> void:
	var where := "%s on %s" % [_section, h.map_id if h else "?"]
	_close_section()
	if stuck():
		print("STUCK %s %s: %s" % [T.current, where, T.failures[_failures]])
	if h:
		h.free()
	clean()
	Game.keeps_chapters = false
	Game.options.auto_advance = "off"
	if skip:
		Game.read = _old_read
		_tree().root.get_node("RunHeld").free()
		Input.action_release("run")
	Game.busy = false
	Game.save_path = _old_save
	Game.state = _old_state
	Game.story = _old_story


## Everything has been read before.
class AllRead extends "res://core/read_lines.gd":
	func mark(_line: int) -> bool:
		skipped += 1
		return true

	var skipped := 0


## Holds Run whenever people are talking, letting go between scenes.
class RunHeld extends Node:
	func _init() -> void:
		name = "RunHeld"

	func _process(_delta: float) -> void:
		var room := get_tree().current_scene as Harbour
		var talk: DialogueBox = room.dialogue if room else null
		if talk and talk.is_open() and not talk.waiting_for_battle() and talk._skip_ready:
			Input.action_press("run")
		else:
			Input.action_release("run")


func clean() -> void:
	Chapters.forget()
	for tail in ["", ".tmp", ".finished", ".finished.tmp"]:
		if FileAccess.file_exists(save_path + tail):
			DirAccess.remove_absolute(save_path + tail)


## Plays shot steps. A step that times out or gets stuck fails the section.
func steps(list: Array) -> void:
	if stuck():
		return
	for step: Dictionary in list:
		for key in SHORTCUTS:
			T.ok(not step.has(key), "%s: a player can't %s" % [_section, key])
	var d := ShotDirector.new()
	d.shot_data = {"beat": 0.0, "steps": list}
	d.quit_on_finish = false
	h.add_child(d)
	var report_in: Dictionary = await d.finished
	for kind in ["timed_out", "stuck"]:
		for r: Dictionary in report_in[kind]:
			T.ok(false, "%s: %s at %s %s" % [_section, kind.replace("_", " "), r.get("action", "?"), r.get("detail", "")])
	# Let its signal finish before anything frees the map it sits in.
	await _tree().process_frame
	d.queue_free()
	var now := _tree().current_scene as Harbour
	if now and now != h:
		h = now
	_listen()


func hold(v: Vector2) -> void:
	for row in [["move_left", v.x < 0], ["move_right", v.x > 0], ["move_up", v.y < 0], ["move_down", v.y > 0]]:
		if row[1]:
			Input.action_press(row[0])
		else:
			Input.action_release(row[0])


func nav() -> Nav:
	var here := h.map_id + str(h.npcs().filter(func(n): return n.visible).map(func(n): return n.dlg_label))
	# Chapter 5 adds solid quay props even after Tug and the clerk leave.
	if h.map_id == "harbour" and h.has_node("World/Solidtug_skiff"):
		here += ":skiff"
	if not _navs.has(here):
		_navs[here] = Nav.new(h, h.rook.global_position)
	return _navs[here]


## Walks the corners with the movement keys. Stops early if a scene starts.
func walk(path: Array[Vector3]) -> bool:
	if stuck():
		return false
	for corner in path:
		var still := 0
		while not Game.busy:
			var d := Vector2(corner.x - h.rook.global_position.x, corner.z - h.rook.global_position.z)
			if d.length() < 0.12:
				break
			var keys := Vector2(signf(d.x) if absf(d.x) > 0.07 else 0.0, signf(d.y) if absf(d.y) > 0.07 else 0.0)
			hold(keys)
			var before := h.rook.global_position
			await _tree().physics_frame
			still = still + 1 if h.rook.global_position.distance_to(before) < 0.005 else 0
			if still > 30:
				hold(Vector2.ZERO)
				T.ok(false, "%s: stuck at %s walking to %s" % [_section, h.rook.global_position, corner])
				return false
	hold(Vector2.ZERO)
	for i in 12:
		await _tree().physics_frame
	return true


## Finds a way to a spot on this map and walks it.
func go(x: float, z: float) -> bool:
	if stuck():
		return false
	var n := nav()
	var goal := Nav.cell_of(Vector3(x, 0, z))
	var near := n.ground.keys().filter(func(c): return Vector2(c - goal).length() <= 1.5)
	near.sort_custom(func(a, b): return Vector2(a - goal).length() < Vector2(b - goal).length())
	var path := n.path_to(near.slice(0, 1), h.rook.global_position)
	T.ok(not path.is_empty(), "%s: a way to %.2f, %.2f on %s" % [_section, x, z, h.map_id])
	if path.is_empty():
		return false
	return await walk(path)


## A person by their dialogue label, or a hotspot or door by its id or label.
func thing(label: String) -> Node3D:
	var who := h.find_npc(label)
	if who:
		return who
	for t: Trigger in h.triggers():
		if label in [t.trigger_id, t.dlg_label, String(t.name)]:
			return t
	T.ok(false, "%s: nothing called %s on %s" % [_section, label, h.map_id])
	return null


## Walks up to a person or hotspot, square on and well inside reach, the
## way a player does. Returns false if there's no way there.
func approach(target: Node3D, label: String) -> bool:
	if target == null:
		return false
	var n := nav()
	var spots := n.spots_for(target)
	if target is Npc or target.kind != "step":
		spots = spots.filter(func(c):
			var d: Vector3 = target.global_position - n.point(c)
			var off := minf(absf(d.x), absf(d.z))
			return off < 0.3 and (target is Npc or target.distance_to_point(n.point(c)) < 1.0))
	var path := n.path_to(spots, h.rook.global_position)
	T.ok(not path.is_empty(), "%s: a way to %s" % [_section, label])
	return not path.is_empty() and await walk(path)


## Turns to it with one key, the way a player does.
func turn_to(target: Node3D) -> void:
	var d := target.global_position - h.rook.global_position
	hold(Vector2(signf(d.x), 0) if absf(d.x) > absf(d.z) else Vector2(0, signf(d.z)))
	await _tree().physics_frame
	await _tree().physics_frame
	hold(Vector2.ZERO)


## Walks to a person or hotspot, turns to it and presses confirm. A step
## hotspot starts by itself.
func visit(target: Node3D, label: String) -> void:
	if stuck():
		return
	asked.clear()
	if not await approach(target, label):
		return
	if target is Trigger and target.kind == "step":
		T.eq(asked, [label], "%s: walking in starts %s" % [_section, label])
		return
	await turn_to(target)
	await steps([{"talk": true}])
	T.eq(asked, [label], "%s: confirm at %s" % [_section, label])


## visit() by name, then the rest of the conversation.
func talk_to(label: String, then: Array = []) -> void:
	if stuck():
		return
	var target := thing(label)
	await visit(target, target.dlg_label if target is Trigger else label)
	if not then.is_empty():
		await steps(then)


## Walks to a door and goes through it.
func enter(label: String, destination: String) -> void:
	if stuck():
		return
	var target := thing(label)
	if not await approach(target, label):
		return
	await turn_to(target)
	await steps([{"door": destination}])
	T.eq(h.map_id, destination, "%s: %s leads to %s" % [_section, label, destination])


func fight(then := "win") -> void:
	if stuck():
		return
	T.ok(h.dialogue.waiting_for_battle(), "%s: a fight starts" % _section)
	await steps([{"battle": ["rook read e0"], "then": then, "beat": 0.0, "text_time": 0.01}, {"talk": true}])
	T.ok(not Game.busy, "%s: control back after the fight" % _section)


## A fight that's already been called, played by the pilot, then what's said after.
func fight_on(then: Array = [], how := "win") -> void:
	if stuck():
		return
	T.ok(h.dialogue.waiting_for_battle(), "%s: a fight starts" % _section)
	await steps([{"battle": [], "then": how, "beat": 0.0, "text_time": 0.01}])
	if not then.is_empty():
		await steps(then)


## Presses confirm through whatever is playing, taking the first choice
## offered, until Rook is free.
func play_out(presses := 200) -> void:
	if stuck():
		return
	for i in presses:
		if not Game.busy and not h.dialogue.is_open():
			return
		if h.dialogue.choice_pending():
			await steps([{"choose": 0}])
		elif h.dialogue.is_open():
			await steps([{"talk": true, "timeout": 3}])
		else:
			await steps([{"press": "confirm"}, {"wait": 0.3}])
	T.ok(false, "%s: still playing after %d presses" % [_section, presses])


## Plays whatever is on until Rook is free, the way a player reads it: the
## next line on confirm, each planned choice as it comes up, otherwise the
## first one offered, fights won (or as `how` says). A plan entry is a
## choice's label with or without its "paper_" or "missing_" start. Follows
## the story through any change of map. Earlier choices decide which menus
## come up, so a planned choice that never does is printed, not failed.
func follow(plan: Array = [], how := "win", presses := 400) -> void:
	if stuck():
		return
	var left := plan.duplicate()
	for p: String in plan:
		T.ok(_labels(p).any(func(l): return Game.story.has(l)), "%s: a scene called %s" % [_section, p])
	for i in presses:
		await _settle()
		if not _playing():
			# A scene can queue the next one for the following frame.
			for f in 8:
				await _tree().process_frame
			await _settle()
		if not _playing():
			if not left.is_empty():
				print("ROUTE %s: %s not offered" % [_section, left])
			return
		var box := h.dialogue
		if box.waiting_for_battle():
			await steps([{"battle": [], "then": how, "beat": 0.0, "text_time": 0.01}])
		elif box.choice_pending():
			var pick := 0
			for p: String in left:
				var at := -1
				for j in box._choice_options.size():
					if box._choice_options[j].label in _labels(p):
						at = j
						break
				if at >= 0:
					pick = at
					left.erase(p)
					break
			var id: String = box._choice_options[pick].get("clue", "")
			if shows and id != "":
				T.ok(Game.state.case_file.has_clue(id), "%s: holds %s to show it" % [_section, id])
				await show_clue(id)
			else:
				await steps([{"choose": pick, "beat": 0.0}])
		elif skip and box.is_open() and not box.ending.visible:
			# Run is doing the reading.
			for f in 5:
				await _tree().process_frame
		elif hands_free and box.is_open():
			var line := box._plain
			for f in 1500:
				await _tree().process_frame
				if not is_instance_valid(box) or not box.is_open() or box._plain != line or box.choice_pending() or box.waiting_for_battle():
					break
		elif box.is_open():
			await steps([{"talk": true, "timeout": 3, "beat": 0.0}])
		else:
			await steps([{"press": "confirm"}, {"wait": 0.2}])
	T.ok(false, "%s: still playing after %d presses" % [_section, presses])


## Waits out a change of map and picks up the new room.
func _settle() -> void:
	for i in 3000:
		var room := _tree().current_scene as Harbour
		if room and not _tree().root.has_node("MapPassage"):
			if room != h:
				h = room
				_listen()
			return
		await _tree().process_frame
	T.ok(false, "%s: a change of map never finished" % _section)


## Turns to Wick, who keeps close, and talks to her, then follows.
func talk_to_wick(plan: Array = []) -> void:
	if stuck():
		return
	for i in 120:
		if h.wick.global_position.distance_to(h.rook.global_position) < Harbour.REACH * 0.9 and h.wick.velocity.length() < 0.05:
			break
		await _tree().physics_frame
	asked.clear()
	await turn_to(h.wick)
	await steps([{"talk": true}])
	T.eq(asked, ["wick_idle"], "%s: confirm at Wick" % _section)
	await follow(plan)


## The scene a plan step names, with or without its chapter's prefix.
static func _labels(p: String) -> Array:
	return [p, "paper_" + p, "missing_" + p, "fire_" + p, "hearing_" + p]


## talk_to, then follow.
func take(label: String, plan: Array = [], how := "win") -> void:
	await talk_to(label)
	await follow(plan, how)


## Through a door, then whatever plays on arrival.
func go_through(label: String, destination: String, plan: Array = []) -> void:
	await enter(label, destination)
	await follow(plan)


## Opens the case file from a question and shows one record.
func show_clue(id: String) -> void:
	await steps([{"talk": true, "beat": 0.0}, {"wait": 0.4}, {"press": "confirm"}])
	T.ok(h.case_ui.is_open(), "%s: the case file opens over the talk" % _section)
	var ids := h.case_ui.entry_ids()
	var rows := posmod(ids.find(id) - h.case_ui._index, maxi(1, ids.size()))
	if rows > 0:
		await steps([{"press": "move_down", "repeat": rows, "gap": 0.0}])
	await steps([{"press": "confirm"}])
	T.ok(not h.case_ui.is_open(), "%s: shows %s" % [_section, id])


func connect_clues(a: String, b: String) -> void:
	if stuck():
		return
	await steps([{"open": "case_file"}])
	for id in [a, b]:
		var rows := posmod(Game.state.case_file.clues.find(id) - h.case_ui._index, Game.state.case_file.clues.size())
		if rows > 0:
			await steps([{"press": "move_down", "repeat": rows, "gap": 0.0}])
		await steps([{"press": "confirm"}])
	T.eq(h.case_ui.marked(), [a, b])
	await steps([{"press": "confirm"}])
	T.ok(h.case_ui.card_visible(), "%s: %s and %s connect" % [_section, a, b])
	await steps([{"press": "confirm"}])
	# Chapter 1's cards lead into a scene. Later ones go back to the page.
	await steps([{"press": "case_file"}] if h.case_ui.is_open() else [{"talk": true}])
	T.ok(not h.case_ui.is_open())
