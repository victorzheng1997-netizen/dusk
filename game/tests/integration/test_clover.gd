extends RefCounted
## Clover, the Thistlehop in Ada's vegetable patch. Optional, from Kit reading
## Ada's letter in Chapter 6, and befriended without a fight.

const Five := preload("res://tests/integration/test_trust_investigations.gd")
const Fire := Five.Fire
const Pages := preload("res://case/case_pages.gd")

const CH6 := ["chapter_five_done", "knew_started"]


func _clover(room: Harbour) -> Npc:
	return room.find_npc("garden_clover") as Npc


func _here(room: Harbour) -> bool:
	var npc := _clover(room)
	return npc != null and npc.visible


func test_clover_waits_for_the_letter_then_joins():
	var rig := Fire.Rig.new()
	var run := Five.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + CH6)
	var room: Harbour = await rig._enter("harbour")
	T.ok(not _here(room), "nobody in the patch before Kit reads the letter")
	Game.state.set_flag("knew_letter")
	room = await rig._enter("harbour")
	T.ok(_here(room), "Clover is in the patch after the letter")
	T.eq(room.action_for({"label": "garden_clover", "actor": _clover(room)}), "Approach")

	# Walking away leaves it be, and it stays for later.
	await run._talk(rig, room, "garden_clover", ["garden_clover_leave"])
	T.ok(Game.state.has_flag("saw_thistlehop"))
	T.ok(not Game.state.knows("thistlehop"))
	T.ok(Pages.people(Game.state).any(func(p): return p.id == "thistlehop"),
			"the case file remembers the patch")
	room = await run._continue(rig, "after leaving Clover")
	room = await rig._enter("harbour")
	T.ok(_here(room), "still in the patch on a later visit")

	# The second visit skips the introduction.
	var before := Game.state.log.size()
	await run._talk(rig, room, "garden_clover", ["garden_clover_offer", "garden_clover_join"])
	T.ok(not Game.state.log.slice(before).any(func(l): return "That's Ada's cabbage." in l.text),
			"no second introduction")
	T.ok(Game.state.knows("thistlehop"))
	var clover: Creature = (Game.state.party + Game.state.resting).filter(
			func(c): return c.species_id == "thistlehop")[0]
	T.eq(clover.own_name(), "Clover")
	T.eq(clover.level, 15)
	room = await run._continue(rig, "after Clover joins")
	room = await rig._enter("harbour")
	T.ok(not _here(room), "the patch is empty once Clover has joined")
	rig._done()


func test_clover_never_appears_before_chapter_six():
	var rig := Fire.Rig.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE)
	var room: Harbour = await rig._enter("harbour")
	T.ok(not _here(room), "Chapter 5 has no Clover")
	T.ok(room.get_node_or_null("Props/AdaVegetables") != null or room.find_child("AdaVegetables", true, false) != null,
			"Ada's patch is always there")
	rig._done()


## From the path, Rook used to kneel where the gorse hid Clover eating the leaf.
func test_rook_kneels_where_clover_can_be_seen():
	var rig := Fire.Rig.new()
	var run := Five.new()
	rig._start(Fire.END + Five.BASE + Five.LEADS_DONE + CH6 + ["knew_letter"])
	var room: Harbour = await rig._enter("harbour")
	room.rook.position = Vector3(4.55, 0, -5.2)
	room.dialogue_requested.emit("garden_clover")
	for i in 60:
		await rig.tree.physics_frame
	T.ok(room.rook.position.z < -5.9, "Rook steps clear of the gorse: %s" % room.rook.position)
	await run._follow(rig, room, ["garden_clover_leave"])
	rig._done()
