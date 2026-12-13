extends RefCounted
## Part 2 of the rehearsal is the real ticket hunt, three hours after the feed.
## Rook is in Ada's boots by now, and everybody hears where the bus goes.

const YOUNG := "res://art/world/chars/young_rook"
const CITY := "Rook's bus to the city"
const LEASE := "6 Laundry Row"

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


## The rehearsal at part `first`, with the test pressing the keys.
func _begin(first := 2, through := 0) -> Node:
	# The rehearsal replaces labels in the shared story. Give it a copy.
	Game.story = old_story.duplicate()
	var before := tree.current_scene
	var draft = load("res://tools/draft/draft.gd").new()
	draft.auto = true
	draft.first = first
	draft.through = maxi(first, through)
	tree.root.add_child(draft)
	draft.set_physics_process(false)
	for i in 400:
		if is_instance_valid(draft.room) and draft.room != before:
			break
		await tree.process_frame
	return draft


func _curtain_up(draft: Node) -> void:
	for i in 400:
		if draft.shade.modulate.a <= 0.0:
			break
		await tree.process_frame
	await tree.process_frame
	await tree.process_frame


func _finish(draft: Node) -> void:
	# Before its report, which would quit the test run.
	if is_instance_valid(draft):
		draft.free()
	tree.current_scene.free()
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


func _read(box: DialogueBox, choice := 0) -> Array:
	var lines := []
	for i in 80:
		if not box.is_open():
			return lines
		if not box.in_beat() and (lines.is_empty() or lines[-1] != box._plain):
			lines.append(box._plain)
		if box.choice_pending():
			box.choose(choice)
		else:
			box.advance()
	T.ok(false, "unclosed conversation")
	return lines


func _has(lines: Array, words: String) -> bool:
	return lines.any(func(l): return words in l)


func _dressed(draft: Node) -> void:
	var h: Harbour = draft.room
	T.ok(not h.get_node("World/Boots").visible, "the boots aren't by the door as well")
	T.eq(h.rook.frames_dir, YOUNG, "both boots on")
	for spot in h.triggers():
		T.ok(spot.trigger_id != "ada_boots", "nothing to examine where they stood")


func test_confirm_in_the_dark_cannot_skip_where_the_bus_goes():
	var draft := await _begin()
	var box: DialogueBox = draft.room.dialogue
	# Somebody still hammering Confirm from the end of the feed.
	for i in 400:
		if draft.shade.modulate.a <= 0.0:
			break
		Input.action_press("confirm")
		await tree.process_frame
		Input.action_release("confirm")
		await tree.process_frame
	T.ok(CITY in box._plain, "still on the first line, not: " + box._plain)
	# From here Confirm works as usual.
	for i in 12:
		if not CITY in box._plain:
			break
		Input.action_press("confirm")
		await tree.process_frame
		Input.action_release("confirm")
		await tree.process_frame
	T.ok("Want me to walk you" in box._plain, box._plain)
	_finish(draft)


func test_every_answer_hears_about_the_city_without_the_lease():
	for answer in 3:
		var draft := await _begin()
		await _curtain_up(draft)
		var h: Harbour = draft.room
		_dressed(draft)
		T.ok(draft.props.has("Case") and draft.props.Case.visible, "the suitcase from the feed is still by the door")
		var lines := _read(h.dialogue, answer)
		T.ok(CITY in lines[0], lines[0])
		# Straight to the teapot, past the desk with the lease on it.
		h.dialogue_requested.emit("morning_ada_tea")
		lines.append_array(_read(h.dialogue))
		T.ok(not _has(lines, LEASE))
		T.ok(Game.state.has_flag("packed_ticket") and MapPassage.available("morning_bus"))
		_dressed(draft)
		_finish(draft)


func test_looking_twice_never_finds_the_tickets_or_the_morning_again():
	var draft := await _begin()
	await _curtain_up(draft)
	var h: Harbour = draft.room
	var heard := _read(h.dialogue)
	# Out of the door too soon, then everything in the room.
	h.dialogue_requested.emit("morning_bus")
	T.ok(_has(_read(h.dialogue), "forgetting your ticket"))
	T.ok(not MapPassage.available("morning_bus"))
	h.dialogue_requested.emit("morning_ada_note")
	T.ok(_has(_read(h.dialogue), LEASE), "the lease names the street")
	h.dialogue_requested.emit("morning_ada_cups")
	T.ok(_has(_read(h.dialogue), "This morning's bottles"), "Rook fed them at five")
	h.dialogue_requested.emit("morning_ada_tea")
	T.ok(_has(_read(h.dialogue), "Two bus tickets"))
	for label in ["morning_ada_tea", "morning_ada_note", "morning_ada_cups", "morning_ada_coat", "morning_ada_chair", "morning_go_up"]:
		h.dialogue_requested.emit(label)
		var again := _read(h.dialogue)
		T.ok(_has(again, "Both tickets are in Rook's pocket"), label)
		T.ok(not _has(again, "Two bus tickets") and not _has(again, "Who's coming with me"), label)
		_dressed(draft)
	T.ok(CITY in heard[0])
	_finish(draft)


## Keys 1 to 7 are the only way back into the kitchen.
func test_coming_back_to_the_kitchen_starts_one_clean_morning():
	for from in [1, 2, 3]:
		var draft := await _begin(from)
		if from == 2:
			await _curtain_up(draft)
			_read(draft.room.dialogue)
		draft.free()
		Game.busy = false
		draft = await _begin(2)
		await _curtain_up(draft)
		var h: Harbour = draft.room
		T.eq(tree.current_scene, h)
		T.eq(h.map_id, "cottage")
		_dressed(draft)
		T.eq(h.find_children("Prologue*", "", false, false).size(), 1)
		T.ok(not Game.state.has_flag("packed_ticket") and not Game.state.has_flag("morning_began"))
		T.eq(_read(h.dialogue).filter(func(l): return CITY in l).size(), 1, "one opening")
		T.ok(not h.dialogue.is_open() and not Game.busy)
		_finish(draft)


func test_the_hunt_ends_at_the_door_and_the_goodbye_follows():
	var draft := await _begin(2, 3)
	await _curtain_up(draft)
	var h: Harbour = draft.room
	_read(h.dialogue)
	h.dialogue_requested.emit("morning_ada_tea")
	_read(h.dialogue)
	draft.auto = false
	T.ok(draft._can_jump())
	MapPassage.cross(h, "morning_bus")
	T.ok(not draft._can_jump(), "a part jump would race the door")
	draft.auto = true
	# The hunt watches for the door on the rehearsal's own ticks.
	draft.set_physics_process(true)
	for i in 600:
		if draft.part == 3:
			break
		await tree.process_frame
	draft.set_physics_process(false)
	T.eq(draft.part, 3, "through the door")
	T.ok(not tree.root.has_node("MapPassage"), "the passage has finished")
	for i in 400:
		if is_instance_valid(draft.room) and draft.room != h and draft.room.dialogue.is_open():
			break
		await tree.process_frame
	h = tree.current_scene
	T.eq(h.map_id, "churchyard")
	T.eq(draft.room, h)
	T.ok(h.has_node("Memory") and not h.has_node("Prologue"), "only the rehearsal's goodbye")
	T.eq(h.get_node("Memory").beat, "set_down")
	T.eq(h.rook.frames_dir, YOUNG)
	T.ok(Game.state.has_flag("packed_ticket"))
	_finish(draft)
