extends RefCounted
## Nobody jumps to their mark in full view. Each scene starts from where play
## leaves people, and everyone on screen is followed step by step.

const Rig := preload("res://tests/integration/test_paper_trail.gd")
const Knew := preload("res://tests/integration/test_knew.gd")
const Five := Knew.Five
const Light := preload("res://tests/integration/test_last_light.gd")
const Eight := preload("res://world/chapter_eight.gd")
const Visitor := preload("res://world/kennel_visitor.gd")
const Mouse := preload("res://tests/integration/test_kennel_visitor.gd")
const Missing := preload("res://tests/integration/test_missing_opening.gd")
## Metres in one physics frame. A run is 0.09.
const STEP := 0.2

var tree := Engine.get_main_loop() as SceneTree


## Plays a scene at an easy pace, first choice every time, and watches it for
## `frames` or until it leaves the map. Returns the longest single move of each
## person in sight.
func _watch(room: Harbour, start: Callable, frames := 1500) -> Dictionary:
	var last := {}
	var worst := {}
	var look := func():
		for who: Walker in [room.rook, room.wick] + room.npcs():
			var p := who.global_position
			if who.is_visible_in_tree() and last.has(who):
				worst[who.name] = maxf(worst.get(who.name, 0.0), Vector2(p.x - last[who].x, p.z - last[who].z).length())
			if who.is_visible_in_tree():
				last[who] = p
			else:
				last.erase(who)
	look.call()
	start.call()
	look.call()
	for i in frames:
		await tree.physics_frame
		if not is_instance_valid(room) or tree.root.has_node("MapPassage") or not room.dialogue.is_open() \
				or room.dialogue.waiting_for_battle(): # The fight has its own staging.
			break
		look.call()
		if i % 60 == 59:
			if room.dialogue.choice_pending():
				room.dialogue.choose(0)
			else:
				room.dialogue.advance()
	T.ok(not worst.is_empty())
	return worst


func _check(scene: String, worst: Dictionary) -> void:
	for who in worst:
		T.ok(worst[who] < STEP, "%s: %s jumps %.2f m" % [scene, who, worst[who]])


func test_posters():
	for from in [Vector3(20.6, 0, 1.5), Vector3(21.7, 0, 0.7), Vector3(19.4, 0, 0.6)]:
		var rig := Light.Rig.new()
		rig._start(Light.BASE + ["cost_crew", "cost_escaped", "light_started", "light_vote"])
		var room := await rig._enter("harbour", from, Vector2.LEFT if from.x > 21 else Vector2.UP)
		_check("light_posters %s" % from, await _watch(room, func(): room.play_scene("light_landing")))
		T.ok(Game.state.has_flag("chapter_eight_done"), "played to the end")
		rig._done()


func test_grace_home():
	for from in [Vector3(-0.4, 0, -0.1), Vector3(1.0, 0, 0.6), Vector3(-1.0, 0, 0.2)]:
		var rig := Rig.new()
		rig._start(Light.BASE.filter(func(f): return not f.begins_with("cost") and not f.begins_with("chapter_s"))
				+ ["knew_started", "knew_letter", "knew_staff", "knew_latch", "knew_account"])
		var room := await rig._enter("grace_home", from, Vector2.UP)
		_check("knew_grace %s" % from, await _watch(room, func(): room.play_scene("knew_grace")))
		T.ok(Game.state.has_flag("knew_told"), "played to the end")
		rig._done()


func test_mouse():
	for late in [false, true]:
		for from in [Vector3(0.9, 0, 0.0), Vector3(-0.2, 0, 0.1), Vector3(1.4, 0, -0.9), Vector3(5.5, 0, -0.6)]:
			var rig := Mouse.Rig.new()
			rig._start(Mouse.CHAPTER + ["fire_noise", "fire_helped"])
			var room := await rig._enter("kennels", from, Vector2.LEFT)
			if late:
				Visitor.walk_kit(room, true)
				for i in 20:
					await tree.physics_frame
			_check("fire_mouse %s %s" % [late, from], await _watch(room, func(): room.play_scene("fire_mouse")))
			rig._done()


func _last_walk(long: bool, from: Vector3) -> Array:
	var rig := Light.Rig.new()
	rig._start(Light.BASE + ["light_started", "light_vote", "chapter_eight_done", "home_kit", "home_memorial",
		"home_walk", "home_path", "cost_escaped", "home_open"] + (["home_long"] if long else []))
	return [rig, await rig._enter("harbour", from, Vector2.LEFT)]


func test_finish():
	for long in [false, true]:
		for z in [0.4, -1.2, 2.3]:
			var walk: Array = await _last_walk(long, Vector3(-2.95, 0, z))
			_check("light_finish %s %s" % [long, z], await _watch(walk[1], func(): walk[1].play_scene("light_finish")))
			walk[0]._done()


func test_the_skipped_walk_happens_in_the_dark():
	var walk: Array = await _last_walk(false, Vector3(6, 0, 0.3))
	var room: Harbour = walk[1]
	var last := room.rook.global_position
	Eight._skip_walk(room)
	T.ok(Game.busy, "nobody can wander off meanwhile")
	var moved := 0.0
	for i in 90:
		await tree.physics_frame
		var step := room.rook.global_position.distance_to(last)
		last = room.rook.global_position
		moved += step
		if step > STEP:
			T.ok(room.get_node("SkippedWalk")._shade.modulate.a > 0.9, "in the dark")
	T.ok(moved > 8.0 and room.dialogue.is_open(), "at the bench")
	T.ok(not room.has_node("SkippedWalk"), "and the light comes back")
	walk[0]._done()


func test_wick_is_already_outside_the_practice():
	var rig := Rig.new()
	rig._start(Missing.END + ["missing_started", "missing_morning_done", "missing_letter_read", "missing_office",
		"missing_arrived", "missing_collar", "missing_bill", "missing_transfers"])
	T.eq(Missing.MP.step(Game.state), "depart")
	var room := await rig._enter("practice")
	MapPassage.cross(room, "practice_out")
	await tree.scene_changed
	room = tree.current_scene as Harbour
	var from := room.wick.global_position
	for i in 200:
		await tree.physics_frame
		if room.dialogue.is_open():
			break
	T.ok(room.dialogue.is_open(), "the scene plays by itself")
	T.ok(room.wick.global_position.distance_to(from) < STEP, "she was there when the picture came up")
	T.ok(room.wick.global_position.distance_to(Vector3(-3.04, 0, -0.52)) < STEP, str(room.wick.global_position))
	rig._done()


func test_safe():
	var rig := Rig.new()
	rig._start(Rig.ROAD + ["paper_road", "pen_open", "at_pen"])
	var room := await rig._enter("marsh_pen")
	room.chapter_two.pose("paper", "carrier")
	var kit: Sprite3D = room.chapter_two.cinema.actors.kit
	var last := kit.position
	room.chapter_two.pose("paper", "safe")
	var worst := 0.0
	for i in 90:
		worst = maxf(worst, kit.position.distance_to(last))
		last = kit.position
		await tree.physics_frame
	_check("paper_safe", {"Kit": worst})
	rig._done()
