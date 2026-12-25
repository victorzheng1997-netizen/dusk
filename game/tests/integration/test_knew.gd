extends RefCounted

const Five := preload("res://tests/integration/test_trust_investigations.gd")
const Six := preload("res://world/chapter_six.gd")
const Fire := Five.Fire


func test_knew_both_orders_and_continue():
	for reverse in [false, true]:
		var rig := Fire.Rig.new()
		var run := Five.new()
		rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + ["chapter_five_done",
				"trust_family_blue" if reverse else "trust_family_green"])
		var room := await rig._enter("kennels")
		await run._talk(rig, room, "kennel_books", ["knew_offer_wait"])
		T.ok(not Game.state.has_flag("knew_started"))
		await run._talk(rig, room, "kennel_books", ["knew_offer_start"])
		T.eq(Game.state.chapter(), 6)
		room = await run._continue(rig, "before the letter")
		await run._talk(rig, room, "kennel_washhouse", ["knew_letter_kettle" if reverse else "knew_letter_stay",
				"knew_letter_turn", "knew_letter_quiet" if reverse else "knew_letter_listened"])
		T.ok(Game.state.has_flag("knew_letter"))
		room = await run._continue(rig, "after the letter")
		await run._talk(rig, room, "kennel_books", ["knew_phone_lane" if reverse else "knew_phone_delay",
				"knew_phone_family" if reverse else "knew_phone_leave"])
		T.eq(Game.state.has_flag("trust_other_family_rang"), reverse)
		for id in (["office", "records"] if reverse else ["records", "office"]):
			room = await rig._enter(id)
			if id == "office":
				await run._talk(rig, room, "ledger", ["knew_staff_ice", "knew_staff_shaw", "knew_staff_blank"])
			else:
				await run._talk(rig, room, "paper_sam", ["knew_latch_turn"])
			room = await run._continue(rig, id)
			T.ok(not Game.state.has_flag("knew_account"))
		T.eq(Six.destination(Game.state).map, "cannery")
		room = await rig._enter("cannery")
		var questions := ["knew_croft_bell", "knew_croft_tie"]
		if reverse:
			questions.reverse()
		await run._talk(rig, room, "knew_croft", questions + ["knew_croft_alone",
				"knew_croft_wait" if reverse else "knew_croft_stairs", "knew_croft_saw", "knew_croft_possible"])
		T.ok(not SaveSystem.load_state(Game.save_path).has_flag("knew_account"), "statement travels with the destination")
		room = await run._arrive(rig, "grace_home")
		room = await run._continue(rig, "at Grace's")
		T.eq(room.map_id, "grace_home")
		if reverse:
			T.ok(rig._use(room, "grace_out"))
			room = await run._arrive(rig, "cannery")
			await run._talk(rig, room, "knew_croft", [])
			room = await run._arrive(rig, "grace_home")
		await run._talk(rig, room, "knew_grace", ["knew_grace_partial" if reverse else "knew_grace_direct",
				"knew_grace_arm" if reverse else "knew_grace_door"])
		T.ok(run._said("wondered about Nell's ribbon"))
		T.ok(run._said("still don't know when Nell"))
		T.eq(Game.state.has_flag("knew_arm"), reverse)
		T.ok(not SaveSystem.load_state(Game.save_path).has_flag("knew_told"), "Grace is still home in the last checkpoint")
		# Either way out of the room goes straight to the works.
		room = await run._arrive(rig, "cannery")
		room = await run._continue(rig, "after telling Grace")
		T.eq(room.map_id, "cannery")
		await run._talk(rig, room, "knew_croft", ["knew_walk_glasses", "knew_walk_corner"])
		T.ok(Game.state.has_flag("chapter_six_done"))
		room = await run._continue(rig, "after the walk")
		T.eq(Fire.Slots.describe(Game.save_path).part, "Chapter 6 finished")
		T.eq(Six.destination(Game.state), {})
		if not reverse:
			room = await rig._enter("kennels")
			await run._talk(rig, room, "kennel_books", ["knew_phone_family"])
			T.ok(Game.state.has_flag("trust_other_family_rang"))
		rig._done()


## Interrupt each movement with the next cue. Neither visit can move the
## playable characters, advance the case or leave a cutaway camera behind.
func test_knew_ward_skip_and_camera_return():
	var rig := Fire.Rig.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + ["chapter_five_done",
			"knew_started", "knew_letter", "knew_called", "knew_latch", "knew_staff"])
	var room := await rig._enter("cannery")
	var camera := room.get_viewport().get_camera_3d()
	var at := room.rook.global_position
	var flags := Game.state.flags.duplicate()
	for walk in [false, true]:
		var ward := preload("res://world/lower_ward.gd").new()
		room.add_child(ward)
		ward.begin(walk)
		T.ok(not room.get_node("Lights/Moon").visible, "no daylight in the ward")
		T.eq(room.get_viewport().get_camera_3d(), ward.camera)
		for preset in ["low", "high", Game.options.graphics]:
			preload("res://world/graphics_quality.gd").apply(room, preset)
			T.eq(ward.camera.attributes.dof_blur_far_enabled, preset != "low")
			for lamp in ward.find_children("*", "Light3D", true, false):
				if lamp.has_meta("preset_shadow"):
					T.eq(lamp.shadow_enabled, preset != "low")
		T.ok(ward.yard.bell != null, "the sound has a visible bell")
		var cues := ["bend", "glasses", "gate", "bow", "rest", "map", "mark"] if walk else [
				"open", "enter", "bell", "yard", "stairs", "papers", "listen", "sightline", "account", "point"]
		for cue in cues:
			ward.cue(cue)
			await rig.tree.physics_frame
		ward.cast.settle()
		if walk:
			T.ok(ward.cast.actors.grace.position.x < ward.POST, "Grace stops outside")
		else:
			T.ok(ward.cast.actors.rook.position.x > ward.POST, "Rook reached the stairs")
			T.ok(ward.gate.rotation.y < -1.5, "gate finished opening")
		ward.close()
		T.ok(room.get_node("Lights/Moon").visible, "restore daylight after the ward")
		T.eq(room.get_viewport().get_camera_3d(), camera)
		T.eq(room.rook.global_position, at)
		T.eq(Game.state.flags, flags)
	rig._done()


func test_knew_audio_cues_and_grace_room():
	const Score := preload("res://audio/score.gd")
	var foley := HarbourFoley.new()
	for cue in ["pencil_mark", "glasses", "door_wind", "paper_soft"]:
		var clips := foley.clips_for(cue)
		T.ok(not clips.is_empty() and clips[0].get_length() > 0.0, cue)
	T.ok(foley.clips_for("pencil_mark")[0].get_length() < 0.5, "single pencil mark is brief")
	foley.free()
	var s := GameStateData.new()
	s.set_flag("knew_started")
	T.eq(Score.theme("grace_home", s), null, "Grace's room settles without music")


func test_knew_case_file_continuity_and_no_spoilers():
	const Pages := preload("res://case/case_pages.gd")
	var s := GameStateData.new()
	s.map = "grace_home"
	for flag in ["service_done", "gate_open", "marsh_arrived"] + Fire.END + Five.BASE + Five.LEADS_DONE + [
			"chapter_five_done", "trust_lad_card",
			"knew_started", "knew_letter", "knew_called", "knew_latch", "knew_staff", "knew_account"]:
		s.set_flag(flag)
	var people := Pages.people(s)
	T.ok(people.any(func(n): return n.id == "harrow" and "yard gate latch" in n.text and "two night ward posts" in n.text),
			"Harrow/Sam note updates with Chapter 6 records")
	var places := Pages.places(s)
	T.ok(places.any(func(n): return n.id == "grace_home" and not ("yard gate" in n.text)),
			"Grace's place note does not spoil her walk before knew_told")
	T.ok(places.any(func(n): return n.id == "cannery" and "van door" in n.text and "washing line" in n.text),
			"Chapter 6 cannery note preserves Chapter 5's lad ward card")
	T.ok(places.any(func(n): return n.id == "kennels" and "K72" in n.text),
			"Kennels note updates from Chapter 5 to Chapter 6")
	T.ok(places.any(func(n): return n.id == "marsh" and "Coyle" in n.text),
			"Marsh note reflects Croft's account")
	s.set_flag("knew_told")
	s.map = "cannery"
	places = Pages.places(s)
	T.ok(places.any(func(n): return n.id == "grace_home" and "yard gate" in n.text),
			"Grace's place note updates after knew_told")


func test_knew_letter_hush_and_skip_recovery():
	var rig := Fire.Rig.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + ["chapter_five_done", "knew_started"])
	var room := await rig._enter("kennels")
	var sound := room.get_node("HarbourSound") as HarbourSound
	var music := sound.score
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.playing and music.bed.volume_linear > 0.25, "Ada plays at the kennels")
	room.play_scene("knew_letter")
	var box := room.dialogue
	var saw_hush := false
	for i in 60:
		if not box.is_open():
			break
		if Game.state.has_flag("score_hush"):
			saw_hush = true
			T.ok(music.hushed(), "letter reading hushes Ada's theme")
			for j in 3:
				music._process(1.0)
			T.ok(music.bed.volume_linear < 0.001 and music.bed.playing, "bed holds place at zero")
			break
		if box.choice_pending():
			box.choose(0)
		else:
			box.advance()
		await rig.tree.process_frame
	T.ok(saw_hush, "reached score_hush during letter")
	# Simulate an interrupted/skipped close while score_hush is still set.
	box.closed.emit("knew_letter")
	T.ok(not Game.state.has_flag("score_hush"), "_after clears score_hush on close")
	T.ok(not music.hushed(), "music recovers cleanly for the next scene")
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.volume_linear > 0.25, "Ada's theme returns smoothly")
	rig._done()


func test_knew_ward_acoustics_and_walk_silence():
	var amb_bus := AudioServer.get_bus_index(&"Ambience")
	var base_effects := AudioServer.get_bus_effect_count(amb_bus)
	var rig := Fire.Rig.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + ["chapter_five_done",
			"knew_started", "knew_letter", "knew_called", "knew_latch", "knew_staff"])
	var room := await rig._enter("cannery")
	var sound := room.get_node("HarbourSound") as HarbourSound
	var music := sound.score
	Game.busy = true
	for i in 4:
		sound._process(1.0)
		music._process(1.0)
	var open_water_db := sound.water.volume_db
	T.ok(music.bed.playing and music.bed.volume_linear > 0.2, "cannery theme plays before gate")
	# First visit: Croft interview inside the lower ward.
	var ward := preload("res://world/lower_ward.gd").new()
	room.add_child(ward)
	ward.begin(false)
	T.ok(not music.hushed() and not sound.under_roof and not ward.yard.audio_active)
	ward.cue("open")
	T.ok(music.hushed(), "gate opening hushes the score")
	for i in 4:
		music._process(1.0)
	T.ok(music.bed.volume_linear < 0.001, "score fades to zero inside the ward")
	ward.cue("enter")
	T.ok(sound.under_roof and ward.yard.audio_active, "under-roof acoustics and drips engage on enter")
	for i in 4:
		sound._process(0.5)
	T.ok(sound.roof_cutoff() <= 950.0, "Ambience bus low-passes to ~900 Hz under the roof")
	T.ok(sound.water.volume_db <= open_water_db - 7.5, "outdoor cannery drops ~8 dB inside")
	ward.cue("bell")
	var bell := ward.yard._bell_player.stream.get_length()
	T.ok(bell > 0 and bell < 1.2, "ward bell finishes inside @beat 1200")
	T.eq(ward.yard._drip_clips.size(), 3, "three seeded puddle drip variants")
	for clip in ward.yard._drip_clips:
		T.ok(clip.get_length() > 0.0)
	T.ok(ward.yard.get_node("WardBellAudio").playing, "ring_bell plays ward_bell on the swing")
	ward.cue("drip")
	var drip_played := false
	for i in 70:
		ward.yard._process(0.02)
		for idx in 2:
			if ward.yard.get_node("WardDripAudio%d" % idx).playing:
				drip_played = true
		if drip_played:
			break
	T.ok(drip_played, "scripted landing drip sounds on splash impact")
	ward.close()
	T.ok(not sound.under_roof and not music.hushed(), "closing ward restores open-air sound and score")
	for i in 6:
		sound._process(0.5)
		music._process(1.0)
	T.eq(AudioServer.get_bus_effect_count(amb_bus), base_effects, "low-pass filter is removed on return")
	T.ok(music.bed.volume_linear > 0.2, "cannery theme returns outside")
	# Second visit: Grace's walk stays outside the gate and stays silent through the end card.
	Game.state.set_flag("knew_told")
	Game.state.set_flag("knew_arm")
	var walk := preload("res://world/lower_ward.gd").new()
	room.add_child(walk)
	walk.begin(true)
	T.ok(music.hushed(), "knew_walk is silent from the first line")
	T.ok(not sound.under_roof and not walk.yard.audio_active, "Grace never enters under the roof")
	walk.cue("gate")
	walk.cast.settle()
	Game.state.set_flag("chapter_six_done")
	room.dialogue.closed.emit("knew_walk")
	walk.close()
	for i in 5:
		music._process(1.0)
	T.ok(not music.bed.playing, "cannery stays silent after Chapter 6 ends until leaving the map")
	rig._done()
	T.eq(AudioServer.get_bus_effect_count(amb_bus), base_effects, "no leaked bus effects after exit")


func test_the_desk_phone_never_sends_rook_back_for_found_records():
	for found in [["knew_latch"], ["knew_staff"], ["knew_latch", "knew_staff"], ["knew_latch", "knew_staff", "knew_account"]]:
		var s := GameStateData.new()
		for flag in ["knew_started", "knew_letter", "knew_called"]:
			s.set_flag(flag)
		T.ok("County Records, then the weigh office" in DlgRunner.preview(Game.story, s, "knew_phone_papers"))
		for flag in found:
			s.set_flag(flag)
		var said := DlgRunner.preview(Game.story, s, "knew_phone_papers")
		T.ok(said != "" and "County Records, then the weigh office" not in said, str(found))
