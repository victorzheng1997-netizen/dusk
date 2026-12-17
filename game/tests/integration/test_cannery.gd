extends RefCounted

const SAVE := "user://test_works.json"
const NAV := preload("res://tests/harbour_nav.gd")
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var busy := Game.busy
var path := Game.save_path


func _start() -> void:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	Game.state.party.append(Creature.create("gull",10))
	for f in ["lad_gone","service_done","gull_befriended","quay_steps_searched","gate_open","marsh_arrived"]:
		Game.state.set_flag(f)
	for id in ["sawn_planks","new_boards"]:
		Game.state.case_file.add_clue(id)


func _done() -> void:
	if tree.current_scene:
		tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func test_ending_from_tide_gauge_with_no_wild_recruits():
	_start()
	T.eq(Game.make_deduction("sawn_planks","new_boards"), "d_sabotage")
	var data: Dictionary = ShotDirector.load_shot_file("tools/shots/cannery.json").shots[0]
	while not data.steps[0].has("walk_to"):
		data.steps.pop_front()
	for step in data.steps:
		for key in ["teleport","set_flags","clear_flags","dialogue","add_clues"]:
			T.ok(not step.has(key), "play through from tide gauge")
		step.beat = 0.02
		if step.has("battle"):
			step.text_time = 0.02
			step.timeout = 28
		if step.has("talk"):
			step.timeout = 1.5
	T.eq(Game.travel("marsh",Vector3(24.45,0,2),Vector2.RIGHT),OK)
	await tree.scene_changed
	var d := ShotDirector.new()
	d.shot_data = data
	d.quit_on_finish = false
	tree.current_scene.add_child(d)
	var report: Dictionary = await d.finished
	T.eq(report.stuck, [])
	T.eq(report.timed_out, [])
	d.queue_free()
	T.ok(not Game.busy)
	var s := SaveSystem.load_state(SAVE)
	T.eq(s.map,"office")
	for f in ["pike_won","ring_won","wick_helped_seal","bell_tied","read_ledger","ded_payoff","chapter1_complete"]:
		T.ok(s.has_flag(f),f)
	T.eq(s.case_file.deductions,["d_sabotage","d_payoff"])
	T.eq(s.party.size(),2)
	_done()


func _enter(id: String, at: Vector3, toward: Vector2) -> Harbour:
	T.eq(Game.travel(id, at, toward), OK)
	await tree.scene_changed
	await tree.physics_frame
	return tree.current_scene as Harbour


func _finish(h: Harbour, choice := 0) -> bool:
	var reveal := false
	for i in 2600:
		if not h.dialogue.is_open():
			break
		if h.dialogue.ending.visible:
			reveal = true
			var e := h.dialogue.ending
			T.ok(e._reveal.visible and e._reveal.texture != null)
			T.ok(e._quote.get_rect().end.x <= 640)
			T.ok(e._continuation.get_rect().end.y <= 360)
		if h.dialogue.choice_pending():
			h.dialogue.choose(choice)
			choice = 0
		else:
			h.dialogue.advance()
		await tree.process_frame
	T.ok(not Game.busy and not h.dialogue.is_open())
	return reveal


func test_pike_requires_the_boards_and_stays_after_loss():
	_start()
	var h := await _enter("cannery",Vector3(-1.66,0,1),Vector2.RIGHT)
	T.ok(h.interact())
	await _finish(h)
	T.ok(Game.state.has_flag("met_pike") and not Game.state.has_flag("pike_tried"))
	T.eq(Game.make_deduction("new_boards","sawn_planks"),"d_sabotage")
	T.ok(h.interact())
	await _finish(h,2)
	T.ok(not Game.state.has_flag("pike_tried"))
	for c in Game.state.party:
		c.hp = 1
	h.battle.autoplay = "lose"
	h.battle.text_time = 0
	h.battle.battle_seed = 4
	T.ok(h.interact())
	await _finish(h,1)
	T.ok(Game.state.has_flag("pike_tried"))
	T.ok(h.find_npc("pike").visible and h.get_node("World/Latch").visible)
	T.ok(not Game.state.case_file.has_clue("early_report"))
	for c in Game.state.party:
		T.eq(c.hp,c.max_hp())
	T.ok(h.interact())
	await _finish(h,1)
	T.ok(not Game.state.has_flag("pike_won"))
	_done()


func test_ring_retry_and_quiet_route():
	_start()
	Game.state.set_flag("pike_won")
	Game.state.case_file.add_clue("early_report")
	var h := await _enter("cannery", Vector3(4.95,0,-0.52), Vector2.RIGHT)
	for c in Game.state.party:
		c.hp = 1
	h.battle.autoplay = "lose"
	h.battle.text_time = 0
	h.battle.battle_seed = 7
	T.ok(h.interact())
	await _finish(h)
	T.ok(Game.state.has_flag("ring_tried") and not Game.state.has_flag("ring_won"))
	T.ok(h.find_npc("ring").visible and not MapPassage.available("office_door"))
	for c in Game.state.party:
		T.eq(c.hp,c.max_hp())
	h.battle.autoplay = "win"
	T.ok(h.interact())
	await _finish(h)
	T.ok(Game.state.has_flag("ring_won") and MapPassage.available("office_door"))
	T.ok(Game.state.has_flag("bell_tied") and not Game.state.has_flag("wick_helped_seal"))
	T.ok(h.get_node("World/Sleeper").visible and not h.find_npc("ring").visible)
	_done()


func test_payoff_away_from_the_book_then_replay():
	_start()
	for f in ["pike_won","ring_won","read_ledger"]:
		Game.state.set_flag(f)
	Game.state.set_flag("service_done",false)
	for id in ["early_report","ledger"]:
		Game.state.case_file.add_clue(id)
	var h := await _enter("cannery",Vector3(6,0,-1.97),Vector2.UP)
	T.ok(h.case_ui.open())
	T.eq(h.case_ui.submit_pair("early_report","ledger"),"d_payoff")
	h.case_ui.dismiss_card()
	T.ok(not await _finish(h))
	var s := SaveSystem.load_state(SAVE)
	T.ok(s.has_flag("ded_payoff") and not s.has_flag("chapter1_complete"))
	h = await _enter("office",Vector3(0,0,0.35),Vector2.UP)
	T.ok(h.interact())
	T.ok(await _finish(h))
	T.ok(Game.continue_game() and Game.state.has_flag("chapter1_complete"))
	h = await _enter("office",Game.state.position,Game.state.facing)
	T.ok(not Game.busy and not h.dialogue.is_open())
	T.ok(h.interact())
	T.ok(not await _finish(h,1))
	T.ok(h.interact())
	T.ok(await _finish(h,2))
	T.eq(Game.state.case_file.deductions, ["d_payoff"])
	_done()


func test_loading_apron_and_office_reachability():
	_start()
	for phase in 4:
		var id := "office" if phase == 3 else "cannery"
		Game.state.set_flag("pike_won",phase >= 1)
		Game.state.set_flag("ring_won",phase >= 2)
		var h := await _enter(id,Vector3.INF,Vector2.RIGHT)
		await tree.physics_frame
		var nav := NAV.new(h,h.rook.position)
		T.ok(nav.ground.size() > 500,id)
		T.eq(nav.pockets(),[])
		for actor in h.npcs():
			if actor.visible:
				T.eq(not nav.spots_for(actor).is_empty(), phase > 0 or actor.dlg_label == "pike",actor.dlg_label)
		for t in h.triggers():
			if t.is_active(Game.state):
				T.eq(not nav.spots_for(t).is_empty(),phase != 0 or t.dlg_label != "office_door",t.dlg_label)
		if phase == 0:
			var narrow := NAV.new(h,h.rook.position,NAV.SLIM)
			T.ok(narrow.spots_for(h.find_npc("ring")).is_empty(), "no slipping round the rail")
		for cell in nav.ground:
			T.ok(h._footing(h.rook,nav.point(cell)).is_finite(),id)
	_done()


func test_battle_sightlines_clear_of_yard_props():
	_start()
	var h := await _enter("cannery", Vector3(-8.4,0,1), Vector2.RIGHT)
	var rig := h.get_node("CameraRig") as CameraRig
	var camera := rig.get_node("Camera") as Camera3D
	for id in ["pike", "ring"]:
		var arena: Dictionary = HarbourLayout.ARENAS[id]
		await rig.frame_battle(arena.centre)
		# The low lens sees foreground posts that the exploration camera clears.
		# Trace through the body of each combatant, including the smaller Gull.
		for prop in h.get_node("World").get_children():
			if not prop is Sprite3D or not prop.visible or prop.position.z <= arena.centre.z:
				continue
			# WorldScale sprites are bottom anchored. Use a thin plane
			# to avoid testing empty space in the default bounding box.
			var size: Vector2 = prop.texture.get_size() * prop.pixel_size
			var box: AABB = prop.global_transform * AABB(Vector3(-size.x/2,0,-0.01), Vector3(size.x,size.y,0.02))
			for side in [-1, 1]:
				var feet: Vector3 = arena.centre + Vector3.RIGHT * (side * arena.spread)
				for x in [-0.4, 0.0, 0.4]:
					for y in [0.2, 0.55, 1.0]:
						T.ok(box.intersects_segment(camera.global_position, feet + Vector3(x,y,0)) == null,
							"%s side %d obscured by %s" % [id, side, prop.name])
	_done()


func test_investigation_opens_both_gates_without_combat():
	_start()
	Game.state.set_flag("gate_open", false)
	Game.state.case_file.add_clue("ada_note")
	Game.state.case_file.add_clue("keepers_lamp")
	T.eq(Game.make_deduction("ada_note", "keepers_lamp"), "d_meeting")
	var h := await _enter("marsh", Vector3(16.95,0,2), Vector2.RIGHT)
	var wick: Creature = Game.state.party[0]
	var before := wick.xp
	T.ok(h.interact())
	await _finish(h, 2)
	T.ok(Game.state.has_flag("gate_open") and Game.state.has_flag("ferris_confided"))
	T.ok(Game.state.case_file.has_clue("punch_cards"))
	T.ok(not Game.state.has_flag("marsh_gate_won"))
	T.eq(wick.xp, before + 378)
	Game.state.set_flag("pike_won")
	Game.state.case_file.add_clue("early_report")
	Game.state.set_flag("saw_mitten")
	Game.state.set_flag("saw_pulley")
	h = await _enter("cannery", Vector3(4.95,0,-0.52), Vector2.RIGHT)
	T.ok(h.interact())
	await _finish(h, 2)
	T.ok(Game.state.has_flag("ring_spared") and MapPassage.available("office_door"))
	T.ok(Game.state.has_flag("bell_tied") and not Game.state.has_flag("ring_tried"))
	T.eq(wick.xp, before + 378 + 705)
	var saved := SaveSystem.load_state(SAVE)
	T.eq(saved.party[0].xp, wick.xp)
	var runner := DlgRunner.new(Game.story, saved)
	T.ok(runner.start("ring_reward"))
	T.eq(runner.next().t, "end")
	T.eq(saved.party[0].xp, wick.xp)
	_done()


func test_optional_evidence_reaches_pike_and_the_ledger():
	_start()
	var s := Game.state
	for clue in ["changed_lock", "ada_note", "working_late", "punch_cards"]:
		s.case_file.add_clue(clue)
	T.eq(Game.make_deduction("sawn_planks", "new_boards"), "d_sabotage")
	T.eq(Game.make_deduction("ada_note", "changed_lock"), "d_search")
	T.eq(Game.make_deduction("working_late", "punch_cards"), "d_shift")
	s.set_flag("ferris_confided")
	var r := DlgRunner.new(Game.story, s)
	T.ok(r.start("pike"))
	var battle := ""
	for i in 80:
		var event := r.next()
		if event.t == "choice":
			r.choose(1)
		elif event.t == "battle":
			battle = event.id
			break
		elif event.t == "end":
			break
	T.eq(battle, "pike")
	for flag in ["pike_cart", "pike_lock_checked", "pike_shift_checked", "pike_page"]:
		T.ok(s.has_flag(flag), flag)
	for mask in 4:
		var branch := GameStateData.from_dict(s.to_dict())
		branch.set_flag("coyle_insurance", bool(mask & 1))
		branch.set_flag("lettie_truth", bool(mask & 2))
		r = DlgRunner.new(Game.story, branch)
		T.ok(r.start("ledger"))
		var saw_reference := false
		for i in 60:
			var event := r.next()
			if event.t == "end":
				break
			if event.t == "clue" and event.id == "ledger":
				T.ok(saw_reference, "Read A17 on the slip before the notebook records it")
			if "A17" in event.get("text", ""):
				saw_reference = true
		T.ok(branch.case_file.has_clue("ledger") and branch.has_flag("found_watch_page"))
		T.ok(saw_reference and not r.is_active())
	_done()


# A player can arrive with either lead and any subset of the optional evidence.
# The cart time is specific to one interview. Both must lead to the same report.
func test_pike_interview_routes_keep_their_own_evidence():
	for lead in 2:
		for mask in 8:
			var s := GameStateData.new()
			s.set_flag("ded_sabotage")
			s.set_flag("ded_search", bool(mask & 1))
			s.set_flag("ded_shift", bool(mask & 2))
			s.set_flag("ferris_confided", bool(mask & 4))
			var r := DlgRunner.new(Game.story, s)
			T.ok(r.start("pike"))
			var battle := ""
			var heard_rotten := false
			for i in 80:
				var event := r.next()
				if event.t == "line" and "rotten" in event.text:
					heard_rotten = true
				if event.t == "choice":
					T.ok(heard_rotten, "Pike must give his account before either challenge")
					r.choose(lead)
				elif event.t == "battle":
					battle = event.id
					break
			T.eq(battle, "pike")
			T.eq(s.has_flag("pike_cart"), lead == 1)
			T.eq(s.has_flag("pike_saw_marks"), lead == 0)
			T.eq(s.has_flag("pike_lock_checked"), bool(mask & 1))
			T.eq(s.has_flag("pike_shift_checked"), bool(mask & 2))
			T.eq(s.has_flag("pike_page"), bool(mask & 4))
			T.ok(not s.case_file.has_clue("early_report"))
			for replies in 4:
				var after := DlgRunner.new(Game.story, GameStateData.from_dict(s.to_dict()))
				T.ok(after.start("pike_after"))
				var transcript := ""
				var prompts := 0
				var cues := []
				for i in 80:
					var event := after.next()
					if event.t == "end":
						break
					if event.t == "choice":
						T.eq(event.options.size(), 2)
						if prompts == 0:
							T.ok("report_found" in cues)
						else:
							T.ok("shift bell" in transcript)
						after.choose((replies >> prompts) & 1)
						prompts += 1
					if event.t == "pose" and event.actor == "pike":
						cues.append(event.pose)
					if event.t == "clue" and event.id == "early_report":
						T.ok("4:10" in transcript and "6:10" in transcript)
						cues.append("report_found")
					transcript += event.get("text", "") + "\n"
				T.ok(not after.is_active())
				T.eq("5:05" in transcript, lead == 1)
				T.ok("office" in transcript)
				T.eq(prompts, 2)
				T.eq("Whose name" in transcript, not bool(replies & 1))
				T.eq("one hand" in transcript, not bool(replies & 2))
				T.eq("pulley" in transcript, bool(replies & 2))
				T.eq("leave me out" in transcript, bool(replies & 1))
				T.eq(cues.slice(-2), ["open", "leave"])
				T.ok("Yours first." in transcript)


func test_pike_retry_accepts_new_evidence_once():
	var s := GameStateData.new()
	for flag in ["pike_tried", "pike_cart", "ded_search", "ded_shift", "ferris_confided", "pike_page"]:
		s.set_flag(flag)
	for attempt in 2:
		s = GameStateData.from_dict(s.to_dict())
		var runner := DlgRunner.new(Game.story, s)
		T.ok(runner.start("pike"))
		var words := ""
		var battle := ""
		for i in 40:
			var event := runner.next()
			if event.t == "choice":
				runner.choose(0)
			elif event.t == "battle":
				battle = event.id
				break
			words += event.get("text", "") + "\n"
		T.eq(battle, "pike")
		T.eq("council" in words, attempt == 0)
		T.eq("time cards" in words, attempt == 0)
		T.ok("watch book" not in words)
		T.ok(s.has_flag("pike_lock_checked") and s.has_flag("pike_shift_checked"))
		T.ok(s.has_flag("pike_cart") and not s.has_flag("pike_saw_marks"))


func test_paper_stage_cuts_and_battle_camera():
	_start()
	var h := await _enter("office", Vector3(0,0,0.35), Vector2.UP)
	var stage := preload("res://world/paper_stage.gd").new()
	h.add_child(stage)
	var start := h.rook.position
	for cue in stage.LABELS:
		stage.direct(cue)
		T.eq(h.get_viewport().get_camera_3d(), stage.lens, cue)
		T.ok(stage.actors.has("rook"), cue)
	stage.direct("road")
	stage.direct("companion")
	stage.battle_view(h, true)
	T.ok(not stage.cast.visible and not h.get_node("World").visible)
	T.eq(h.get_viewport().get_camera_3d(), h.rig.get_node("Camera"))
	stage.battle_view(h, false)
	T.ok(stage.cast.visible and h.get_node("World").visible)
	T.ok(stage.guard.visible and not stage.actors.kit.visible)
	T.eq(h.get_viewport().get_camera_3d(), stage.lens)
	for cue in ["follow","gate","pen","blanket","run","wick_down","carrier","safe","van","departure","works_gate","ward_light"]:
		stage.direct(cue)
	T.ok(not stage.actors.kit.visible and not stage.shadows.kit.visible)
	T.eq(h.rook.position, start)
	_done()
