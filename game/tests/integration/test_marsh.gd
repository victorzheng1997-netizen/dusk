extends RefCounted

const NAV := preload("res://tests/harbour_nav.gd")
const SAVE := "user://marsh_checks.json"
var tree := Engine.get_main_loop() as SceneTree
var old_state := Game.state
var old_busy := Game.busy
var old_path := Game.save_path


func _start() -> void:
	Game.new_game()
	Game.busy = false
	Game.save_path = SAVE
	Game.state.set_flag("intro_done")
	Game.state.set_flag("lad_gone")
	Game.state.case_file.add_clue("working_late")


func _clean() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.state = old_state
	Game.save_path = old_path
	Game.busy = old_busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func test_crossing_and_continuing():
	_start()
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/marsh.json").shots[0]
	Game.state.set_flag("homecoming")
	Game.state.case_file.add_clue("ada_note")
	# Start after the first lad and the cottage. From there
	# Gull, both friendships, the gate and the deduction must be earned.
	data.steps = data.steps.slice(3)
	for step in data.steps:
		for op in ["set_flags", "clear_flags", "teleport", "add_clues", "dialogue"]:
			T.ok(not step.has(op), "earn each step")
		step.beat = 0.01
		if step.has("battle"):
			step.text_time = 0.01
			step.timeout = 90.0
	T.eq(Game.travel("harbour", Vector3(18.4,0,1.6), Vector2.RIGHT), OK)
	await tree.scene_changed
	var director := ShotDirector.new()
	director.shot_data = data
	director.quit_on_finish = false
	tree.current_scene.add_child(director)
	var report: Dictionary = await director.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	director.queue_free()
	T.ok(not Game.busy)
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.map, "marsh")
	T.eq(saved.party.map(func(c): return c.species_id), ["wick", "gull", "tinclaw", "haarmoth"])
	T.eq(saved.case_file.deductions, ["d_shift"])
	for f in ["marsh_arrived", "tinclaw_befriended", "haarmoth_befriended", "gate_open",
			"marsh_gate_won", "marsh_star", "stayed_at_star", "ded_shift"]:
		T.ok(saved.has_flag(f), f)
	tree.current_scene.free()
	Game.new_game()
	T.ok(Game.continue_game())
	T.eq(tree.change_scene_to_file(Game.map_path(Game.state.map)), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	T.ok(not h.dialogue.is_open() and not Game.busy)
	T.ok(h.rook.position.distance_to(saved.position) < 0.06)
	T.ok(h.npcs().all(func(n): return not n.visible))
	_clean()


func test_gate_and_all_walkable_footing():
	_start()
	for opened in [false, true]:
		Game.state.set_flag("gate_open", opened)
		var h: Harbour = load(Game.map_path("marsh")).instantiate()
		h.run_dialogue = false
		tree.root.add_child(h)
		await tree.physics_frame
		await tree.physics_frame
		var nav := NAV.new(h, h.rook.position)
		T.ok(nav.ground.size() > 2200, "cross the boardwalk")
		T.eq(nav.pockets(), [])
		for npc in h.npcs():
			if npc.visible:
				T.ok(not nav.spots_for(npc).is_empty(), npc.dlg_label)
		for spot in h.triggers():
			T.eq(not nav.spots_for(spot).is_empty(), opened or spot.dlg_label not in ["tide_staff", "works_path"], spot.dlg_label)
		for cell in nav.ground:
			T.ok(h._footing(h.rook, nav.point(cell)).is_finite(), str(cell))
		if not opened:
			var slim := NAV.new(h, h.rook.position, NAV.SLIM)
			T.ok(slim.spots_for(h.get_node("Triggers/TideStaff")).is_empty(), "no squeezing past Ferris")
		h.free()
	_clean()


func _encounter(h: Harbour, leave := false) -> void:
	T.ok(h.interact())
	for i in 2400:
		if not h.dialogue.is_open():
			break
		if h.battle.pending() and leave:
			T.ok(h.battle.leave())
		elif h.dialogue.choice_pending():
			h.dialogue.choose(0)
		else:
			h.dialogue.advance()
		await tree.process_frame
	T.ok(not Game.busy and not h.dialogue.is_open(), "control returned")


func test_ferris_uses_reserve_on_loss_and_allows_retry():
	_start()
	Game.state.set_flag("marsh_arrived")
	# A finished harbour save can predate the lad's notebook entry.
	Game.state.case_file = CaseFile.new()
	Game.state.party.append(Creature.create("gull", 10))
	Game.state.party.append(Creature.create("tinclaw", 10))
	for c in Game.state.party:
		c.hp = 1
	T.eq(Game.travel("marsh", Vector3(16.95,0,2), Vector2.RIGHT), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	var poses := []
	h.stage.pose_reached.connect(func(p): poses.append(p))
	h.battle.autoplay = "lose"
	h.battle.text_time = 0
	await _encounter(h)
	T.ok("sent_tinclaw" in poses, "mandatory replacement")
	T.ok(h.get_node("World/Chain").visible and not Game.state.has_flag("gate_open"))
	for c in Game.state.party:
		T.eq(c.hp, c.max_hp())
	h.battle.autoplay = "win"
	await _encounter(h)
	T.ok(Game.state.has_flag("gate_open"))
	T.ok(not h.get_node("World/Chain").visible)
	T.ok(Game.state.case_file.has_clue("punch_cards"))
	T.eq(Game.make_deduction("working_late", "punch_cards"), "d_shift")
	_clean()


func test_leave_then_return_to_the_quay():
	_start()
	Game.state.set_flag("marsh_arrived")
	Game.state.set_flag("quay_steps_searched")
	Game.state.party[0].hp = 7
	T.eq(Game.travel("marsh", Vector3(-12.55,0,3.3), Vector2.RIGHT), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	h.battle.text_time = 0.01
	await _encounter(h, true)
	T.ok(h.find_npc("wild_tinclaw").visible)
	T.eq(Game.state.party[0].hp, 7)
	T.eq(Game.state.party.size(), 1)
	h.rook.position = Vector3(-17.15,0,2)
	h.rook.face_toward(Vector3(-18,0,2))
	T.ok(h.interact())
	for i in 120:
		await tree.process_frame
		if tree.current_scene and tree.current_scene != h and not Game.busy:
			break
	T.eq(Game.state.map, "harbour")
	T.eq(SaveSystem.load_state(SAVE).map, "harbour")
	_clean()


func test_wild_defeat_is_temporary_and_distinct_from_friendship():
	_start()
	Game.state.set_flag("marsh_arrived")
	var at := Vector3(0.8, 0, -5.54)
	T.eq(Game.travel("marsh", at, Vector2.RIGHT), OK)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	h.battle.autoplay = "win"
	h.battle.text_time = 0
	var before: int = Game.state.party[0].xp
	await _encounter(h)
	T.ok(Game.state.party[0].xp > before)
	T.eq(Game.state.party.size(), 1)
	T.ok(Game.state.has_flag("saw_haarmoth"))
	T.ok(not Game.state.has_flag("haarmoth_befriended"))
	h.refresh()
	T.ok(not h.find_npc("wild_haarmoth").visible, "rests until next visit")
	T.ok(Game.continue_game())
	T.eq(Game.travel("marsh", at, Vector2.RIGHT), OK)
	await tree.scene_changed
	h = tree.current_scene as Harbour
	T.ok(h.find_npc("wild_haarmoth").visible, "can still make friends")
	_clean()


func test_cottage_and_quay_required_in_either_order():
	_start()
	Game.state.set_flag("quay_steps_searched")
	T.ok(not MapPassage.available("marsh_path"))
	Game.state.set_flag("homecoming")
	T.ok(not MapPassage.available("marsh_path"))
	Game.state.case_file.add_clue("ada_note")
	T.ok(MapPassage.available("marsh_path"))
	Game.state.set_flag("quay_steps_searched", false)
	T.ok(not MapPassage.available("marsh_path"))
	Game.state.set_flag("quay_steps_searched")
	Game.state.set_flag("homecoming", false)
	Game.state.case_file = CaseFile.new()
	Game.state.set_flag("marsh_arrived")
	T.ok(MapPassage.available("marsh_path"), "legacy return crossing")
	_clean()


func test_ferris_keeps_the_gate_choices_when_the_lamp_is_unpaired():
	var s := GameStateData.new()
	s.case_file.add_clue("ada_note")
	s.case_file.add_clue("keepers_lamp")
	for visit in 2:
		var run := DlgRunner.new(Game.story, s)
		T.ok(run.start("ferris"))
		var options := 0
		for i in 60:
			if not run.is_active():
				break
			var event := run.next()
			if event.t == "choice":
				if options == 0:
					options = event.options.size()
					run.choose(1 if visit == 0 else 2)
				else:
					T.eq(event.options.size(), 2)
					run.choose(1)
			T.ok(event.t != "battle")
		T.ok(not run.is_active())
		T.eq(options, 2 + visit)
		T.eq(s.has_flag("gate_open"), visit == 1)
		T.eq(s.has_flag("ferris_confided"), visit == 1)
		T.eq(s.case_file.has_clue("punch_cards"), visit == 1)
		T.eq(s.has_flag("knows_ferris"), visit == 1)
		s = GameStateData.from_dict(s.to_dict())
		s.set_flag("ded_meeting")


func test_time_cards_and_chain_land_on_skip_and_clear_after_either_reply():
	for reply in 2:
		_start()
		Game.state.set_flag("marsh_arrived")
		Game.state.set_flag("marsh_gate_won")
		T.eq(Game.travel("marsh", Vector3(16.95, 0, 2), Vector2.RIGHT), OK)
		await tree.scene_changed
		var h := tree.current_scene as Harbour
		var ferris := h.find_npc("ferris")
		var chain := h.get_node("World/Chain") as Node3D
		var prompts := 0
		var beats := 0
		h.cues.update(0.1)
		T.eq(h.cues.who.text, "Night watchman", "Rook doesn't know his name yet")
		T.ok(h.interact())
		for i in 80:
			if not h.dialogue.is_open():
				break
			if h.dialogue.in_beat():
				beats += 1
				if reply == 1:
					for frame in 55:
						await tree.process_frame
				else:
					h.dialogue.advance()
				if beats == 1:
					T.eq(h.rook.pose, "reach")
					T.eq(ferris.pose, "downcast")
					T.ok(h.acting.get_node_or_null("TimeCards") != null)
					T.ok(chain.visible)
				else:
					T.ok(not chain.visible)
			elif h.dialogue.choice_pending():
				prompts += 1
				h.dialogue.choose(reply)
			else:
				h.dialogue.advance()
		await tree.process_frame
		T.eq(prompts, 1)
		T.eq(beats, 2)
		T.ok(h.acting.get_node_or_null("TimeCards") == null)
		T.eq(h.rook.pose, "")
		T.ok(not Game.busy and not ferris.visible)
		T.ok(Game.state.has_flag("gate_open") and Game.state.case_file.has_clue("punch_cards"))
		T.ok(Game.state.has_flag("knows_ferris"), "either reply learns his name")
		_clean()


func test_the_gate_chain_can_be_seen():
	var marsh: Node = load("res://maps/marsh.tscn").instantiate()
	var links := marsh.get_node("World/Chain").find_children("*", "MeshInstance3D", true, false)
	T.eq(links.size(), 18)
	for link: MeshInstance3D in links:
		T.ok(link.mesh != null and link.transform.basis.get_scale().x > 0.5, link.name)
	T.ok(links[0].position.distance_to(links[-1].position) > 1.5, "it hangs between the posts")
	marsh.free()
