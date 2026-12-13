extends RefCounted
## Part 3 of the rehearsal borrows the real goodbye. These play the rehearsal's
## own copy: the bus at the kerb, the two new lines, every route and a jump.

const OPENING := ["set_down", "ears", "boot", "show_tickets", "reach_in", "paw_up",
	"smooth", "lift", "camera", "photograph", "ask"]
const ANSWERS := [["kettle", "kettle_out"], ["four", "tip"], ["fuss", "joke"]]
const FLAGS := ["miss_kettle", "miss_pups", "miss_ada"]

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story
var beats := []


## The rehearsal at the stop, with the test pressing Confirm instead of autoplay.
func _start(goodbye := 2, pick := -1) -> Node:
	# The rehearsal replaces labels in the shared story. Give it a copy.
	Game.story = old_story.duplicate()
	var draft = load("res://tools/draft/draft.gd").new()
	draft.auto = true
	draft.first = 3
	draft.through = 3
	# What its own check at the end of the part should expect.
	draft.goodbye = goodbye
	draft.pick = pick
	tree.root.add_child(draft)
	draft.set_physics_process(false)
	for i in 400:
		if draft.room and is_instance_valid(draft.room) and draft.room.has_node("Memory"):
			break
		await tree.process_frame
	beats = []
	draft.room.dialogue.request_pose.connect(func(_who, what): beats.append(what))
	return draft


func _until_open(draft: Node) -> void:
	for i in 400:
		if draft.room.dialogue.is_open():
			return
		await tree.process_frame
	T.ok(false, "the goodbye never started")


func _finish(draft: Node) -> void:
	# Before its report, which would quit the test run.
	draft.free()
	tree.current_scene.free()
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


func test_the_bus_is_waiting_and_the_basket_goes_down_in_view():
	var draft := await _start()
	var bus := draft.room.get_node("World/Bus") as Sprite3D
	var memory: Node = draft.room.get_node("Memory")
	T.ok(bus.visible, "a bus to catch")
	T.ok(absf(bus.position.x - draft.room.rook.position.x) < 3.0, "beside them")
	T.ok(Game.busy, "nobody can walk off behind the curtain")
	await _until_open(draft)
	T.ok(draft.shade.modulate.a < 0.01, "the curtain is up first")
	T.eq(memory.beat, "set_down")
	T.ok(memory.basket.position.y > 0.25, "Ada still holds it")
	_finish(draft)


func test_every_goodbye_and_invitation_lands_on_rapid_confirm():
	for answer in 3:
		for hand in 2:
			var draft := await _start(answer, hand)
			await _until_open(draft)
			var h: Harbour = draft.room
			var box := h.dialogue
			var memory: Node = h.get_node("Memory")
			var lines := []
			var choices := [answer, hand]
			for i in 120:
				if not box.is_open():
					break
				if box.choice_pending():
					box.choose(choices.pop_front())
					continue
				if not box.in_beat() and (lines.is_empty() or lines[-1] != box._plain):
					lines.append(box._plain)
					match box._plain:
						"You bought her a bus ticket?":
							T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["ticket", "idle_right_0"])
						"You said somebody was taking her.":
							T.eq(h.rook.pose, "reach")
						"You are.":
							T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["reach", "paw"])
						"Hi, sweetheart. You're coming with me.":
							T.eq(memory.pup.get_meta("frame"), "held")
				box.advance()
			T.ok(not box.is_open(), "the goodbye ends")
			var expected := OPENING.duplicate()
			expected.append_array(ANSWERS[answer])
			expected.append_array(["money", "tickets", "teach", "tried"])
			if hand == 1:
				expected.append("paw")
			expected.append("sleep")
			T.eq(beats, expected)
			var reveal := lines.find("You bought her a bus ticket?")
			T.eq(lines.slice(reveal, reveal + 4), ["You bought her a bus ticket?",
				"The driver made me.", "You said somebody was taking her.", "You are."])
			T.ok(not lines.any(func(l): return "Nine years later" in l), "the rehearsal goes to Laundry Row")
			for i in 3:
				T.eq(Game.state.has_flag(FLAGS[i]), i == answer, FLAGS[i])
			T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["tap", "sleep"])
			T.ok(h.get_node("World/Bus").position.x < -20.0, "the bus has gone")
			T.ok(absf(memory._shade.modulate.a) < 0.01)
			_finish(draft)


func test_the_bus_crosses_behind_ada_while_she_waves():
	var draft := await _start()
	await _until_open(draft)
	var memory: Node = draft.room.get_node("Memory")
	var bus := draft.room.get_node("World/Bus") as Sprite3D
	var stop := bus.position.x
	memory.play("departure")
	memory._tween.custom_step(0.5)
	T.eq(memory.ada.get_meta("frame"), "wave")
	T.ok(bus.visible and absf(bus.position.x - stop) < 0.5, "she waves at a bus that is still there")
	_finish(draft)


## Keys 1 to 7 jump between parts, and 3 can be pressed at the stop itself.
func test_jumping_to_the_stop_from_the_stop_starts_it_again():
	var draft := await _start()
	await _until_open(draft)
	var old: Harbour = draft.room
	old.get_node("Memory").play("departure")
	old.get_node("Memory").land()
	draft.free()
	Game.busy = false
	draft = await _start()
	T.ok(tree.current_scene.get_node("Memory") == draft.room.get_node("Memory"))
	T.eq(tree.current_scene.find_children("Memory*", "", false, false).size(), 1, "one Ada")
	T.ok(draft.room.rook.position.y < 1.0, "back on the cobbles")
	await _until_open(draft)
	T.eq(draft.room.get_node("Memory").beat, "set_down")
	_finish(draft)
