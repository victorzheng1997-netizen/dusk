extends RefCounted
## The Last Light. Checkpoints are durable story facts, never dialogue offsets.
const Stage := preload("res://world/cost_stage.gd")
const Shot := preload("res://world/knew_stage.gd")
const PIER := Vector3(4.1, 0, 1.2)
const BENCH := Vector3(-3.6, 0, 1.05)
const FERRY := Vector3(20.6, 0, 0.55)


static func destination(s: GameStateData) -> Dictionary:
	if not s.has_flag("chapter_seven_done") or s.has_flag("home_walk"):
		return {}
	if not s.has_flag("light_started"):
		return {"map": s.map, "scene": "wick_idle", "goal": "Talk to Wick to start Chapter 8."}
	if not s.has_flag("light_vote"):
		return {"map": "harbour", "scene": "light_check", "goal": "Meet Kit at the head of the pier."}
	if not s.has_flag("chapter_eight_done"):
		return {"map": "harbour", "scene": "light_landing", "goal": "Join Kit at the ferry landing on the east quay."}
	if not s.has_flag("home_kit"):
		return {"map": "kennels", "scene": "kennel_books", "goal": "Meet Kit at the kennel desk."}
	if not s.has_flag("home_memorial"):
		return {"map": "harbour", "scene": "light_grace", "goal": "Meet Grace at the bench west of the pier."}
	return {"map": "cottage", "scene": "ada_cups", "goal": "Go home to Ada's kitchen."}


static func walking() -> bool:
	return Game.state.has_flag("home_walk") and not Game.state.has_flag("home_done")


## A quit during the fade can leave the pre-travel save in the kitchen.
static func recover_walk(s: GameStateData) -> void:
	if s.has_flag("home_walk") and not s.has_flag("home_done") and s.map != "harbour":
		s.map = "harbour"
		s.position = Vector3(8.5, 0, -3.38)
		s.facing = Vector2.DOWN


static func remind_walk(room: Harbour) -> void:
	if not room.dialogue.toast_visible():
		room.dialogue.show_toast("Walk west or hold {confirm} to skip to the bench.", 3.0)


static func walk_step(room: Harbour, delta: float) -> bool:
	var at := room.rook.global_position
	var long_way := Game.state.has_flag("home_long")
	# Keep Wick a few paces ahead on the short route. She waits by the bench.
	if not long_way:
		room.wick.story_mark = Vector3(maxf(BENCH.x, at.x - 1.65), 0, clampf(at.z + 0.4, -1.0, 1.6))
	var reached := at.x <= (BENCH.x - 0.65 if long_way else BENCH.x + 0.65) and absf(at.z) < 2.5
	# Wait for release after the route choice. A tap to advance cannot skip the walk.
	var held := float(room.get_meta("walk_hold", -1.0))
	if not Input.is_action_pressed("confirm"):
		held = 0.0
	elif held >= 0:
		held += delta
	room.set_meta("walk_hold", held)
	if reached:
		room.play_scene("light_finish")
	elif held >= 0.85:
		_skip_walk(room)
	return reached or held >= 0.85


## The rest of the walk goes by in the dark.
static func _skip_walk(room: Harbour) -> void:
	var dark := MapPassage.new()
	dark.name = "SkippedWalk"
	room.dialogue.dismiss_toast()
	room.add_child(dark)
	dark.cover(false)
	await dark.create_tween().tween_property(dark._shade, "modulate:a", 1.0, 0.28).finished
	room.play_scene("light_finish")
	await dark.create_tween().tween_property(dark._shade, "modulate:a", 0.0, 0.32).finished
	dark.queue_free()


static func scene_for(map: String, label: String) -> String:
	var s := Game.state
	if label == "wick_idle":
		if not s.has_flag("light_started"):
			return "light_offer"
		if walking() and map == "harbour" and not s.has_flag("home_path"):
			return "light_walk"
		return "light_hint"
	if map == "cottage" and label == "paper_phone":
		return "paper_phone_quiet"
	if map == "marsh" and label == "tide_staff":
		return "light_gauge"
	if map == "records" and label == "paper_sam":
		return "light_sam" if s.has_flag("light_vote") else "light_counter"
	if map == "kennels" and label in ["kennel_books", "paper_kit"]:
		if s.has_flag("home_kit"):
			return "light_visit" if label == "paper_kit" else "light_books"
		return "light_home" if s.has_flag("chapter_eight_done") else "light_hint" if s.has_flag("light_started") else "light_offer"
	if map == "office" and label == "ledger":
		return "light_records" if s.has_flag("light_vote") else "light_copy"
	var next := destination(s)
	if next.get("map") == map:
		if label == next.scene:
			match label:
				"ada_cups": return "light_kitchen"
				"light_landing": return "light_custody" if s.has_flag("cost_caught") else "light_posters"
			return label
	return ""


static func evening_sun(stage: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "LastLight"
	sun.rotation_degrees = Vector3(-22, -55, 0)
	sun.light_color = Color("ffb561")
	sun.light_energy = 2.55
	sun.set_meta("preset_shadow", true)
	sun.shadow_enabled = Game.options.graphics != "low"
	sun.directional_shadow_max_distance = 38.0
	stage.add_child(sun)


## The quay and water store their lamp reflections separately from the lights.
## Keep the change local to this visit, including when the player skips the walk.
static func _unlit_west_lamp(room: Harbour, stage: Node3D) -> void:
	for path in ["Lights/LampWestLight", "Props/LampWest/Glass", "Fx/MothsLampWest", "Fx/DustLampWest"]:
		Stage._hide_during(room, path, stage)
	var lamp := room.get_node("Lights/LampWestLight") as OmniLight3D
	for surface in ["QuaySlab", "QuayWet", "Water"]:
		var mesh := room.get_node("World/" + surface) as MeshInstance3D
		var original := mesh.material_override as ShaderMaterial
		if not original:
			continue
		var key := "reflect_pos" if surface == "Water" else "sources"
		var sources: PackedVector4Array = original.get_shader_parameter(key).duplicate()
		for i in sources.size():
			if is_equal_approx(sources[i].x, lamp.position.x):
				var local := original.duplicate() as ShaderMaterial
				sources[i] = Vector4.ZERO
				local.set_shader_parameter(key, sources)
				mesh.material_override = local
				stage.tree_exited.connect(mesh.set_material_override.bind(original), CONNECT_ONE_SHOT)
				break


static func setup(room: Harbour) -> void:
	var s := Game.state
	if not s.has_flag("light_started"):
		return
	Stage._retire_all(room)
	Stage._clear_props(room)
	var next := destination(s)
	if room.map_id == "cottage" and next.get("scene") == "ada_cups":
		room.get_node("Triggers/AdaCups").action_text = "Put the kettle on"
	if room.map_id == "harbour":
		if walking():
			# Low western sunlight reaches the whole quay. Restore the street
			# lamp with the rest of the evening scenery when Home closes.
			var stage := Stage._ensure_stage(room)
			_unlit_west_lamp(room, stage)
			evening_sun(stage)
		if s.has_flag("home_memorial"):
			Stage._prop(Stage._ensure_stage(room), "Bench", "bench", BENCH)
		match next.get("scene", ""):
			"light_check":
				Stage._person(room, "CouncilKit", "light_check", "kit", PIER, "left", "kit")
				Stage._person(room, "CouncilMayor", "", "harrow", PIER + Vector3(1.3, 0, -1), "left", "harrow")
				Stage._person(room, "CouncilPike", "", "pike", PIER + Vector3(2.40, 0, -0.45), "left", "pike")
				Stage._person(room, "CouncilFerris", "", "ferris", PIER + Vector3(-1.55, 0, -1.15), "right", "ferris")
				Stage._person(room, "CouncilClerk", "", "dispatch_clerk", PIER + Vector3(-0.45, 0, -1.55), "right", "dispatch_clerk")
				var table := Stage.Fixtures.new()
				table.name = "Table"
				Stage._ensure_stage(room).add_child(table)
				table.position = PIER + Vector3(1.17, 0, -0.3)
				table.scenery = table
				table._table(0, 0, 1.9)
				table._box(Vector3(0,0.84,0), Vector3(1.94,0.03,1.12), "whitewash", "a8b6be")
				table._box(Vector3(0,0.7,0.56), Vector3(1.94,0.29,0.03), "whitewash", "91a6af")
			"light_landing":
				var stage := Stage._ensure_stage(room)
				for path in ["Props/GullBoat", "Props/LampGate", "GullScene/Guide"]:
					Stage._hide_during(room, path, stage)
				Stage._person(room, "LandingKit", "light_landing", "kit", FERRY, "left", "kit")
				if not s.has_flag("cost_caught"):
					Stage._prop(stage, "Board", "civic_board", FERRY + Vector3(1.18, 0, -0.4))
			"light_grace":
				Stage._prop(Stage._ensure_stage(room), "Bench", "bench", BENCH)
				Stage._person(room, "BenchGrace", "light_grace", "grace", BENCH + Vector3(-0.65, 0, 0.32), "right", "grace")
	room.refresh()


static func before(room: Harbour, label: String) -> void:
	match label:
		"light_check":
			room.dialogue.dismiss_toast()
			room.acting._ghost_posts(2.0, 6.9, PIER.z)
			if Game.state.has_flag("light_opened"):
				pose(room, "cups")
			Shot._place(room.rook, PIER + Vector3(-1, 0, 0.15), "right")
			Shot._hold_wick(room, PIER + Vector3(-1.9, 0, 0.45), "right", "sit")
			Shot._frame(room, PIER + Vector3(0.2, 0.25, -0.6), 25, 19, true)
			Stage._hold(room, "light_check", "")
			if Game.state.has_flag("light_kit"):
				pose(room, "statement")
			if Game.state.has_flag("light_ticket"):
				pose(room, "timber")
			if Game.state.has_flag("light_corroborated"):
				if Game.state.has_flag("light_showed_finding"):
					pose(room, "finding")
					pose(room, "reverse")
				pose(room, "reaction")
		"light_posters", "light_custody":
			room.acting._ghost_posts(18.0, 23.0, -0.2)
			var rook_at := FERRY + Vector3(-1, 0, 0.15)
			var wick_at := FERRY + Vector3(-1.8, 0, 0.4)
			if label == "light_custody":
				Shot._place(room.rook, rook_at, "right")
				Shot._hold_wick(room, wick_at, "right", "sit")
				_launch(room)
			else:
				room.acting.walk_to(room.rook, rook_at, "right")
				room.acting.walk_to(room.wick, wick_at, "right", "sit")
				Shot._frame(room, FERRY, 22, 18, false)
		"light_home":
			Stage.before_dialogue(room, "cost_choice")
			var book := Stage._prop(Stage._ensure_stage(room), "Book", "cannery_ledger", Vector3(6.5, 0.82, -2.19))
			book.scale = Vector3.ONE * 0.65
			var pip := Stage._person(room, "DeskPip", "", "pip", Vector3(6.6, 0.85, -2.15), "left", "pip")
			pip.collision_layer = 0
			pip.set_physics_process(false)
			pip._sprite.pixel_size = WorldScale.px(0.48)
			pip.set_pose("hide")
			Shot._frame(room, Vector3(6.13,0.32,-1.82), 25, 13, true)
		"light_grace":
			room.acting._ghost_posts(-4.8, -2, BENCH.z)
			Shot._place(room.rook, BENCH + Vector3(0.7, 0, 0.32), "left")
			Shot._hold_wick(room, BENCH + Vector3(1.45, 0, 0.6), "left", "sit")
			Shot._frame(room, BENCH, 18, 16.5, true)
		"light_kitchen":
			Shot._place(room.rook, Vector3(-5.95, 0, 1.6), "right")
			Shot._hold_wick(room, Vector3(-5.0, 0, 1.96), "left", "sleep")
			# A resting friend can occupy the same spot beside the table.
			# Harbour.refresh restores the household when the scene ends.
			for resident in room.npcs():
				if resident.dlg_label == "home_gull" or (resident.dlg_label.begins_with("home_")
						and resident.position.distance_to(Vector3(-3.92, 0, 1.8)) < 1.15):
					resident.set_present(false)
			var gull := Stage._person(room, "TinGull", "", "gull", Vector3(-3.92, 0, 1.8), "left", "gull")
			gull.collision_layer = 0
			gull.set_pose("crouch")
			var offer := "laundry_folded"
			if Game.state.has_flag("home_money"):
				offer = "ada_sealed"
			elif Game.state.has_flag("home_hands"):
				offer = "clock_mantel"
			var stage := Stage._ensure_stage(room)
			Stage._hide_during(room, "World/KitchenStool", stage)
			Stage._prop(stage, "Promise", offer, Vector3(-4.88, 0.84, 1.05))
			if Game.state.has_flag("home_money"):
				Stage._prop(stage, "Phone", "flat_phone", Vector3(-3.59, 0.84, 0.86))
			Shot._frame(room, Vector3(-4.32, 0.38, 1.25), 28, 17, true)
		"light_walk":
			room.rook.face_toward(room.rook.global_position + Vector3.LEFT)
		"light_finish":
			room.dialogue.dismiss_toast()
			var long_way := Game.state.has_flag("home_long")
			var p := BENCH + Vector3(-0.67 if long_way else 0.67, 0, 0.45)
			var wick_at := p + Vector3(1.65 if long_way else -0.85, 0, 0.12)
			var ways := ["right", "left"] if long_way else ["left", "right"]
			var skipped := room.has_node("SkippedWalk")
			if skipped:
				Shot._place(room.rook, p, ways[0])
				Shot._place(room.wick, wick_at, ways[1])
			room.acting.walk_to(room.rook, p, ways[0])
			if not long_way: # Otherwise "return" brings her round the bench.
				room.acting.walk_to(room.wick, wick_at, ways[1], "sit")
			room.acting._ghost_posts(-5, -1.7, BENCH.z)
			Shot._frame(room, BENCH + Vector3(0, 0.15, 0.65), 20, 17, skipped)


## Where the near rim runs across the painting of the boat, left to right.
const NEAR_RIM := [Vector2(0, 49), Vector2(12, 49), Vector2(20, 53), Vector2(40, 58), Vector2(60, 60), Vector2(80, 61),
	Vector2(140, 62), Vector2(160, 60), Vector2(180, 57), Vector2(200, 54), Vector2(220, 49), Vector2(240, 41), Vector2(256, 28)]


## The side of the boat nearest us, on its own. Passengers go between this and
## the whole painting, so the far side is behind them and their legs are inside.
static func _near_side(boat: Texture2D) -> Texture2D:
	var side := boat.get_image()
	if side.is_compressed():
		side.decompress()
	side.convert(Image.FORMAT_RGBA8)
	for i in NEAR_RIM.size() - 1:
		var from: Vector2 = NEAR_RIM[i]
		var to: Vector2 = NEAR_RIM[i + 1]
		for x in range(int(from.x), int(to.x)):
			var rim := roundi(lerpf(from.y, to.y, (x - from.x) / (to.x - from.x)))
			side.fill_rect(Rect2i(x, 0, 1, rim), Color.TRANSPARENT)
	return ImageTexture.create_from_image(side)


static func _launch(room: Harbour) -> void:
	var stage := Stage._ensure_stage(room)
	# Afloat beside the steps, as deep in the water as the boats at their moorings.
	var draught := 24.0 * 0.83 / WorldScale.TEXELS_PER_METRE
	var at := FERRY + Vector3(-1.15, HarbourLayout.WATER_Y - draught, 4.5)
	var boat := Stage._prop(stage, "Launch", "moored_boat", at)
	boat.scale = Vector3.ONE * 0.83
	var side := Stage._prop(boat, "NearSide", "moored_boat", Vector3(0, 0, 0.09))
	side.texture = _near_side(boat.texture)
	Stage._prop(boat, "Books", "case_shut", Vector3(1.05, 0.8, 0.05))
	# They face west, the way it leaves, clear of the steps.
	# Use the same cap as the slip officer so the escort reads separately from Pike on shore.
	for row in [["FerryCoyle", "coyle", 0.4], ["Escort", "driver", -0.6]]:
		var actor := Stage._person(room, row[0], "", row[1], at + Vector3(row[2], 0.12, 0.03), "left", "")
		actor.collision_layer = 0
		actor.set_physics_process(false)
		actor.get_node("Shadow").hide() # It would lie on the water.
	Shot._frame(room, FERRY + Vector3(-0.5, -0.75, 2.85), 26, 26, true)


static func pose(room: Harbour, cue: String) -> void:
	match cue:
		"private":
			room.acting._face(room.rook, "left")
			room.acting.props("rook_phone")
			Shot._frame(room, Vector3(6.05, 0.43, -1.56), 23, 12, false)
		"replace":
			room.acting.props("hang")
			room.acting._face(room.rook, "right")
			room.rook.set_pose("")
			Shot._frame(room, Vector3(6.13, 0.32, -1.82), 25, 13, false)
		"admit":
			Shot._frame(room, PIER + Vector3(1.28, 0.85, -1.05), 17, 8.8, false)
		"reaction":
			Stage._hold(room, "light_check", "")
			Shot._frame(room, PIER + Vector3(-0.42, 0.45, 0.0), 21, 11.8, false)
		"hand":
			room.acting._hold(room.rook, "pet")
			room.acting._hold(room.wick, "chin")
		"save":
			Game.autosave()
		"cups":
			var cups := Stage._prop(Stage._ensure_stage(room), "Cups", "tea_pair", PIER + Vector3(0.66, 0.90, -0.25))
			cups.scale = Vector3.ONE * 0.52
		"reverse":
			var stage := Stage._ensure_stage(room)
			var finding := stage.get_node_or_null("Finding") as Sprite3D
			if finding:
				finding.hide()
				var back := Stage.Fixtures.new()
				back.name = "Reverse"
				stage.add_child(back)
				back.scenery = back
				back._box(finding.position + Vector3(0, 0.01, -0.12), Vector3(0.32, 0.012, 0.36), "whitewash", "ead8bc")
		"paper":
			var record := Stage._ensure_stage(room).get_node_or_null("Record") as Sprite3D
			if record:
				var wind := record.create_tween()
				wind.tween_property(record, "rotation:z", 0.35, 0.17)
				wind.tween_property(record, "rotation:z", 0, 0.22)
			var mayor := room.get_node_or_null("Npcs/CouncilMayor") as Npc
			if mayor:
				mayor.set_pose("adjust")
		"vote":
			Shot._frame(room, PIER + Vector3(0.2,0.25,-0.6), 25, 19, false)
			Stage._hold(room, "light_check", "")
			var mayor := room.get_node_or_null("Npcs/CouncilMayor") as Npc
			if mayor:
				mayor.set_pose("adjust")
				mayor.create_tween().tween_property(mayor, "position:z", PIER.z - 1.65, 0.52)
			var ferris := room.get_node_or_null("Npcs/CouncilFerris") as Npc
			if ferris:
				room.acting._frames(room.acting._track(ferris), ferris, ["downcast", "stop", ""], 0.42)
		"sleepers":
			Shot._frame(room, Vector3(-4.48, 0.22, 1.91), 26, 15, false)
		"ticks":
			var gull := room.get_node_or_null("Npcs/TinGull") as Npc
			if gull:
				var tick := room.acting._track(gull)
				for i in 3:
					room.acting._frames(tick, gull, ["peck", "crouch"], 0.31)
		"chin":
			room.acting._hold(room.rook, "pet")
			room.acting._hold(room.wick, "chin")
			room.wick.position = room.rook.position + Vector3(0.93, 0, 0.1)
		"return":
			room.acting.walk_to(room.wick, BENCH + Vector3(0.16, 0, 0.57), "left", "sit")
		"dusk":
			Shot._frame(room, BENCH + Vector3(0, 0, 4.55), 29, 24, false)
			var sun := Stage._ensure_stage(room).get_node_or_null("LastLight") as DirectionalLight3D
			if sun:
				sun.create_tween().tween_property(sun, "light_energy", 0.0, 1.2)
		"wake":
			Shot._frame(room, Vector3(-4.61, 0.3, 1.8), 23, 16, false)
			var wake := room.acting._track(room.wick)
			room.acting._frames(wake, room.wick, ["peek", "listen", "sniff"], 0.25)
			wake.tween_property(room.wick, "position", room.rook.position + Vector3(0.8, 0, 0.15), 0.32)
		"statement", "timber", "finding":
			var at := PIER + Vector3(0.97, 0.87, -0.14)
			var page: String = {"statement": "van_manifest", "timber": "transport_tag", "finding": "council_finding"}[cue]
			var sheet := Stage._prop(Stage._ensure_stage(room), "Finding" if cue == "finding" else "Record", page,
					at + Vector3(0.45 if cue == "finding" else -0.34, 0, 0))
			sheet.rotation.x = -1.18
			var mayor := room.get_node_or_null("Npcs/CouncilMayor") as Npc
			if mayor:
				mayor.set_pose("notes" if cue == "finding" else "open")
			Shot._frame(room, PIER + Vector3(0.38, 0.55, -0.36), 36 if cue == "statement" else 21, 12 if cue == "statement" else 14, false)
		"phone", "kit", "pip":
			var kit := Stage._find_frames(room, "kit")
			if kit:
				kit.set_pose("")
				if cue == "phone":
					room.acting.props("kit_phone")
			var pip := Stage._find_frames(room, "pip")
			if pip and cue == "pip":
				pip.set_pose("show")
				var book := Stage._ensure_stage(room).get_node_or_null("Book") as Sprite3D
				if book:
					book.create_tween().tween_property(book, "position:x", 6.0, 0.35)
		"closer":
			var grace := room.find_npc("light_grace")
			if not grace:
				return
			grace.set_pose("look")
			var step := grace.create_tween()
			grace.stroll(step, Vector3(BENCH.x + 0.12, grace.position.y, grace.position.z), 0.6)
			step.tween_callback(grace.set_pose.bind("look"))
		"note":
			var stage := Stage._ensure_stage(room)
			var promise := stage.get_node_or_null("Promise") as Sprite3D
			if promise:
				promise.create_tween().tween_property(promise, "position", Vector3(-3.58, 0.84, 1.36), 0.32)
			var note := Stage._prop(stage, "Note", "cottage_note", Vector3(-4.85, 0.86, 1.16))
			note.scale = Vector3.ONE * 1.45
			Shot._frame(room, Vector3(-4.88, 0.45, 1.2), 32, 15, false)
		"poster":
			var poster := Stage._prop(Stage._ensure_stage(room), "Notice", "ada_open", FERRY + Vector3(1.18, 0.63, -0.31))
			poster.scale = Vector3.ONE * 2.1
			var likeness := WorldScale.sprite(preload("res://art/world/chars/coyle/idle_right_0.png"))
			likeness.scale = Vector3.ONE * 0.14
			likeness.position = Vector3(0, 0.05, 0.02)
			poster.add_child(likeness)
			var kit := room.find_npc("light_landing")
			if kit:
				room.acting.walk_to(kit, FERRY + Vector3(1.96, 0, 0.08), "left", "take")
			room.acting.walk_to(room.rook, FERRY + Vector3(0.41, 0, 0.08), "right", "reach")
			Shot._frame(room, FERRY + Vector3(1.18, 0.12, 0), 21, 16, false)
		"ferry":
			var boat := Stage._ensure_stage(room).get_node_or_null("Launch") as Sprite3D
			if boat:
				var trip := boat.create_tween().set_parallel()
				for actor in [boat, room.get_node_or_null("Npcs/FerryCoyle"), room.get_node_or_null("Npcs/Escort")]:
					if actor:
						trip.tween_property(actor, "position:x", -7.0, 2.3).as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			var kit := room.find_npc("light_landing")
			if kit:
				kit.face_direction(Vector2.LEFT)
				kit.set_pose("")
			room.acting._face(room.rook, "left")
			room.acting._face(room.wick, "left")


static func after(room: Harbour, label: String) -> Array:
	if label == "light_home":
		var kit := Stage._find_frames(room, "kit")
		if kit:
			kit.set_pose("")
	if label == "light_walk":
		remind_walk(room)
	room.wick.input_override = null
	room.wick.set_pose("")
	room.rig.release(room.rook.global_position)
	var s := Game.state
	if label == "light_offer" and s.has_flag("light_started"):
		if not s.has_flag("cost_caught") and not s.has_flag("cost_escaped"):
			s.set_flag("cost_caught" if s.has_flag("cost_van") else "cost_escaped")
		return ["harbour", Vector3(8.4, 0, 0.1), Vector2.LEFT, ""]
	if label in ["light_custody", "light_posters"]:
		return ["kennels", Vector3.INF, Vector2.RIGHT, ""]
	if walking() and label in ["light_kitchen", "light_hint"] and not s.has_flag("home_path"):
		return ["harbour", Vector3(8.5, 0, -3.38), Vector2.DOWN, ""]
	setup(room)
	return []
