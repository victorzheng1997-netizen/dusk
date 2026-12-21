extends RefCounted

const Pages := preload("res://case/case_pages.gd")
const Seven := preload("res://world/chapter_seven.gd")
const Five := preload("res://tests/integration/test_trust_investigations.gd")
const Fire := Five.Fire
const Fights := preload("res://tests/integration/test_late_fights.gd")
const END := Fire.END + Five.BASE + Five.LEADS_DONE + ["chapter_five_done", "knew_started",
	"knew_letter", "knew_called", "knew_latch", "knew_staff", "knew_account", "knew_told", "chapter_six_done"]


func test_cost_visits_and_resume():
	for van in [false, true]:
		var rig := Fire.Rig.new()
		var run := Five.new()
		rig._start(END + (["ticket_request", "trust_pressed_worker", "written_query"] if van else ["trust_gave_space"]))
		var visits := [
			["kennels", "kennel_books", ["cost_start"]],
			["harbour", "cost_joss", ["cost_j7_wait" if van else "cost_j7_hold",
				"cost_j7_voice" if van else "cost_j7_who", "cost_j7_sit" if van else "cost_j7_write"]],
			["records", "paper_sam", ["cost_air", "cost_two", "cost_one", "cost_sig", "cost_staff"]],
			["kennels", "kennel_books", ["cost_plain"]],
			["kennels", "kennel_books", ["cost_read", "cost_wrong", "cost_pair"]],
			["records", "cost_silas", ["cost_why", "cost_copy"]],
			["harbour", "cost_pike", ["cost_hand", "cost_alone", "cost_meant"]],
			["kennels", "paper_kit", ["cost_handkit", "cost_night", "cost_pause", "cost_again",
				"cost_follow" if van else "cost_alert"]],
		]
		for visit in visits:
			var room := await rig._enter(visit[0])
			if visit[1] == "cost_joss":
				var board := room.get_node("World/CostStage/TideBoard") as Sprite3D
				T.ok(board.texture.resource_path.ends_with("/tide_board.png"))
				T.ok(absf(board.global_position.x - room.find_npc("keeper").global_position.x) > 1.3)
			if visit[1] == "paper_sam":
				T.ok(room.find_npc("cost_clerk").frames_dir.ends_with("/dispatch_clerk"))
			var next := preload("res://world/chapter_three.gd").destination(Game.state)
			T.eq(next.map, visit[0])
			T.ok(Pages.places(Game.state).any(func(note): return note.id == next.map and note.text == next.goal), next.goal)
			await run._talk(rig, room, visit[1], visit[2])
			T.eq(Game.state.chapter(), 7)
			if visit[1] == "cost_joss":
				T.eq(GameData.speaker_name("worker", Game.state), "Joss")
				T.ok(run._said("I want Ada dead"))
				T.ok(run._said("Use his words"))
				T.ok(run._said("I didn't know she was coming"), "Rook asks about Ada on both routes")
				T.eq(run._said("You let me walk off"), not van)
				T.eq(run._said("I nearly didn't come"), van)
				T.ok(not Game.state.has_flag("score_hush"))
			if visit[1] == "cost_silas":
				T.ok(run._said("Why start with a collar?"))
				T.eq(run._said("Sergeant Pike will be happy"), van)
			if visit[1] == "cost_pike":
				T.ok(run._said("felt underneath"))
			if visit[1] == "paper_kit":
				T.ok(run._said("worked out what happened to Nell"))
				T.ok(run._said("explain where it went"), "Rook says why Nell's death would hurt Sam")
				T.ok(Pages.people(Game.state).any(func(n): return n.id == "harrow" and "Croft never got either" in n.text),
						"the case file keeps it for the vote")
			if visit[1] == "paper_sam":
				T.eq(run._said("Someone folded"), van)
				T.ok(run._said("staff 14"))
			await run._continue(rig, visit[1])
		T.eq(Fire.Slots.describe(Game.save_path).part, "Chapter 7")
		T.eq(Game.state.has_flag("cost_van"), van)
		var ramp := await rig._enter("harbour" if van else "cannery")
		await run._talk(rig, ramp, "cost_ramp", ["cost_prepare"])
		T.ok(not Game.state.has_flag("cost_clear"))
		await run._continue(rig, "before handlers")
		rig._done()


func test_cost_retry_both_routes():
	var run := Fights.new()
	for van in [false, true]:
		var s := run._state(END + ["cost_decided", "cost_van" if van else "cost_crew"])
		for visit in Seven.VISITS:
			s.set_flag(visit[0])
		for result in ["lost", "left", "won"]:
			T.eq(Seven.destination(s).label, "cost_ramp")
			var shown := []
			run._run(s, "cost_ramp", ["cost_engage"], result, shown)
			if result != "won":
				T.ok(shown.has("Everyone recovers. Kit waits at the slip." if van else "Everyone recovers. Kit stays by the gate."))
			s = GameStateData.from_dict(s.to_dict())
			T.eq(s.has_flag("cost_clear"), result == "won")
			T.eq(s.has_flag("cost_van_won" if van else "cost_crew_won"), result == "won")
		for result in ["left", "lost", "won"]:
			T.eq(Seven.destination(s).label, "cost_finale")
			var plan := ["cost_coyle_fight" if van else "cost_foreman_fight"]
			if van and result == "left":
				plan.push_front("cost_books")
			if result == "won":
				plan.append("cost_seal" if van else "cost_stay")
			var lines := []
			run._run(s, "cost_finale", plan, result, lines)
			T.eq(lines.any(func(line): return "let Ada stand there" in line), van and result == "left")
			s = GameStateData.from_dict(s.to_dict())
			T.eq(s.has_flag("chapter_seven_done"), result == "won")
		T.eq(Seven.destination(s), {})
		T.eq(s.has_flag("cost_caught"), van)
		T.eq(s.has_flag("cost_escaped"), not van)


func test_cost_joss_music_and_privacy():
	var rig := Fire.Rig.new()
	rig._start(END + ["cost_started"])
	var room := await rig._enter("harbour")
	var music := (room.get_node("HarbourSound") as HarbourSound).score
	T.eq(GameData.speaker_name("worker", Game.state), "Dock worker")
	T.ok(not Pages.people(Game.state).any(func(n): return n.id == "worker"))
	var keeper := room.find_npc("keeper")
	var present := keeper.visible
	T.ok(rig._use(room, "cost_joss"))
	var box := room.dialogue
	for i in 120:
		if music.hushed():
			break
		if box.choice_pending():
			box.choose(0)
		else:
			box.advance()
		await rig.tree.process_frame
	T.ok(music.hushed())
	T.ok(not keeper.visible)
	T.ok(music.bed.stream.loop)
	T.eq(GameData.speaker_name("worker", Game.state), "Joss")
	for i in 3:
		music._process(1.0)
	T.ok(music.bed.playing and music.bed.volume_linear < 0.001)
	await Five.new()._follow(rig, room, ["cost_j7_voice", "cost_j7_sit"])
	T.ok(not music.hushed())
	T.eq(keeper.visible, present)
	T.ok(Pages.people(Game.state).any(func(n): return n.id == "worker" and "Sam" in n.text))
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.volume_linear > 0.25)
	rig._done()


func test_cost_paper_cues_do_not_stack():
	var rig := Fire.Rig.new()
	rig._start(END + ["cost_started", "cost_testimony", "cost_timber", "cost_told"])
	for id in ["kennels", "records"]:
		var room := await rig._enter(id)
		var props := ["Manifest", "Claims"] if id == "kennels" else ["Finding"]
		for prop: String in props:
			for i in 2:
				room.dialogue_pose("cost", prop.to_lower())
			T.ok(room.has_node("World/CostStage/" + prop))
		T.eq(room.get_node("World/CostStage").get_child_count(), props.size())
		Game.state.set_flag("cost_manifest")
	rig._done()


func test_cost_ending_skip_and_return():
	for cues in [["loft", "nose", "foot", "chin"], ["practice", "drops", "watch", "chair", "chin"],
			["practice", "drops", "pass", "seal", "chair", "chin"]]:
		var van: bool = cues[0] == "practice"
		var rig := Fire.Rig.new()
		rig._start(END + ["cost_started", "cost_decided", "cost_clear", "cost_van" if van else "cost_crew"])
		var room := await rig._enter("harbour" if van else "cannery")
		var sound := room.get_node("HarbourSound") as HarbourSound
		var camera := room.get_viewport().get_camera_3d()
		preload("res://world/cost_stage.gd").before_dialogue(room, "cost_finale")
		if van:
			T.ok(not room.get_node("Props/GullBoat").visible)
			T.ok(not room.get_node("Props/LampGate").visible)
			T.ok(not room.get_node("GullScene/Guide").visible)
			Harbour.CostStage.battle_view(room, true)
			T.ok(not room.get_node("World/CostStage").visible)
			Harbour.CostStage.battle_view(room, false)
			T.ok(room.get_node("World/CostStage").visible)
		var start := room.rook.global_position
		for cue in cues:
			room.dialogue_pose("cost", cue)
			var ending := room.get_node("CostEnding")
			T.eq(room.get_viewport().get_camera_3d(), ending.camera)
			if cue in ["loft", "practice"]:
				for preset in ["low", "high", Game.options.graphics]:
					preload("res://world/graphics_quality.gd").apply(room, preset)
					T.eq(ending.camera.attributes.dof_blur_far_enabled, preset != "low")
					T.eq(ending.camera.attributes.dof_blur_near_enabled, van and preset != "low")
			T.ok(not room.get_node("Lights/Moon").visible, "no sun inside the evening set")
			T.ok(sound.under_roof)
			T.eq(sound.clock.playing, van)
			T.eq(sound.clock.bus, &"Effects" if van else &"Ambience", "the roof filter leaves the clock alone")
		preload("res://world/cost_stage.gd").after_dialogue(room, "cost_finale")
		T.ok(not room.has_node("CostEnding"))
		T.ok(room.get_node("Lights/Moon").visible, "restore daylight after the cutaway")
		if van:
			T.ok(room.get_node("Props/GullBoat").visible)
			T.ok(room.get_node("Props/LampGate").visible)
		T.eq(room.get_viewport().get_camera_3d(), camera)
		T.eq(room.rook.global_position, start)
		T.ok(not sound.under_roof and not sound.clock.playing)
		T.eq(sound.clock.bus, &"Ambience")
		rig._done()
