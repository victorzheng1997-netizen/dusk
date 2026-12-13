extends RefCounted
## Every save the opening can leave behind, opened by the real title and
## played on to the funeral. Runs with today's words and with the expanded
## prologue's, which is what an old save would meet after a switch.
##
## When the opening gains a place of its own, quit there, add the save to
## OPENING, and these tests say whether a player can still finish from it.

const SAVE := "user://test_opening_saves.json"
const MEMORIES := ["miss_kettle", "miss_pups", "miss_ada"]
## Written by the short opening on 13 December 2026. Kept as text so today's
## code can't quietly change them.
const OPENING := {
	"first line": '{"version":2,"flags":["funeral_pending","prologue_pending"],"looked":{},"map":"cottage","position":[0,0,0.25],"facing":[0.970142483711243,-0.242535620927811],%s}',
	"looking for the ticket": '{"version":2,"flags":["funeral_pending","prologue_pending","morning_began"],"looked":{"morning_ada_note":12345},"map":"cottage","position":[-1.95,0,-1.6],"facing":[0,-1],%s}',
	"both tickets": '{"version":2,"flags":["funeral_pending","prologue_pending","morning_began","packed_ticket"],"looked":{"morning_ada_tea":2709258607},"map":"cottage","position":[-4.24,0,2.35],"facing":[0,-1],%s}',
	"bus stop": '{"version":2,"flags":["funeral_pending","prologue_pending","morning_began","packed_ticket"],"looked":{"morning_ada_tea":2709258607},"map":"churchyard","position":[-7,0,3.70000004768372],"facing":[1,0],%s}',
	"off the last bus": '{"version":2,"flags":["funeral_pending","morning_began","packed_ticket","miss_pups","prologue_done"],"looked":{"morning_ada_tea":2709258607},"map":"churchyard","position":[-7,0,3.70000004768372],"facing":[0,1],%s}',
}
const REST := '"party":[{"species_id":"wick","level":12,"xp":1728,"hp":35,"moves":["ember_flick","lunge","low_growl","hold_fast"],"status":"","status_turns":0}],"case_file":{"clues":[],"deductions":[]}'

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


func _begin(expanded := false) -> void:
	Game.save_path = SAVE
	Game.busy = false
	Game.story = old_story.duplicate()
	if expanded:
		var extra := DlgParser.parse(FileAccess.get_file_as_string("res://tools/draft/draft.dlg"))
		Game.story.merge(extra.nodes, true)


func _end() -> void:
	for node in tree.root.get_children():
		if node.name.begins_with("Draft") or node is MapPassage:
			node.free()
	if tree.current_scene:
		tree.current_scene.free()
	for tail in ["", ".tmp"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


func _write(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## Quit, start the game again and choose Continue.
func _continue() -> Harbour:
	if tree.current_scene:
		tree.current_scene.free()
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	Game.busy = false
	Game.state = GameStateData.new()
	T.eq(tree.change_scene_to_file("res://ui/title_screen.tscn"), OK)
	await tree.scene_changed
	var title: Node = tree.current_scene
	T.ok(title.continue_enabled(), "Continue is offered")
	T.eq(title.selected_item(), "Continue")
	title.choose("Continue")
	await tree.scene_changed
	await tree.process_frame
	return tree.current_scene as Harbour


func _settled(old_id: int) -> Harbour:
	for i in 600:
		var h := tree.current_scene as Harbour
		if h and h.get_instance_id() != old_id and not tree.root.has_node("MapPassage"):
			return h
		await tree.process_frame
	T.ok(false, "the next place never opened")
	return tree.current_scene as Harbour


func _read(h: Harbour, answer := 2) -> void:
	for i in 120:
		if not h.dialogue.is_open():
			return
		if h.dialogue.choice_pending():
			h.dialogue.choose(answer if h.dialogue._choice_options.size() == 3 else 0)
		else:
			h.dialogue.advance()
	T.ok(false, "an unclosed conversation")


func _answers(state: GameStateData) -> Array:
	return MEMORIES.filter(func(flag): return state.has_flag(flag))


## Plays whatever of the opening this save still has to come.
func _to_the_funeral(h: Harbour, msg: String, answer := 2) -> Harbour:
	if Game.state.has_flag("prologue_pending"):
		T.ok(h.has_node("Prologue") and not h.wick.visible, msg + ": still nine years ago")
		T.eq(h.rook.frames_dir, "res://art/world/chars/young_rook", msg)
	if h.map_id == "cottage":
		_read(h)
		T.ok(not Game.busy, msg + ": Rook can look around")
		if not Game.state.has_flag("packed_ticket"):
			T.ok(not MapPassage.available("morning_bus"))
			T.ok(h.triggers().any(func(t): return t.dlg_label == "morning_ada_tea"), msg)
			h.dialogue_requested.emit("morning_ada_tea")
			_read(h)
		T.ok(MapPassage.available("morning_bus"), msg + ": the front door opens")
		var house := h.get_instance_id()
		MapPassage.cross(h, "morning_bus")
		h = await _settled(house)
	if h.has_node("Prologue"):
		T.eq(h.map_id, "churchyard", msg)
		T.ok(h.dialogue.is_open(), msg + ": the goodbye starts by itself")
		var stop := h.get_instance_id()
		_read(h, answer)
		h = await _settled(stop)
	return h


func _check_funeral(h: Harbour, msg: String, answer: String) -> void:
	T.eq(h.map_id, "churchyard", msg)
	T.ok(h.congregation and h.wick.visible and not h.has_node("Prologue"), msg)
	var saved := SaveSystem.load_state(SAVE)
	T.eq(_answers(saved), [answer], msg + ": one goodbye")
	T.ok(saved.has_flag("prologue_done") and saved.has_flag("funeral_pending"), msg)
	T.ok(not saved.has_flag("prologue_pending"), msg)
	T.ok(not MapPassage.available("quay_road"), msg + ": no way round the funeral")


func test_every_save_in_the_opening_reaches_the_funeral():
	for expanded in [false, true]:
		for stage: String in OPENING:
			var msg := "%s, %s words" % [stage, "expanded" if expanded else "today's"]
			_begin(expanded)
			_write(OPENING[stage] % REST)
			var h := await _continue()
			h = await _to_the_funeral(h, msg)
			_check_funeral(h, msg, "miss_pups" if stage == "off the last bus" else "miss_ada")
			_end()


## The answer is only saved at the far end of the ride, so quitting before
## then must ask again instead of keeping both.
func test_quitting_mid_goodbye_never_leaves_two_answers():
	_begin()
	_write(OPENING["bus stop"] % REST)
	var h := await _continue()
	for i in 60:
		if h.dialogue.choice_pending():
			break
		h.dialogue.advance()
	h.dialogue.choose(0)
	T.eq(_answers(Game.state), ["miss_kettle"])
	h.dialogue.advance()
	T.eq(_answers(SaveSystem.load_state(SAVE)), [])
	h = await _continue()
	T.ok(h.dialogue.is_open() and _answers(Game.state).is_empty())
	h = await _to_the_funeral(h, "second try", 1)
	_check_funeral(h, "second try", "miss_pups")
	_end()


## The rehearsal's handoff, played through Part 7 or skipped to, as a save.
func _rehearse(skip: bool, goodbye: int) -> String:
	var draft = load("res://tools/draft/draft.gd").new()
	draft.name = "Draft"
	draft.auto = true
	draft.fast = true
	draft.first = 7
	draft.skip = skip
	draft.goodbye = goodbye
	tree.root.add_child(draft)
	var text := ""
	for i in 1800:
		await tree.process_frame
		var saved := SaveSystem.load_state(Game.save_path)
		if saved and saved.has_flag("prologue_done"):
			text = FileAccess.get_file_as_string(Game.save_path)
			break
	T.ok(text != "", "the rehearsal hands over a save")
	draft.free()
	return text


## The whole way on foot: bus, chapel, grave and down to the water.
func _walk_the_funeral(h: Harbour, msg: String) -> void:
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/funeral.json").shots[0]
	for step in data.steps:
		step.beat = 0.01
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	h.add_child(director)
	var report: Dictionary = await director.finished
	T.eq([report.stuck, report.timed_out], [[], []], msg)
	director.queue_free()
	await tree.process_frame


func test_a_rehearsal_funeral_save_continues_to_the_quay():
	for skip in [false, true]:
		var msg := "skipped" if skip else "played"
		var goodbye := 1 if skip else 0
		_begin()
		var text := await _rehearse(skip, goodbye)
		_end()
		_begin(skip)
		_write(text)
		var h := await _continue()
		_check_funeral(h, msg, MEMORIES[goodbye])
		T.ok(h.get_node("World/Bus").visible and Game.busy, msg + ": the bus is just leaving")
		await _walk_the_funeral(h, msg)
		T.eq(Game.state.map, "harbour", msg)
		var saved := SaveSystem.load_state(SAVE)
		for flag in ["bus_arrived", "service_done", "farewell", "told_ada", "intro_done", MEMORIES[goodbye]]:
			T.ok(saved.has_flag(flag), "%s: %s" % [msg, flag])
		for flag: String in saved.flags:
			T.ok(flag != "draft" and not flag.begins_with("d_"), "%s: left %s behind" % [msg, flag])
		# And once more, with the opening well behind them.
		h = await _continue()
		T.ok(h.map_id == "harbour" and not h.dialogue.is_open() and not Game.busy, msg + ": no scene repeats")
		_end()


func test_the_rehearsal_can_carry_on_in_chapter_one():
	_begin()
	var draft = load("res://tools/draft/draft.gd").new()
	draft.name = "Draft"
	draft.auto = true
	draft.resume = true
	# An early rehearsal's save, part of the way into Chapter 1.
	var state := GameStateData.new()
	state.party.append(Creature.create("wick", 13))
	for flag in ["prologue_done", "miss_pups", "d_auto_low", "draft", "bus_arrived", "service_done", "farewell", "intro_done"]:
		state.set_flag(flag)
	state.case_file.add_clue("keepers_lamp")
	state.map = "harbour"
	state.position = Vector3(-11, 0, 1)
	T.eq(SaveSystem.save(state, draft._auto_path()), OK)
	tree.root.add_child(draft)
	await tree.scene_changed
	await tree.process_frame
	var h := tree.current_scene as Harbour
	T.eq(h.map_id, "harbour")
	T.ok(h.rook.position.distance_to(Vector3(-11, 0, 1)) < 0.1 and not h.dialogue.is_open() and not Game.busy)
	var saved := SaveSystem.load_state(draft._auto_path())
	T.eq([saved.party[0].level, saved.case_file.clues, _answers(saved)], [13, ["keepers_lamp"], ["miss_pups"]])
	T.ok(saved.has_flag("intro_done") and not saved.has_flag("draft") and not saved.has_flag("d_auto_low"))
	T.ok(Game.story.phone_memory.any(func(op): return op.get("text", "") == "I don't remember hanging up."), "the rehearsal's words")
	for i in 120:
		if not is_instance_valid(draft):
			break
		await tree.process_frame
	T.ok(not is_instance_valid(draft), "the rehearsal steps aside")
	_end()


func test_an_old_unmarked_rehearsal_starts_again_instead():
	_begin()
	var draft = load("res://tools/draft/draft.gd").new()
	draft.name = "Draft"
	draft.auto = true
	draft.resume = true
	_write(OPENING["bus stop"] % REST)
	DirAccess.copy_absolute(SAVE, draft._auto_path())
	tree.root.add_child(draft)
	draft.set_physics_process(false)
	for i in 600:
		if draft.room and is_instance_valid(draft.room) and draft.room.dialogue.is_open():
			break
		await tree.process_frame
	T.eq([draft.part, draft.room.map_id], [1, "cottage"])
	T.ok("Five in the morning" in draft.room.dialogue._plain)
	draft.free()
	_end()


func test_rehearsal_checkpoints_restart_the_part_with_one_goodbye():
	var rooms := ["cottage", "cottage", "churchyard", "laundry", "city", "flat", "churchyard"]
	for part in range(1, 8):
		_begin()
		var draft = load("res://tools/draft/draft.gd").new()
		draft.name = "Draft"
		draft.auto = true
		draft.resume = true
		var state := GameStateData.new()
		state.party.append(Creature.create("wick", 12))
		state.map = "bedroom"
		state.set_flag("morning_began")
		state.looked = {"morning_ada_note": 12345}
		for flag in ["draft", "d_part_%d" % part, "d_sitting", "miss_pups"]:
			state.set_flag(flag)
		T.eq(SaveSystem.save(state, draft._auto_path()), OK)
		tree.root.add_child(draft)
		draft.set_physics_process(false)
		for i in 600:
			if draft.room and is_instance_valid(draft.room):
				break
			await tree.process_frame
		T.eq(draft.part, part)
		T.eq(draft.room.scene_file_path.get_file().get_basename(), rooms[part - 1])
		T.ok(not Game.state.has_flag("d_sitting"))
		T.eq(_answers(Game.state), ["miss_pups"] if part > 3 else [])
		var saved := SaveSystem.load_state(draft._auto_path())
		T.ok(saved.has_flag("d_part_%d" % part))
		T.eq(_answers(saved), _answers(Game.state))
		if part > 2:
			T.ok(saved.has_flag("morning_began"))
			T.eq(saved.looked, state.looked)
		if part in [5, 6]:
			var folder := "wick_city" if part == 5 else "wick"
			T.eq(draft.room.wick.frames_dir, "res://art/world/chars/" + folder)
		draft.free()
		_end()
