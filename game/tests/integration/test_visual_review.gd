extends RefCounted
## Holds the staging and layout fixes from the visual review of 21 December.

const Rig := preload("res://tests/integration/test_paper_trail.gd")
const Eight := preload("res://world/chapter_eight.gd")
const Visitor := preload("res://world/kennel_visitor.gd")


func _frames(n: int) -> void:
	for i in n:
		await (Engine.get_main_loop() as SceneTree).physics_frame


func test_tobias_and_the_phone_box_leave_the_close_ups():
	var rig := Rig.new()
	rig._start([])
	var room := await rig._enter("harbour", Vector3(8.5, 0, -3.4), Vector2.UP)
	var tobias := room.find_npc("keeper")
	room.acting.begin("ada_door")
	T.ok(not tobias._sprite.visible)
	room.acting.finish()
	T.ok(tobias._sprite.visible and tobias.get_node("Shadow").visible, "back after the scene")
	var phone := room.get_node("Props/QuayPhone") as Sprite3D
	room.chapter_two._add_person("Clover", "garden_clover", "tinclaw", Vector3(3.6, 0, -6.2), "left")
	room.acting.begin("garden_clover")
	T.ok(not phone.visible)
	room.acting.finish()
	T.ok(phone.visible)
	rig._done()


func test_wick_waits_in_front_of_the_boat_when_kit_is_met_from_the_right():
	var rig := Rig.new()
	rig._start([])
	var room := await rig._enter("harbour", Vector3(11.9, 0, -2.9), Vector2.LEFT)
	room.acting.begin("kit")
	T.ok(room.wick.story_mark.z > (room.get_node("Props/Boat") as Node3D).position.z + 0.5)
	T.ok(room.wick.footing(room.wick.story_mark).is_finite(), "there's room to stand")
	room.acting.finish()
	rig._done()


func test_rook_stays_off_kit_at_the_washhouse_from_either_side():
	for x in [-1.6, 1.9]:
		var rig := Rig.new()
		rig._start(["chapter_two_done", "chapter_three_done", "fire_started", "fire_notice", "fire_noise"])
		var room := await rig._enter("kennels", Vector3(x, 0, 0.2))
		var kit := room.get_node("Npcs/Kit") as Walker
		Visitor.land_kit(room)
		Visitor.frame(room)
		await _frames(150)
		T.ok(absf(room.rook.position.x - kit.position.x) > 0.6, "from %s Rook ends at %s" % [x, room.rook.position.x])
		room.acting.finish()
		rig._done()


## The launch sits in the water, and its passengers sit in the launch.
func test_the_passengers_are_inside_the_launch():
	var rig := Rig.new()
	rig._start(["cost_started", "light_started", "light_vote", "cost_caught", "chapter_six_done", "chapter_seven_done"])
	var room := await rig._enter("harbour")
	Eight.before(room, "light_custody")
	var boat := room.get_node("World/CostStage/Launch") as Sprite3D
	var near := boat.get_node("NearSide") as Sprite3D
	T.ok(boat.global_position.y < HarbourLayout.WATER_Y, "afloat")
	for id in ["FerryCoyle", "Escort"]:
		var who := room.get_node("Npcs/" + id) as Npc
		T.ok(boat.global_position.z < who.global_position.z and who.global_position.z < near.global_position.z, id)
		T.ok(not who.get_node("Shadow").visible)
	var side := near.texture.get_image()
	T.eq(side.get_pixel(125, 50).a, 0.0, "the seat and the far side are cut away")
	T.eq(side.get_pixel(125, 80).a, 1.0, "the hull is still there")
	rig._done()


func test_nobody_else_is_seen_against_a_fighter():
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	var stage := h.stage
	await stage.enter("spar", {"p0": "wick", "p1": "gull"}, {"e0": "cindermoor", "e1": "sootmouse"})
	var keeper := h.find_npc("keeper") as Npc
	keeper.global_position = stage.to_global(stage.fighters.e0.home) - Vector3(0, 0, 0.8)
	stage._clear_the_view()
	await _frames(30)
	T.ok(keeper._sprite.modulate.a < 0.01 and not keeper.get_node("Shadow").visible, "gone from behind the fighter")
	await stage.exit()
	T.ok(keeper._sprite.modulate.a == 1.0 and keeper.get_node("Shadow").visible, "and back after")
	h.free()


## The longest things anybody says over a fight, with two against two.
func test_what_an_owner_says_stays_on_screen_and_off_the_plates():
	var before := Game.state
	Game.new_game()
	Game.state.party = [Creature.create("wick", 18), Creature.create("thistlehop", 16)] as Array[Creature]
	var h: Harbour = load("res://maps/harbour.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	var b := h.battle
	T.ok(b.prepare("cost_coyle"))
	var npc := h.chapter_two._add_person("Coyle", "", "coyle", Vector3(17.9, 0, 1.3), "left")
	await h.stage.enter("lad_quay", b.lineup(false), b.lineup(true), npc)
	b.start(h.stage)
	for t in ["Get up!", "I kept this service running when nobody else would."]:
		for i in 400:
			if b.pending():
				break
			b.hud._waiting = false
			await (Engine.get_main_loop() as SceneTree).process_frame
		b.hud._remark.text = b.hud._in_two(t)
		b.hud._remark_by = "owner"
		b.hud._follow()
		var words := Rect2(b.hud._remark.position, b.hud._remark.size)
		T.ok(Rect2(0, 0, 640, 360).encloses(words), "%s %s" % [t, words])
		for id: String in b.hud._plates:
			T.ok(not b.hud.plate_rect(id).intersects(words), "%s: %s %s over %s" % [t, id, b.hud.plate_rect(id), words])
			for other: String in b.hud._plates:
				T.ok(other == id or not b.hud.plate_rect(id).intersects(b.hud.plate_rect(other)), "%s over %s" % [id, other])
	h.free()
	Game.state = before
	Game.busy = false
