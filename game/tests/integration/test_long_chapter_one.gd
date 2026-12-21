extends RefCounted
## The longer opening's save, played on into Chapter 1. The player quits and
## chooses Continue wherever control comes back. The calls they heard and the
## goodbye they gave have to last as far as the cottage.

const SAVE := "user://test_long_chapter_one.json"
const MEMORIES := ["miss_kettle", "miss_pups", "miss_ada"]
const KETTLE := ["so I could hear that rattle", "all those paws on the stairs", "I called Ada that night"]
const NEW_GRAVE := "I never told you what Wick did last Sunday."
const NEW_QUAY := "I don't remember hanging up."

var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy
var old_story := Game.story


func _begin() -> void:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()


func _end() -> void:
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	if tree.current_scene:
		tree.current_scene.free()
	for tail in ["", ".tmp", ".finished", ".finished.tmp"]:
		if FileAccess.file_exists(SAVE + tail):
			DirAccess.remove_absolute(SAVE + tail)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	Game.story = old_story


## Quit and start the game again. Nothing but the save and the launch flag
## survives, so the story goes back to the one that was loaded at launch.
func _title(item := "Continue") -> Harbour:
	if tree.current_scene:
		tree.current_scene.free()
	for node in tree.root.get_children():
		if node is MapPassage:
			node.free()
	Game.busy = false
	Game.state = GameStateData.new()
	Game.story = old_story
	tree.change_scene_to_file("res://ui/title_screen.tscn")
	await tree.scene_changed
	tree.current_scene.choose(item)
	if item == "New Game" and tree.current_scene.confirming():
		tree.current_scene.choose("Yes")
	await tree.scene_changed
	await tree.process_frame
	return tree.current_scene as Harbour


func _settled(old_id: int) -> Harbour:
	for i in 900:
		var h := tree.current_scene as Harbour
		if h and h.get_instance_id() != old_id and not tree.root.has_node("MapPassage"):
			return h
		await tree.process_frame
	T.ok(false, "the next place never opened")
	return tree.current_scene as Harbour


func _cross(h: Harbour, door: String) -> Harbour:
	T.ok(MapPassage.available(door), door + " opens")
	var id := h.get_instance_id()
	MapPassage.cross(h, door)
	return await _settled(id)


func _heard(h: Harbour, choice := 0) -> Array:
	for i in 300:
		if h.dialogue.is_open():
			break
		await tree.physics_frame
	T.ok(h.dialogue.is_open(), "the scene begins")
	var said := []
	for i in 160:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(choice)
			continue
		if not h.dialogue.in_beat() and (said.is_empty() or said[-1] != h.dialogue._plain):
			said.append(h.dialogue._plain)
		h.dialogue.advance()
	T.ok(not h.dialogue.is_open(), "the conversation ends")
	await tree.process_frame
	return said


## The player can steer, the camera follows, and no scene starts by itself.
func _in_control(h: Harbour, msg: String) -> void:
	for i in 90:
		await tree.physics_frame
	T.ok(not Game.busy and not h.dialogue.is_open(), msg + ": nothing is holding Rook")
	T.ok(h.rig.is_physics_processing() and h.rook.is_physics_processing(), msg + ": camera and Rook run")
	T.eq([h.rook.pose, h.wick.visible], ["", true], msg)
	var best := 0.0
	for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var from := h.rook.position
		h.rook.input_override = way
		for i in 12:
			await tree.physics_frame
		best = maxf(best, from.distance_to(h.rook.position))
	h.rook.input_override = null
	T.ok(best > 0.3, msg + ": Rook walks")


func _face(h: Harbour, label: String) -> void:
	var spot: Trigger = h.triggers().filter(func(t): return t.dlg_label == label)[0]
	# The grave is read from the path side.
	var at := h._footing(h.rook, Vector3(spot.position.x, h.rook.position.y, spot.position.z + 0.9))
	T.ok(at.is_finite(), "room to stand at " + label)
	h.rook.global_position = at
	h.rook.face_toward(Vector3(spot.position.x, at.y, spot.position.z))
	await tree.physics_frame
	T.eq(h._interaction_target().get("label"), label)


func _funeral(choice: int, replay: bool) -> Harbour:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	var flags := ["long_opening", "fed_litter", "morning_began", "packed_ticket", "heard_pike", "prologue_done"]
	# A replay starts from a finished game that gave Ada another answer.
	flags.append(MEMORIES[(choice + 1) % 3] if replay else MEMORIES[choice])
	if not replay:
		flags.append("funeral_pending")
	for flag in flags:
		s.set_flag(flag)
	s.map = "churchyard"
	SaveSystem.save(s, SAVE)
	if not replay:
		return await _title()
	var h := await _title("New Game")
	var feed := h.get_node("Feed")
	for i in 120:
		if feed.replay.can_open():
			break
		await tree.process_frame
	T.ok(feed.replay.open())
	var id := h.get_instance_id()
	feed.replay.picked.emit(choice)
	await _settled(id)
	return await _title()  # Quit while the bus is still leaving.


func test_continue_from_the_funeral_to_the_quay_keeps_the_calls_and_goodbye():
	for choice in 3:
		for replay in [false, true]:
			var msg := "%s%s" % [MEMORIES[choice], " after a replay" if replay else ""]
			_begin()
			var h := await _funeral(choice, replay)
			T.eq(h.map_id, "churchyard", msg)
			T.ok("Greyhallow. There won't be another bus till morning." in await _heard(h), msg)
			await _in_control(h, msg + ", off the bus")
			h = await _title()
			await _in_control(h, msg + ", Continue off the bus")
			T.ok(not MapPassage.available("quay_road"), msg)

			h = await _cross(h, "chapel_door")
			await _heard(h)
			h = await _title()
			await _in_control(h, msg + ", Continue after the service")
			h = await _cross(h, "chapel_out")
			h = await _title()
			await _in_control(h, msg + ", Continue in the churchyard")
			T.ok(not MapPassage.available("quay_road"), msg + ": the grave comes first")

			await _face(h, "ada_grave")
			T.ok(h.interact())
			# Quitting halfway through the grave leaves the whole scene to come.
			h.dialogue.advance()
			h = await _title()
			await _face(h, "ada_grave")
			T.ok(h.interact())
			var said: Array = await _heard(h, choice % 2)
			T.ok(NEW_GRAVE in said, msg + ": %s" % [said])
			T.ok(Game.state.has_flag("sat_with_wick" if choice % 2 else "told_ada"), msg)
			for i in 90:
				await tree.physics_frame
			await _in_control(h, msg + ", after the grave")
			h = await _title()
			await _in_control(h, msg + ", Continue after the grave")

			h = await _cross(h, "quay_road")
			for i in 30:
				if h.dialogue.is_open():
					break
				await tree.process_frame
			T.ok(h.map_id == "harbour" and h.dialogue.is_open(), msg + ": the wreath")
			h = await _title()
			said = await _heard(h)
			T.ok(NEW_QUAY in said and "So who saw her fall?" in said, msg + ": %s" % [said])
			T.ok(not said.any(func(line): return line.begins_with("Remember when Sergeant Pike called?")), msg)
			await _in_control(h, msg + ", on the quay")
			h = await _title()
			await _in_control(h, msg + ", Continue on the quay")

			var saved := SaveSystem.load_state(SAVE)
			T.eq(MEMORIES.filter(saved.has_flag), [MEMORIES[choice]], msg + ": one goodbye")
			T.ok(saved.has_flag("intro_done") and not saved.has_flag("funeral_pending"), msg)
			T.ok(h.dialogue.begin("ada_tea"))
			said = await _heard(h)
			for i in 3:
				T.eq(said.any(func(line): return KETTLE[i] in line), i == choice, msg + ": the kettle remembers")
			_end()
