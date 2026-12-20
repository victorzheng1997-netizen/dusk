extends RefCounted

const SAVE := "user://test_quay_jobs.json"
var tree := Engine.get_main_loop() as SceneTree
var old := Game.state
var previous_path := Game.save_path


func _play(s: GameStateData, label: String, choices := []) -> void:
	var run := DlgRunner.new(Game.story, s)
	T.ok(run.start(label), label)
	var i := 0
	for step in 50:
		var event := run.next()
		if event.t == "end":
			return
		if event.t == "choice":
			if i == choices.size():
				T.ok(false, "unexpected choice at " + label)
				return
			run.choose(choices[i])
			i += 1
	T.ok(false, "did not finish " + label)


func test_three_errands_three_tickets_even_after_continue():
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	_play(s, "quay_key", [0])
	_play(s, "quay_towels", [0])
	_play(s, "towel_bench")
	for id in ["maplebur", "roseshore", "reedveil"]:
		_play(s, "wild_" + id, [1])
	_play(s, "quay_stall", [0,1,0])
	T.ok(s.party[0].known.has("hold_fast"))
	s = GameStateData.from_dict(s.to_dict())
	T.ok(not s.has_flag("key_ticket"))
	T.ok(s.has_flag("towel_ticket") and s.has_flag("count_ticket"))
	_play(s, "quay_stall", [0,1,1,2])
	T.ok(s.has_flag("towel_ticket"), "already learnt, no charge")
	for i in 3:
		s.party[0].hp = 1
		_play(s, "quay_stall", [0,0])
		T.eq(s.party[0].hp, s.party[0].max_hp() if i < 2 else 1, "two lunches left")


func test_lessons_for_travelling_and_resting_friends():
	var s := GameStateData.new()
	for species in ["wick", "gull", "cairnram", "breakwater", "thistlehop"]:
		s.welcome(Creature.create(species, 14))
	for ticket in ["key", "towel", "count", "tide", "hedge", "steam"]:
		s.set_flag(ticket + "_ticket")
	_play(s, "quay_stall", [0, 1, 0])
	for i in 5:
		_play(s, "quay_stall", [0, 1, 0, 0])
		s = GameStateData.from_dict(s.to_dict())
		if i == 0:
			_play(s, "quay_stall", [0, 1, 4, 2])
			T.ok(s.has_flag("count_ticket"), "backing out keeps the ticket")
	var friends := s.party + s.resting
	for i in friends.size():
		T.ok(["snatch", "downdraft", "pry", "shelter", "tailwind"][i] in friends[i].known)
	T.ok(not s.has_flag("steam_ticket"), "all six spent")
	T.eq(s.resting.size(), 1)


func test_paid_hold_fast_keeps_its_equipped_slot_on_continue():
	for replaced in ["black_flame", "low_growl"]:
		var s := GameStateData.new()
		s.party.append(Creature.create("wick", 12))
		s.set_flag("key_ticket")
		_play(s, "quay_stall", [0, 1, 1, 2])
		T.ok(s.has_flag("key_ticket") and not s.has_flag("wick_hold_fast"))
		_play(s, "quay_stall", [0, 1, 0])
		T.eq(s.party[0].swap_move(replaced, "hold_fast"), "")
		Game.save_path = SAVE
		Game.state = s
		T.eq(Game.save_now(), OK)
		T.ok(Game.continue_game())
		T.eq(Game.state.party[0].moves, s.party[0].moves)
		T.eq(Game.state.party[0].known, s.party[0].known)
		T.ok(not Game.state.has_flag("key_ticket"))
	Game.save_path = previous_path
	Game.state = old
	for suffix in ["", ".prev", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_wild_rewards_survive_reload_and_stay_separate():
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 12))
	var start: int = s.party[0].xp
	s.encounter_reward("wild_tinclaw")
	T.eq(s.party[0].xp, start + 85)
	s = GameStateData.from_dict(s.to_dict())
	T.ok(s.encounter_reward("wild_tinclaw").is_empty())
	T.eq(s.party[0].xp, start + 85)
	T.ok(not s.has_flag("tinclaw_befriended"))
	T.ok(not s.encounter_reward("wild_haarmoth").is_empty())


func _open(id: String) -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.busy = false
	for flag in ["intro_done","lad_gone","chapter1_complete","fund_request","paper_walkable","paper_morning","counter_ready"]:
		Game.state.set_flag(flag)
	Game.state.map = id
	var h: Harbour = load(Game.map_path(id)).instantiate()
	tree.root.add_child(h)
	return h


func _close(h: Harbour) -> void:
	h.free()
	Game.state = old
	Game.save_path = previous_path
	Game.busy = false
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func test_walk_up_to_the_counter_door_board_and_deliveries():
	for row in [["records",-5.83,-2.12,"records_courtyard"],["records",-2.42,-2.18,"records_notices"],
			["records",2.5,-2.13,"paper_sam"],["harbour",-18.7,-2.26,"quay_stall"],
			["harbour",-22.36,-2.76,"quay_board"],["kennels",-1.96,-1.3,"quay_towels"],
			["feed_room",-2.1,0.32,"towel_bench"],["marsh_road",-7.4,2.48,"quay_key"]]:
		var h := _open(row[0])
		var at := Vector3(row[1],0,row[2])
		h.rook.global_position = at
		h.wick.global_position = at + Vector3.RIGHT
		h.rook.face_toward(at + {"feed_room": Vector3.LEFT, "marsh_road": Vector3.BACK}.get(row[0],Vector3.FORWARD))
		await tree.physics_frame
		T.eq(h._interaction_target().get("label",""), row[3], row[0])
		_close(h)


func test_both_practice_bouts_end_at_the_stall():
	for id in ["quay_hedge","quay_tide"]:
		var h := _open("harbour")
		h.battle.text_time = 0.0
		h.battle.autoplay = "win" if id == "quay_hedge" else "lose"
		h.play_scene(id)
		for i in 4000:
			if not h.dialogue.is_open():
				break
			h.dialogue.advance()
			await tree.process_frame
		T.ok(not Game.busy, id)
		for enemy in GameData.battle(id).enemies:
			T.ok(Game.state.has_flag("sparred_"+enemy.species), enemy.species)
		T.eq(Game.state.party[0].hp, Game.state.party[0].max_hp())
		_close(h)


func test_daytime_audio_and_road_footsteps():
	var quay := _open("harbour")
	var mix := quay.get_node("HarbourSound") as HarbourSound
	T.ok(mix.day_quay and mix.water.stream.loop and mix.air.stream.loop)
	_close(quay)
	var road := _open("marsh_road")
	mix = road.get_node("HarbourSound") as HarbourSound
	T.ok(mix.water.stream.loop and mix.score.bed.stream.loop)
	T.eq(mix.boot_cue(Vector3.ZERO), "step_stone")
	T.eq(mix.boot_cue(Vector3(-3,0,2)), "step_marsh")
	T.eq(mix.boot_cue(Vector3(14,0,2)), "step_wood")
	_close(road)
