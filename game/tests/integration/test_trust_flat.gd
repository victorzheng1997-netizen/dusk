extends RefCounted

const Fire := preload("res://tests/integration/test_fire_opening.gd")


func test_trust_callback_and_continue():
	for helped in [false, true]:
		for key in [false, true]:
			var rig := Fire.Rig.new()
			var flags := Fire.END + ["fire_started", "fire_notice", "fire_calls", "fire_bus",
				"fire_heard", "fire_waiting", "chapter_four_done", "fire_rota" if key else "fire_route"]
			if helped:
				flags.append("fire_helped")
			if key:
				flags.append("missing_invited_wick")
			rig._start(flags)
			var room := await rig._enter("fire_flat")
			T.ok(rig._use(room, "wick_idle"))
			await rig._play(room, ["wait"])
			T.ok(not Game.state.has_flag("trust_callback"))
			T.ok(rig._use(room, "fire_notebook" if key else "wick_idle"))
			var plan := ["key" if key else "slip"]
			await rig._play(room, plan)
			T.eq(plan, [])
			T.eq(room.rook.pose, "")
			T.ok(room.wick.input_override == null)
			T.eq(Fire.Slots.describe(Game.save_path).part, "Chapter 5")
			T.ok(Game.continue_game())
			T.ok(Game.state.has_flag("trust_callback"))
			T.eq(Game.state.has_flag("trust_gate_slip"), not key)
			T.eq(Game.state.has_flag("trust_wash_key"), key)
			T.eq(Game.state.has_flag("fire_rota"), key)
			T.eq(Game.state.log.any(func(line): return "I rang you this morning" in line.text), helped)
			T.ok(Fire.Previous.new()._lead("kennels", "safe with Kit"))
			room = await rig._enter(Game.state.map)
			T.ok(not room.dialogue.is_open())
			T.ok(rig._use(room, "fire_notebook"))
			await rig._play(room, [])
			T.ok(Game.state.log.any(func(line): return "get the light" in line.text))
			rig._done()
