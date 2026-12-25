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
	for x in [-1.6, -0.4, 0.9, 1.9]:
		var rig := Rig.new()
		rig._start(preload("res://tests/integration/test_kennel_visitor.gd").CHAPTER + ["fire_noise", "fire_helped"])
		var room := await rig._enter("kennels", Vector3(x, 0, 0.2))
		T.ok(room.find_npc("fire_mouse") != null, "the Sootmouse is in the yard")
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
	var keeper := h.find_npc("keeper") as Npc
	var both := [{"p0": "wick", "p1": "gull"}, {"e0": "cindermoor", "e1": "sootmouse"}]
	# Once to see where they stand, then again with Tobias already there.
	await stage.enter("spar", both[0], both[1])
	var behind := stage.to_global(stage.fighters.e0.home) - Vector3(0, 0, 0.8)
	await stage.exit()
	keeper.global_position = behind
	await stage.enter("spar", both[0], both[1])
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


## Where a sprite is on the 640 by 360 screen, without its empty margins.
func _on_screen(cam: Camera3D, s: Sprite3D) -> Rect2:
	var art := s.texture.get_image().get_used_rect()
	var tall := s.texture.get_height()
	var foot := s.global_position + Vector3.UP * (s.offset.y - tall * 0.5) * s.pixel_size
	var side := cam.global_basis.x * (art.size.x * 0.5 * s.pixel_size * s.global_basis.get_scale().x)
	var low := foot + Vector3.UP * (tall - art.end.y) * s.pixel_size
	var high := foot + Vector3.UP * (tall - art.position.y) * s.pixel_size
	var scale := 360.0 / cam.get_viewport().get_visible_rect().size.y
	var a := cam.unproject_position(high - side) * scale
	var b := cam.unproject_position(low + side) * scale
	return Rect2(a, b - a).abs()


func test_kit_is_not_cut_in_half_when_the_vet_rings_back():
	var rig := Rig.new()
	rig._start(Rig.ROAD + ["home_next", "paper_cottage"])
	var room := await rig._enter("cottage", Vector3(0, 0, 2.4), Vector2.UP)
	var kit := room.find_npc("paper_kit")
	T.ok(kit and kit.visible)
	for shot in ["hall", "study"]:
		room._story_action(shot)
		room.rig._swing_tween.custom_step(10.0)
		await _frames(3)
		var at := _on_screen(room.rig.get_node("Camera"), kit._sprite)
		var screen := Rect2(0, 0, 640, 360)
		T.ok(screen.encloses(at) or not screen.intersects(at), "%s: %s" % [shot, at])
	room.acting.finish()
	rig._done()


## The rota is pale and hangs at head height. Behind a hat it looks worn.
func test_nobody_wears_the_ward_rota():
	var rig := Rig.new()
	rig._start(["cost_started"])
	var room := await rig._enter("cannery")
	var ward := preload("res://world/lower_ward.gd").new()
	room.add_child(ward)
	ward.begin(false)
	var rota: Sprite3D
	for s in ward.yard.find_children("*", "Sprite3D", true, false):
		if s.texture and s.texture.resource_path.ends_with("ward_rota.png"):
			rota = s
	T.ok(rota != null)
	for cue in ["enter", "bell", "yard", "stairs", "papers", "listen", "sightline", "account", "point"]:
		ward.cue(cue)
		ward.cast.settle()
		if ward._move and ward._move.is_valid():
			ward._move.custom_step(10.0)
		await _frames(3)
		var sheet := _on_screen(ward.camera, rota)
		for id in ward.cast._sprites:
			var who := _on_screen(ward.camera, ward.cast._sprites[id])
			T.ok(not who.grow(3).intersects(sheet), "%s: %s behind %s" % [cue, sheet, id])
	ward.close()
	rig._done()


func test_wick_walks_to_a_scene_that_starts_far_from_her():
	var rig := Rig.new()
	rig._start(["fire_started"])
	var room := await rig._enter("harbour", Vector3(8.5, 0, -1.5), Vector2.LEFT)
	room.wick.global_position = room.rook.global_position + Vector3(-3.2, 0, 0.3)
	room.acting._pair()
	var still := 0.0
	var last := room.wick.global_position
	for i in 90:
		await _frames(1)
		var moved := room.wick.global_position.distance_to(last)
		last = room.wick.global_position
		if not "walk" in room.wick._sprite.texture.resource_path:
			still += moved
	T.ok(still < 0.35, "slid %s m standing still" % still)
	T.ok(absf(last.x - room.rook.global_position.x) < 1.2, "and she gets there")
	T.ok("idle" in room.wick._sprite.texture.resource_path, room.wick._sprite.texture.resource_path)
	room.acting.finish()
	rig._done()


func test_kit_lowers_their_hand_once_croft_has_the_papers():
	var rig := Rig.new()
	rig._start(["cost_started"])
	var room := await rig._enter("cannery")
	var ward := preload("res://world/lower_ward.gd").new()
	room.add_child(ward)
	ward.begin(false)
	for cue in ["enter", "stairs", "papers"]:
		ward.cue(cue)
		ward.cast.settle()
	T.ok(ward.cast._sprites.kit.texture.resource_path.ends_with("idle_right_0.png"), ward.cast._sprites.kit.texture.resource_path)
	T.ok(ward.cast._sprites.croft.texture.resource_path.ends_with("pose_read.png"))
	ward.close()
	rig._done()


func test_the_field_guides_marks_stay_on_the_page():
	var before := Game.state
	Game.new_game()
	var view: Control = preload("res://ui/field_guide_view.gd").new()
	var keys := Label.new()
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(keys)
	root.add_child(view)
	var pages: Array[Dictionary] = []
	for i in 20:
		var e: Dictionary = Game.state.guide.pages(Game.state)[0].duplicate()
		e.unread = true
		pages.append(e)
	view.open(pages, keys)
	var marks := view.find_children("*", "ColorRect", true, false).filter(func(r): return r.size == Vector2(4, 4))
	T.eq(marks.size(), 19)
	for m in marks:
		T.ok(m.global_position.x >= 372 and m.global_position.x + 4 <= 552, str(m.global_position))
	view.free()
	keys.free()
	Game.state = before


func test_the_save_card_names_a_place_once():
	var before := [Game.state, Game.save_path]
	Game.new_game()
	Game.save_path = "user://test_save_card.json"
	Game.state.map = "cannery"
	SaveSystem.save(Game.state, Game.save_path)
	var card: Control = preload("res://ui/menu_preview.gd").new()
	(Engine.get_main_loop() as SceneTree).root.add_child(card)
	for there in [["cannery", 1], ["marsh", 2]]:
		Game.state.map = there[0]
		card.show_item("Save")
		var words := " ".join(card.find_children("*", "Label", true, false).map(func(l): return l.text))
		T.eq(words.count(SaveSlots.PLACES.cannery) + words.count(SaveSlots.PLACES.marsh), there[1], words)
	card.free()
	DirAccess.remove_absolute(Game.save_path)
	Game.state = before[0]
	Game.save_path = before[1]
