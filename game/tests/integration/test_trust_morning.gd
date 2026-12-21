extends RefCounted
## Chapter 5, Friday morning: from the flat after Kit's callback to Kit
## signing her statement at the kennels. Real map changes, real dialogue.

const Fire := preload("res://tests/integration/test_fire_opening.gd")
const Flat := preload("res://tests/integration/test_trust_flat.gd")

## Lines that tell the routes apart. Keep them in step with the script.
## Kit's statement, read back on every route.
const READBACK := "wouldn't let me leave the ward"
## Kit's account of asking Coyle for time off: new unless Rook has heard it.
const CONFESSION := "I went to Coyle"
## That Ada wanted Kit at the pier: news only if Kit never said so in Chapter 2.
const MEETING := "She wanted me at the pier at midnight"

const BASE := ["fire_started", "fire_notice", "fire_calls", "fire_bus", "fire_heard", "fire_waiting",
	"chapter_four_done", "fire_route", "trust_callback"]


func _said(text: String) -> bool:
	return Game.state.log.any(func(line): return text in line.text)


## Waits out any change of map and returns the room that ends up current.
func _settled(rig) -> Harbour:
	var room: Harbour = await Fire.Previous.new()._after_fade(rig)
	for i in 4:
		await rig.tree.process_frame
	return rig.tree.current_scene as Harbour


## Plays whatever is on screen to the end, through any map changes, taking
## the first option at every choice. Returns each menu's option labels.
func _play_through(rig) -> Array:
	var menus := []
	var room: Harbour = await _settled(rig)
	for hop in 6:
		var box := room.dialogue
		for i in 6000:
			if not box.is_open() and not box.waiting_for_battle():
				break
			if box.choice_pending():
				menus.append(box._choice_options.map(func(o): return o.label))
				box.choose(0)
			else:
				box.advance()
			if i % 12 == 0:
				await rig.tree.process_frame
		var next: Harbour = await _settled(rig)
		if next == room and not next.dialogue.is_open():
			break
		room = next
	return menus


func test_friday_morning_through_kit_signing():
	var histories := [
		["kit_private_note", "trust_wash_key"],
		["missing_private_account", "trust_gate_slip", "fire_tell_later"],
		["kit_partial", "kit_limit_kept", "trust_wash_key"],
		["trust_gate_slip"],
	]
	for history in histories:
		var rig := Fire.Rig.new()
		rig._start(Fire.END + BASE + history)
		var known: bool = history.has("kit_private_note") or history.has("missing_private_account")
		var partial: bool = history.has("kit_partial")
		var via_wick: bool = history.has("trust_gate_slip")
		var room := await rig._enter("fire_flat")
		T.ok(not room.dialogue.is_open(), "%s: the flat opens quiet" % [history])

		# The second choice waits in the flat and changes nothing.
		T.ok(rig._use(room, "wick_idle" if via_wick else "fire_notebook"), "%s: offer" % [history])
		var options: Array = Fire.Previous.new()._next_options(room)
		T.eq(options.size(), 2, "%s: leave or wait" % [history])
		var before := Game.state.flags.duplicate()
		room.dialogue.choose(1)
		await rig._play(room, [])
		room = await _settled(rig)
		T.eq(room.map_id, "fire_flat", "%s: waiting stays put" % [history])
		T.eq(Game.state.flags, before, "%s: waiting sets nothing" % [history])

		# Continue while waiting replays nothing.
		T.ok(Game.continue_game())
		room = await rig._enter(Game.state.map)
		T.eq(room.map_id, "fire_flat")
		T.ok(not room.dialogue.is_open(), "%s: no replay in the flat" % [history])

		# The first choice leaves for Friday; the morning plays itself out.
		T.ok(rig._use(room, "fire_notebook" if via_wick else "wick_idle"), "%s: offer again" % [history])
		T.eq(Fire.Previous.new()._next_options(room).size(), 2)
		room.dialogue.choose(0)
		var menus := await _play_through(rig)
		room = rig.tree.current_scene as Harbour
		T.eq(room.map_id, "kennels", "%s: ends at the kennels" % [history])
		T.eq(menus, [["trust_walk_go", "trust_walk_ask"], ["trust_sign"]],
				"%s: the walk up to the works, then the pencil" % [history])
		T.ok(not room.dialogue.is_open(), "%s: control returns" % [history])
		T.ok(not Game.busy, "%s: not busy" % [history])

		# What Kit says depends on what Rook already knows.
		T.ok(Game.state.has_flag("trust_signed"), "%s: Kit signs" % [history])
		T.eq(_said("putting words in her mouth"), history.has("fire_tell_later"))
		T.eq(_said("I couldn't get her to pick up"), not known)
		T.ok(_said(READBACK), "%s: statement read back" % [history])
		T.eq(_said(CONFESSION), not known, "%s: Coyle account only if new" % [history])
		T.eq(_said(MEETING), not known and not partial, "%s: the meeting only if new" % [history])

		# Earlier choices survive, and Continue lands in the yard with nothing replaying.
		for f in history + ["trust_callback", "fire_route", "chapter_four_done"]:
			T.ok(Game.state.has_flag(f), "%s: kept %s" % [history, f])
		T.eq(Game.state.has_flag("trust_gate_slip"), via_wick)
		T.eq(Game.state.has_flag("trust_wash_key"), not via_wick)
		T.eq(Fire.Slots.describe(Game.save_path).part, "Chapter 5")
		var after := Game.state.flags.duplicate()
		T.ok(Game.continue_game())
		T.eq(Game.state.flags, after, "%s: the save holds every flag" % [history])
		room = await rig._enter(Game.state.map)
		T.eq(room.map_id, "kennels")
		for i in 10:
			await rig.tree.process_frame
		T.ok(not room.dialogue.is_open(), "%s: no forced replay after Continue" % [history])
		rig._done()
