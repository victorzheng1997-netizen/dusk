extends RefCounted

const SAVE := "user://test_departure.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_path := Game.save_path
var old_busy := Game.busy


func _near(a: float, b: float, msg := "") -> void:
	T.ok(absf(a - b) < 0.002, "%s: %s is not %s" % [msg, a, b])


func _start() -> void:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	Game.state.set_flag("prologue_pending")
	Game.state.set_flag("funeral_pending")
	T.eq(Game.travel("cottage", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed


func _finish() -> void:
	tree.current_scene.free()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy


func _read(box: DialogueBox, choice := 0) -> void:
	for i in 80:
		if not box.is_open():
			return
		if box.choice_pending():
			box.choose(choice)
		else:
			box.advance()
	T.ok(false, "unclosed memory")


func test_prologue_walk_to_bus_and_back_to_present():
	await _start()
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/prologue.json").shots[0]
	for step in data.steps:
		if step.has("talk"):
			step.beat = 0.01
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	T.eq(Game.state.map, "churchyard")
	T.ok(Game.state.has_flag("miss_ada") and Game.state.has_flag("prologue_done"))
	T.ok(not Game.state.has_flag("prologue_pending"))
	T.ok(tree.current_scene.wick.visible)
	_read(tree.current_scene.dialogue)
	T.ok(Game.state.has_flag("bus_arrived"))
	T.ok(SaveSystem.load_state(SAVE).has_flag("miss_ada"))
	_finish()


func test_prologue_continue_keeps_tickets_and_never_enters_the_present_day_house():
	await _start()
	var h := tree.current_scene as Harbour
	_read(h.dialogue)
	T.ok(not h.wick.visible and not MapPassage.available("morning_bus"))
	for spot in h.triggers():
		T.ok(spot.dlg_label.begins_with("morning_") and Game.story.has(spot.dlg_label), spot.dlg_label)
	h.dialogue_requested.emit("morning_ada_tea")
	_read(h.dialogue)
	T.ok(Game.continue_game())
	T.eq(Game.travel("cottage",Game.state.position,Game.state.facing),OK)
	await tree.scene_changed
	h = tree.current_scene
	T.ok(not h.dialogue.is_open() and not Game.busy)
	T.ok(MapPassage.available("morning_bus"))
	T.ok(not Game.state.has_flag("homecoming"))
	T.eq(Game.state.case_file.clues, [])
	_finish()


func test_departure_choice_survives_reload_and_changes_the_kitchen_once():
	var replies := []
	for choice in 3:
		var state := GameStateData.new()
		var runner := DlgRunner.new(Game.story, state)
		T.ok(runner.start("morning_goodbye"))
		for i in 96:
			if not runner.is_active():
				break
			var event := runner.next()
			if event.t == "choice":
				runner.choose(choice if event.options.size() == 3 else 1)
		T.ok(not runner.is_active())
		state = GameStateData.from_dict(state.to_dict())
		T.ok(state.has_flag(["miss_kettle", "miss_pups", "miss_ada"][choice]))
		runner = DlgRunner.new(Game.story, state)
		T.ok(runner.start("ada_tea"))
		runner.next()
		var first := runner.next()
		T.ok(state.has_flag("kettle_memory"))
		T.ok(not replies.has(first.text))
		replies.append(first.text)
		for i in 12:
			if not runner.is_active():
				break
			runner.next()
		T.ok(runner.start("ada_tea"))
		runner.next()
		T.ok(runner.next().text != first.text)


## The memory's own stop, with everyone in place and the curtain up.
func _at_stop() -> Harbour:
	await _start()
	Game.state.set_flag("packed_ticket")
	T.eq(Game.travel("churchyard", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	return tree.current_scene


func _lines(choices: Array) -> Array:
	# [beat, line] for everything the player reads, at a chosen pace.
	var h := tree.current_scene as Harbour
	var memory := h.get_node("Prologue")
	var out := []
	for i in 80:
		if not h.dialogue.is_open():
			return out
		if h.dialogue.choice_pending():
			h.dialogue.choose(choices.pop_front())
			continue
		if memory.beat == "departure" and not h.dialogue.in_beat():
			T.ok(h.dialogue._cast[false].ends_with("puppy_wick_curious.png"), "Ada stays at the bus stop")
		if memory.beat == "tip" and not h.dialogue.in_beat():
			T.ok(h.dialogue._cast[false].ends_with("puppy_wick_eager.png"))
		var line := [memory.beat, h.dialogue.in_beat()]
		if out.is_empty() or out[-1] != line:
			out.append(line)
		h.dialogue.advance()
	T.ok(false, "unclosed goodbye")
	return out


func test_memory_is_a_sunny_morning_and_the_present_keeps_its_night():
	await _start()
	var h := tree.current_scene as Harbour
	T.eq(h.rook.frames_dir, "res://art/world/chars/young_rook")
	for window in ["WestWindow", "EastWindow"]:
		var pane := h.get_node("World/" + window) as Sprite3D
		T.ok(pane.texture.resource_path.ends_with("/day_window.png"), window)
		var light := h.get_node("Lights/" + window) as OmniLight3D
		T.ok(light.light_color.r > light.light_color.b, "warm " + window)
		T.ok(light.get_node("Sun").light_energy > 0.0)
	for lamp in ["DeskLight", "TeaLight", "StairLight"]:
		T.ok(not h.get_node("Lights/" + lamp).visible, lamp)
	# Hold the memory's scene so any shared resource would still be loaded.
	var night: PackedScene = load(Game.map_path("cottage"))
	var later := night.instantiate()
	for window in ["WestWindow", "EastWindow"]:
		T.ok(later.get_node("World/" + window).texture.resource_path.ends_with("/cottage_window.png"), window)
	T.ok(not later.get_node("Environment").environment == h.get_node("Environment").environment)
	later.free()
	T.eq(Game.travel("churchyard", Vector3.INF, Vector2.DOWN), OK)
	await tree.scene_changed
	h = tree.current_scene
	T.eq(h.rook.frames_dir, "res://art/world/chars/young_rook")
	T.ok(not h.wick.visible and h.get_node("World/Bus").visible)
	T.eq(h.get_node("World/Bus").material_override.get_shader_parameter("self_glow"), 0.0)
	T.ok(not h.get_node("World/Ada").visible, "Ada has no grave yet")
	var hill: PackedScene = load(Game.map_path("churchyard"))
	later = hill.instantiate()
	_near(later.get_node("World/Bus").material_override.get_shader_parameter("self_glow"), 0.6)
	_near(later.get_node("Grade/Rect").material.get_shader_parameter("vignette"), 0.32)
	T.ok(later.get_node("Environment").environment.fog_enabled)
	later.free()
	_finish()


func test_ticket_acting_lets_go_before_rook_walks():
	await _start()
	var h := tree.current_scene as Harbour
	var memory := h.get_node("Prologue")
	_read(h.dialogue)
	T.eq([memory.beat, h.rook.pose, h.rook.pose_facing], ["receipt", "", ""])
	h.dialogue_requested.emit("morning_ada_tea")
	T.eq(memory.beat, "found")
	await tree.physics_frame
	await tree.physics_frame
	T.ok(h.rook.input_override != null, "Rook steps up to the table first")
	for i in 90:
		await tree.physics_frame
		if h.rook.pose == "table":
			break
	T.eq(h.rook.pose, "table", "then stands to it with both hands")
	var tea := h.get_node("World/Tea") as Node3D
	T.ok(absf(h.rook.position.x - tea.position.x) < 0.5 and h.rook.position.z < 2.1, "beside the teapot at the edge: %s" % h.rook.position)
	T.eq(h.rook.input_override, null)
	memory.land()
	T.eq(h.rook.pose, "ticket")
	_read(h.dialogue)
	T.eq([memory.beat, h.rook.pose, h.rook.pose_facing], ["pocket", "", ""])
	_finish()


func test_ada_stands_on_the_stairs_in_view_from_every_place_rook_searches():
	await _start()
	var h := tree.current_scene as Harbour
	var memory := h.get_node("Prologue")
	var ada: Sprite3D = memory.ada
	T.ok(ada != null and ada.is_visible_in_tree(), "Ada is in the house while she talks")
	if ada == null:
		_finish()
		return
	T.eq([ada.get_meta("frame"), ada.flip_h], ["idle_right_0", true], "she faces Rook")
	var rig := h.get_node("CameraRig") as CameraRig
	var cam := rig.get_node("Camera") as Camera3D
	# Opening mark, dresser, desk, coat, chair, table, front door, stairs.
	for at: Vector3 in [h.rook.position, Vector3(-5, 0, -2), Vector3(-1.95, 0, -1.6), Vector3(0.34, 0, -2.4), Vector3(2.13, 0, -1.4), Vector3(-4.24, 0, 2.35), Vector3(0, 0, 2.79), Vector3(5, 0, 1)]:
		h.rook.position = at
		rig.global_position = rig._goal()
		var screen := func(p: Vector3) -> Vector2:
			var local := cam.global_transform.affine_inverse() * p
			var scale := 180.0 / (tan(deg_to_rad(cam.fov) * 0.5) * -local.z)
			return Vector2(320 + local.x * scale, 180 - local.y * scale)
		var feet := screen.call(ada.global_position) as Vector2
		var head := screen.call(ada.global_position + Vector3.UP * 1.69) as Vector2
		T.ok(head.y > 4.0 and feet.x < 620.0, "Rook at %s: head %s" % [at, head])
		T.ok(feet.y < 164.0, "Rook at %s: boots %s clear her portrait" % [at, feet])
	h.rook.position = Vector3(5, 0, 1)
	h.rook.moved.emit(h.rook.position)
	T.eq(ada.get_meta("frame"), "idle_down_0", "she looks down at Rook below her")
	_finish()


func test_ada_goes_upstairs_once_rook_has_the_tickets():
	await _start()
	var h := tree.current_scene as Harbour
	var memory := h.get_node("Prologue")
	T.ok(memory.ada != null, "Ada is in the house")
	if memory.ada == null:
		_finish()
		return
	_read(h.dialogue)
	T.ok(memory.ada.visible)
	var from: Vector3 = memory.ada.position
	h.dialogue_requested.emit("morning_ada_tea")
	T.ok(memory.ada.visible, "she stays for her last line")
	_read(h.dialogue)
	T.ok(memory.ada.visible, "she walks, she never blinks out")
	memory._climb.custom_step(0.5)
	T.ok(memory.ada.position.y > from.y and memory.ada.position.z < from.z)
	T.ok(memory.ada.get_meta("frame").begins_with("walk_up"))
	memory._climb.custom_step(60.0)
	T.ok(not memory.ada.visible)
	# Coming back to this save finds her already upstairs.
	T.ok(Game.continue_game())
	T.eq(Game.travel("cottage", Game.state.position, Game.state.facing), OK)
	await tree.scene_changed
	T.ok(tree.current_scene.get_node("Prologue").ada == null)
	_finish()


func test_the_puppy_has_her_own_portrait_when_rook_talks_to_her():
	var h := await _at_stop()
	var box := h.dialogue
	var seen := {}
	for i in 80:
		if not box.is_open() or "Want up" in box._plain and not box.in_beat():
			break
		if box.choice_pending():
			box.choose(0)
		else:
			box.advance()
		if not box.in_beat() and box._speaker != "":
			seen[box._plain] = box._cast.get(false, "")
	for line: String in seen:
		var puppy: bool = "puppy_wick" in seen[line]
		T.eq(puppy, line.begins_with("Hi, sweetheart") or line.begins_with("Want up"), line)
		if line.begins_with("Hi, sweetheart"):
			T.ok(seen[line].ends_with("puppy_wick_happy.png"), seen[line])
	T.ok("Want up" in box._plain, "reached the ride")
	T.ok(box._cast[false].ends_with("puppy_wick_curious.png"))
	# She is the one being spoken to, so she never sits in the dark.
	if box._swap and box._swap.is_valid():
		box._swap.custom_step(1.0)
	T.eq(box._slots[false].modulate, Color.WHITE)
	_finish()


func test_reveal_and_shutter_run_without_text_or_input():
	var h := await _at_stop()
	var box := h.dialogue
	var memory := h.get_node("Prologue")
	T.ok(box.in_beat() and not box._root.visible and Game.busy)
	for i in 210:
		if not box.in_beat():
			break
		await tree.process_frame
	T.eq(memory.beat, "boot")
	T.ok(box._root.visible and "ticket" in box._plain)
	for i in 20:
		if memory.beat == "photograph":
			break
		box.advance()
	T.ok(box.in_beat() and not box._root.visible)
	var flashed := false
	for i in 115:
		flashed = flashed or memory._shade.modulate.a > 0.1
		if not box.in_beat():
			break
		await tree.process_frame
	T.ok(flashed, "shutter plays before the question")
	T.eq(memory.beat, "ask")
	T.ok(box._root.visible and not box.choice_pending())
	_finish()


func test_every_goodbye_line_arrives_with_its_own_gesture():
	# Match the performance to the UI, independently of the wording.
	var branches := [
		[["kettle", false], ["kettle_out", false]],
		[["four", false], ["tip", true], ["tip", false]],
		[["fuss", true], ["joke", false]],
	]
	for answer in 3:
		var h := await _at_stop()
		T.ok(h.dialogue.is_open(), "the stop starts the goodbye on arrival")
		var expected := [
			["set_down", true], ["ears", true], ["boot", false], ["smooth", true],
			["lift", true], ["lift", false], ["camera", false], ["photograph", true], ["ask", false],
		]
		expected.append_array(branches[answer])
		expected.append_array([["money", false], ["tickets", true], ["teach", false],
			["tried", false], ["departure", true], ["departure", false]])
		if answer % 2 == 1:
			expected.append(["paw", true])
		expected.append_array([["taps", true], ["sleep", true], ["years", true], ["years", false]])
		T.eq(_lines([answer, answer % 2]), expected)
		# The final line starts a root-level MapPassage. Let it finish before
		# freeing the map or its pending travel will replace the next test's scene.
		for tick in 120:
			if not tree.root.has_node("MapPassage"):
				break
			await tree.process_frame
		T.ok(not tree.root.has_node("MapPassage"), "return trip finished")
		T.ok(Game.state.has_flag("prologue_done") and not tree.current_scene.has_node("Prologue"))
		T.ok(Game.state.has_flag(["miss_kettle", "miss_pups", "miss_ada"][answer]))
		_finish()


func test_goodbye_gestures_land_where_the_hands_are():
	var h := await _at_stop()
	var memory := h.get_node("Prologue")
	var at := h.rook.position
	# Skipping ahead must leave each prop resting, never halfway.
	T.eq(memory.beat, "set_down")
	T.ok(memory.basket.position.y > 0.2, "Ada still holds it")
	memory.play("ears")
	_near(memory.basket.position.y, 0.0)
	T.eq([memory.ada.get_meta("frame"), memory.pup.get_meta("frame")], ["tie", "peek"])
	memory.land()
	T.eq([memory.ada.get_meta("frame"), memory.pup.get_meta("frame")], ["idle_right_0", "idle_down_0"])
	T.ok(memory.ada.flip_h, "Ada faces Rook")
	memory.play("lift")
	memory.play("camera")
	memory.play("photograph")
	T.eq(memory.ada.get_meta("frame"), "camera")
	memory.land()
	T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["hold", "held"])
	var feet: Vector3 = memory.pup.global_position - at
	_near(feet.x, 28.0 / 64.0)
	_near(feet.y, 56.0 / 64.0)
	_near(memory._shade.modulate.a, 0.0)
	memory.play("ask")
	memory.land()
	_near(memory.pup.position.y, 19.0 / 64.0)
	memory.play("tip")
	memory._tween.custom_step(0.35)
	T.ok(memory.basket.rotation.z > 0.2, "towards Rook's shin")
	T.eq(h.rook.pose, "reach")
	memory.land()
	_near(memory.basket.rotation.z, 0.0)
	memory.play("departure")
	memory._tween.custom_step(0.5)
	T.eq(memory.ada.get_meta("frame"), "wave")
	T.ok(not h.rook.visible and not memory.basket.visible)
	memory.land()
	T.ok(h.rook.visible and memory.basket.visible and h.get_node("World/Bus").position.x < -20.0)
	T.ok(h.rook.position.distance_to(at) > 20.0, "aboard")
	_finish()


func test_two_taps_bring_the_puppy_up_then_nine_years_pass_in_the_same_place():
	var h := await _at_stop()
	var memory := h.get_node("Prologue")
	memory.play("departure")
	memory.land()
	var seat := h.rook.position
	var windows: Array[ShaderMaterial] = []
	for panel in memory.ride.get_node("Wall").get_children():
		if panel.position.y > 0:
			windows.append(panel.material_override)
			T.ok(not panel.material_override.get_shader_parameter("night"))
			_near(panel.material_override.get_shader_parameter("offset_px"), panel.position.x * WorldScale.TEXELS_PER_METRE)
	T.eq(windows.size(), 3)
	h.dialogue.request_sound.emit("two_taps")
	var taps := 0
	var last := ""
	for i in 120:
		memory._tween.custom_step(1.0 / 60.0)
		if h.rook.pose == "tap" and last != "tap":
			taps += 1
			_near(memory.pup.position.y, 19.0 / 64.0, "she waits for both")
		last = h.rook.pose
		if not memory._tween.is_valid() or not memory._tween.is_running():
			break
	T.eq(taps, 2)
	T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["lift", "held"])
	memory.play("sleep")
	T.eq([h.rook.pose, memory.pup.get_meta("frame")], ["tap", "sleep"])
	memory.play("years")
	memory.land()
	T.eq(h.rook.frames_dir, "res://art/world/chars/rook")
	T.eq(h.rook.position, seat)
	for glass in windows:
		T.ok(glass.get_shader_parameter("night"))
	T.ok(h.wick.visible and not memory.basket.visible)
	_finish()


func test_puppy_light_tracks_the_painted_candle_in_both_directions():
	var h := await _at_stop()
	var memory := h.get_node("Prologue")
	var pup: Sprite3D = memory.pup
	for frame in ["idle_down_0", "idle_right_0", "peek", "paw", "held", "sleep"]:
		for left in [false, true]:
			memory._look(pup, frame, left)
			var image := pup.texture.get_image()
			var tip: Vector3 = memory.flame.position * WorldScale.TEXELS_PER_METRE
			var x := floori(image.get_width() * 0.5 + (-tip.x if pup.flip_h else tip.x))
			var y := floori(image.get_height() - memory.FOOT_PX - tip.y)
			T.eq(image.get_pixel(x, y).to_html(), "f8c786ff", "%s left=%s" % [frame, left])
	_finish()


func test_everyone_stays_in_frame_and_clear_of_the_words():
	var h := await _at_stop()
	var memory := h.get_node("Prologue")
	var rig := h.get_node("CameraRig") as CameraRig
	var cam := rig.get_node("Camera") as Camera3D
	# Project by hand. Physics interpolation keeps unproject_position on the
	# last drawn transform, and nothing draws in a headless test.
	var screen := func(p: Vector3) -> Vector2:
		var local := cam.global_transform.affine_inverse() * p
		var scale := 180.0 / (tan(deg_to_rad(cam.fov) * 0.5) * -local.z)
		return Vector2(320 + local.x * scale, 180 - local.y * scale)
	for cue in ["set_down", "ears", "smooth", "lift", "camera", "photograph", "ask", "kettle", "four", "tip", "fuss", "money", "tickets", "teach", "departure", "paw", "taps", "sleep", "years"]:
		memory.play(cue)
		memory.land()
		if rig._swing_tween.is_running():
			rig._swing_tween.custom_step(1.0)
		var cast := [h.rook]
		if cue not in ["departure", "paw", "taps", "sleep", "years"]:
			cast.append(memory.ada)
		if cue == "years":
			cast.append(h.wick)
		else:
			cast.append(memory.pup)
		for who: Node3D in cast:
			var tall := 0.6 if who in [memory.pup, h.wick] else 1.7
			var feet := screen.call(who.global_position) as Vector2
			var head := screen.call(who.global_position + Vector3.UP * tall) as Vector2
			T.ok(feet.x > 30.0 and feet.x < 610.0, "%s %s x=%d" % [cue, who.name, feet.x])
			T.ok(head.y > 4.0 and feet.y < DialogueLayout.TOP, "%s %s %d to %d" % [cue, who.name, head.y, feet.y])
			if cue in ["ask", "departure"]:
				T.ok(feet.x < 258.0, "%s %s stands clear of the answers, x=%d" % [cue, who.name, feet.x])
	_finish()


func test_confirm_skips_only_one_silent_gesture():
	var h := await _at_stop()
	var box := h.dialogue
	var memory := h.get_node("Prologue")
	Input.action_press("confirm")
	box._process(0.01)
	Input.action_release("confirm")
	T.eq(memory.beat, "set_down")
	await tree.process_frame
	await tree.process_frame
	Input.action_press("confirm")
	await tree.process_frame
	Input.action_release("confirm")
	T.eq(memory.beat, "ears")
	T.ok(box.in_beat() and box.visible_text().is_empty())
	_finish()
