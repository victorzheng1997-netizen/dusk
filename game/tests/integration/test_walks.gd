extends RefCounted
## People the story moves take real steps, at a real pace.

const Knew := preload("res://world/knew_stage.gd")
## Who walks, and which way they are ever seen walking.
const WALKS := {
	"croft": "right", "driver": "right", "coyle": "right", "handler": "right",
	"foster": "right", "grace": "right", "kit": "right", "pike": "up", "ferris": "up",
}


func test_everyone_who_walks_has_a_full_cycle():
	for who: String in WALKS:
		var seen := {}
		for i in 4:
			var path := "res://art/world/chars/%s/walk_%s_%d.png" % [who, WALKS[who], i]
			T.ok(ResourceLoader.exists(path), path)
			if ResourceLoader.exists(path):
				seen[(load(path) as Texture2D).get_image().get_data()] = true
		T.eq(seen.size(), 4, who + " has four different frames")


func test_coyle_walks_in_behind_the_fight():
	var tree := Engine.get_main_loop() as SceneTree
	var room := load("res://maps/harbour.tscn").instantiate() as Harbour
	tree.root.add_child(room)
	room.chapter_two._add_person("Coyle", "", "coyle", Vector3(22.9, 0, 1.25), "left")
	var coyle := room.get_node("Npcs/Coyle") as Npc
	var goal: Vector3 = HarbourLayout.ARENAS.lad_quay.centre + HarbourLayout.ARENAS.lad_quay.owner
	var frames := {}
	var fastest := [0.0, coyle.global_position]
	var sample := func():
		frames[coyle._sprite.texture.resource_path.get_file()] = true
		fastest[0] = maxf(fastest[0], coyle.global_position.distance_to(fastest[1]) * Engine.physics_ticks_per_second)
		fastest[1] = coyle.global_position
	tree.physics_frame.connect(sample)
	await room.stage.enter("lad_quay", {"p0": "wick"}, {"e0": "rivetusk"}, coyle)
	for i in 50:
		await tree.physics_frame
	tree.physics_frame.disconnect(sample)
	T.ok(coyle.global_position.distance_to(goal) < 0.01, "in place")
	T.eq(frames.keys().filter(func(f): return f.begins_with("walk_right_")).size(), 4, "every step shown")
	T.ok(fastest[0] < 8.0, "a brisk walk, not a slide: %.1f m/s" % fastest[0])
	T.eq(coyle.facing, "left", "facing Rook again")
	T.eq(coyle._sprite.texture.resource_path.get_file(), "idle_right_0.png")
	await room.stage.exit()
	T.ok(coyle.global_position.distance_to(Vector3(22.9, 0, 1.25)) < 0.01, "back where they were")
	room.free()


func test_a_fight_that_ends_early_puts_them_back():
	var tree := Engine.get_main_loop() as SceneTree
	var room := load("res://maps/harbour.tscn").instantiate() as Harbour
	tree.root.add_child(room)
	room.chapter_two._add_person("Coyle", "", "coyle", Vector3(22.9, 0, 1.25), "left")
	var coyle := room.get_node("Npcs/Coyle") as Npc
	await room.stage.enter("lad_quay", {"p0": "wick"}, {"e0": "rivetusk"}, coyle)
	await room.stage.exit()
	for i in 60:
		await tree.physics_frame
	T.ok(coyle.global_position.distance_to(Vector3(22.9, 0, 1.25)) < 0.01, "no walk left running")
	T.eq(coyle.facing, "left")
	room.free()


func test_a_painted_stand_in_walks_and_stops():
	var tree := Engine.get_main_loop() as SceneTree
	var room := Node3D.new()
	tree.root.add_child(room)
	var officer := Knew._person_prop(room, "Officer", "driver", Vector3(2, 0, 0), true)
	var sprite := officer.get_child(0) as Sprite3D
	var t := officer.create_tween()
	Knew.walk_prop(t, sprite, officer, "driver", Vector3.ZERO, 0.8)
	t.custom_step(0.35)
	T.eq(sprite.texture.resource_path.get_file(), "walk_right_3.png")
	T.eq(sprite.material_override.get_shader_parameter("tex"), sprite.texture)
	t.custom_step(60.0)
	T.ok(officer.position.is_zero_approx())
	T.eq(sprite.texture.resource_path.get_file(), "idle_right_0.png")
	room.free()


func test_whoever_is_on_the_phone_holds_it():
	var tree := Engine.get_main_loop() as SceneTree
	var room := load("res://maps/kennels.tscn").instantiate() as Harbour
	tree.root.add_child(room)
	var desk := room.get_node_or_null("World/PaperScenery/DeskReceiver") as Sprite3D
	var kit := room.find_npc("paper_kit")
	room.acting.props("kit_phone")
	T.eq(kit._sprite.texture.resource_path.get_file(), "pose_phone.png")
	T.ok(desk == null or not desk.visible, "off the cradle")
	room.acting.props("hang")
	T.eq(kit.pose, "")
	T.ok(desk == null or desk.visible)
	room.acting.props("rook_phone")
	T.eq(room.rook._sprite.texture.resource_path.get_file(), "pose_phone.png")
	room.acting.finish()
	T.ok(room.rook.pose != "phone" and (desk == null or desk.visible), "put back when the scene ends")
	room.free()


func test_pike_takes_the_quay_phone_off_its_hook():
	var tree := Engine.get_main_loop() as SceneTree
	var room := load("res://maps/harbour.tscn").instantiate() as Harbour
	tree.root.add_child(room)
	var box := room.get_node("Props/QuayPhone") as Sprite3D
	var at := box.position + Vector3(0.85, 0, 0.35)
	room.chapter_two._add_person("Pike", "cost_pike", "pike", at, "right")
	var pike := room.find_npc("cost_pike")
	room.acting.props("pike_phone")
	T.eq(pike._sprite.texture.resource_path.get_file(), "pose_phone.png")
	T.eq(pike.facing, "left", "facing the box")
	T.eq(box.texture.resource_path.get_file(), "quay_phone_off.png")
	room.acting.finish()
	T.eq(box.texture.resource_path.get_file(), "quay_phone.png")
	room.free()
