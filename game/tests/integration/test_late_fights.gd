extends RefCounted
## Fights added to Chapters 3 to 5: a proper match on the quay slate each
## chapter, and Coyle's lad in the cannery yard in Chapter 5.

const Fire := preload("res://tests/integration/test_fire_opening.gd")
const Pages := preload("res://case/case_pages.gd")

const CH5 := ["fire_started", "fire_notice", "fire_calls", "fire_bus", "fire_heard", "fire_waiting",
	"chapter_four_done", "fire_route", "trust_callback", "trust_counter", "trust_returned", "trust_signed"]


func _state(flags: Array) -> GameStateData:
	var s := GameStateData.new()
	s.party.append(Creature.create("wick", 15))
	for f in flags:
		s.set_flag(f)
	return s


## Plays `label` with the dialogue runner, taking the planned options by label.
## A battle ends the way `result` says. Returns the options of each menu.
func _run(s: GameStateData, label: String, plan: Array, result := "won", shown := []) -> Array:
	var menus := []
	var r := DlgRunner.new(Game.story, s)
	T.ok(r.start(label), label)
	for i in 400:
		var e := r.next()
		if e.t == "end":
			break
		if e.t == "line" or e.t == "narr":
			shown.append(e.text)
		elif e.t == "battle":
			var keep := Game.state
			Game.state = s
			var next := Game.handle_battle_end(e.id, result)
			Game.state = keep
			if next == "":
				break
			r = DlgRunner.new(Game.story, s)
			T.ok(r.start(next), next)
		elif e.t == "choice":
			var labels: Array = e.options.map(func(o): return o.label)
			menus.append(labels)
			var want: String = plan.pop_front() if not plan.is_empty() else ""
			var at := labels.find(want)
			T.ok(at >= 0, "%s offered in %s" % [want, labels])
			if at < 0:
				break
			r.choose(at)
	T.eq(plan, [], "%s: every planned choice came up" % label)
	return menus


func test_every_new_fight_has_a_stage():
	for id in ["quay_match_tide", "quay_match_hedge", "quay_match_steam", "trust_lad"]:
		var b := GameData.battle(id)
		T.ok(BattleRules.create(b, _state([]).party, 7).can_leave(), "%s offers Withdraw" % id)
		T.ok(HarbourLayout.ARENAS.has(b.get("arena", id)), "%s stands somewhere" % id)
	T.eq(GameData.battle("lad_quay").get("arena", "lad_quay"), "lad_quay", "Chapter 1's lad keeps his quay")


func test_slate_offers_one_match_per_chapter():
	var expect := {
		"": ["quay_tide", "quay_hedge", "jobs_end"],
		"missing_started": ["quay_tide", "quay_hedge", "quay_match_tide", "jobs_end"],
		"fire_started": ["quay_tide", "quay_hedge", "quay_match_tide", "quay_match_hedge", "jobs_end"],
		"trust_signed": ["quay_tide", "quay_hedge", "quay_match_tide", "quay_match_hedge", "quay_match_steam", "jobs_end"],
	}
	var flags := []
	for stage in ["", "missing_started", "fire_started", "trust_signed"]:
		if stage != "":
			flags.append(stage)
		var menus := _run(_state(flags), "quay_practice", ["jobs_end"])
		T.eq(menus[0], expect[stage], "slate at %s" % stage)


func test_each_match_pays_once_and_gives_experience():
	for id in ["tide", "hedge", "steam"]:
		var battle: String = "quay_match_" + id
		var b := GameData.battle(battle)
		T.ok(not b.get("spar", false), "%s is a proper match" % battle)
		T.ok(BattleRules.reward(b) > 0, "%s gives experience" % battle)
		var s := _state(["missing_started", "fire_started", "trust_signed"])
		# A loss or a draw pays nothing and leaves the match open.
		_run(s, "quay_practice", [battle], "lost")
		_run(s, "quay_practice", [battle], "left")
		T.ok(not s.has_flag(battle + "_won") and not s.has_flag(id + "_ticket"), "%s: nothing for a loss" % battle)
		var shown := []
		_run(s, "quay_practice", [battle], "won", shown)
		T.ok(s.has_flag(battle + "_won") and s.has_flag(id + "_ticket"), "%s: a ticket for the win" % battle)
		T.ok(shown.has("The two pairs share a bowl of water. Everyone has a rest."), "%s: everyone rests" % battle)
		# The ticket survives a save and spends at the stall like any other.
		s = GameStateData.from_dict(s.to_dict())
		s.party[0].hp = 1
		_run(s, "quay_stall", ["stall_purse", "stall_lunch"])
		T.eq(s.party[0].hp, s.party[0].max_hp(), "%s: lunch" % battle)
		T.ok(not s.has_flag(id + "_ticket"), "%s: ticket spent" % battle)
		# Won once: the slate says so and no second ticket.
		shown = []
		_run(s, "quay_practice", [battle], "won", shown)
		T.ok(shown.has("There's a tick beside that match on the slate. The practice bouts are still open."), "%s: once only" % battle)
		T.ok(not s.has_flag(id + "_ticket"))


func test_lad_in_the_cannery_yard():
	var rig := Fire.Rig.new()
	rig._start(Fire.END + CH5)
	var room: Harbour = await rig._enter("cannery")
	var enemy: Dictionary = GameData.battle("trust_lad").enemies[0]
	T.eq([enemy.species, int(enemy.level)], ["rivetusk", 17])
	T.eq(GameData.species(enemy.species).types, ["Rock"])
	T.ok(enemy.plans.has("stamp_twice"))
	var boar := room.actor_named("rivetusk")
	T.ok(boar != null and boar.visible, "Rivetusk stands beside the lad")
	var lad := room.find_npc("trust_lad")
	T.ok(lad != null and lad.visible, "Coyle's lad is in the yard")
	T.ok(room.find_npc("trust_lane_steps") != null, "Lane is still by the steps")
	# Walking away first changes nothing but the greeting.
	T.ok(rig._use(room, "trust_lad"), "reach the lad")
	var options: Array = Fire.Previous.new()._next_options(room)
	T.eq(options, ["trust_lad_fight", "trust_lad_leave"])
	room.dialogue.choose(1)
	await rig._play(room, [])
	T.ok(Game.state.guide.pages(Game.state).any(func(page): return page.id == "rivetusk" and "cannery" in page.places))
	T.ok(Game.state.has_flag("trust_lad_met") and not Game.state.has_flag("trust_lad_card"))
	rig._done()

	# The fight: losing or calling it off leaves the card; a win reads it.
	var s := _state(Fire.END + CH5 + ["trust_lad_met"])
	_run(s, "trust_lad", ["trust_lad_fight"], "lost")
	_run(s, "trust_lad", ["trust_lad_fight"], "left")
	T.ok(not s.has_flag("trust_lad_card"))
	var shown := []
	_run(s, "trust_lad", ["trust_lad_fight"], "won", shown)
	T.ok(s.has_flag("trust_lad_won") and s.has_flag("trust_lad_card"))
	T.ok(shown.any(func(t): return "Van door" in t and "Initialled C." in t), "the card is read")
	T.ok(BattleRules.reward(GameData.battle("trust_lad")) > 0, "the lad's fight gives experience")
	s.set_flag("gate_open")
	T.ok(Pages.places(s).any(func(n): return n.id == "cannery" and "van door" in n.text), "case file keeps the card")
	shown = []
	T.eq(_run(s, "trust_lad", [], "won", shown), [], "no second fight")
	T.ok(shown.has("I never showed you anything. Got it?"))

	# Confront has a way in once Kit's family call or the April van door card is known.
	var ways: Array = GameData.battle("trust_lad").confront.ways
	for way in ways:
		T.ok(not DlgRunner.holds(_state(CH5), way.needs), "%s not known at the start" % way.needs)
		T.ok(DlgRunner.holds(_state(CH5 + [way.needs]), way.needs))

	# Gone once the chapter is over.
	rig = Fire.Rig.new()
	rig._start(Fire.END + CH5 + ["chapter_five_done"])
	room = await rig._enter("cannery")
	lad = room.find_npc("trust_lad")
	T.ok(room.actor_named("rivetusk") == null)
	T.ok(lad == null or not lad.visible, "the lad leaves with the chapter")
	rig._done()


func test_lettie_closes_the_will_question_once_even_on_withdrawal():
	var s := _state(["fire_started", "lettie_truth"])
	var line := "I've told the solicitor to leave Ada's will alone."
	for visit in 3:
		if visit == 1:
			s.set_flag("lettie_challenge")
			s = GameStateData.from_dict(s.to_dict())
		var shown := []
		_run(s, "quay_match_hedge", [], "left", shown)
		T.eq(shown.has(line), visit == 1, "Lettie only follows up a challenge the player heard")
		T.ok(not s.has_flag("lettie_challenge"))
