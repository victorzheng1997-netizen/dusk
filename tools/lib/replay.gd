extends SceneTree
## Plays one shot list without a window and logs everything the story can
## change, one line per change: "frame  what  value". tools/compare.sh runs
## this on two versions of the game and compares the logs. It names no game
## class, so it also loads against older versions.
##   godot --headless --fixed-fps 60 --path game --script <this> -- \
##     --dev-shot=<json> --replay-log=<txt>


class Watch extends Node:
	const FRAME_LIMIT := 60000
	const SCENES := ["GullScene", "InnLife", "Prologue", "Homecoming", "Acting"]
	const SOUND := ["indoors", "works", "tavern", "marsh", "hilltop", "has_clock", "city_street"]
	var log_file: FileAccess
	var frame := 0
	var seen := {}
	var now := {}

	func _init() -> void:
		# Last in the frame, so everyone has finished moving.
		process_priority = 10000
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		frame += 1
		now = {}
		var game := get_tree().root.get_node("Game")
		var map := get_tree().current_scene
		if map and map.is_node_ready() and map.get("map_id") != null:
			_map(map)
		_story(game)
		for key in seen:
			if not now.has(key):
				log_file.store_line("%d\t%s\tgone" % [frame, key])
		for key in now:
			if seen.get(key) != now[key]:
				log_file.store_line("%d\t%s\t%s" % [frame, key, now[key]])
		seen = now
		if frame >= FRAME_LIMIT:
			printerr("replay: still going after %d frames" % frame)
			get_tree().quit(3)

	func _story(game: Node) -> void:
		var state = game.state
		now["busy"] = str(game.busy)
		for flag in state.flags:
			now["flag " + flag] = str(state.flags[flag])
		now["case file"] = JSON.stringify(state.case_file.to_dict())
		for i in state.party.size():
			var c = state.party[i]
			now["party %d" % (i + 1)] = "%s level %d, %d HP, %d XP" % [c.species_id, c.level, c.hp, c.xp]

	func _map(map: Node) -> void:
		now["map"] = map.map_id
		for path in ["Rook", "Wick", "GullScene/Guide", "Npcs/Kit/Pip"]:
			if map.has_node(path):
				_actor(path, map.get_node(path))
		for n in map.get_node("Npcs").get_children():
			_actor(n.name, n)
		# Someone walking off, or a puppy and its basket.
		for n in map.get_children():
			if n is CharacterBody3D and not n.name in ["Rook", "Wick"]:
				_actor("extra " + n.name.validate_node_name(), n)
		for id in SCENES:
			if map.has_node(id):
				now["scene " + id] = "running"
		_scenery(map, "World", 2)
		# Godot numbers unnamed nodes across the whole game, so a new menu
		# elsewhere renames them. Count them in order instead.
		var numbers := RegEx.create_from_string("@\\d+")
		var lights := {}
		for light in map.find_children("*", "Light3D", true, false):
			# Flames flicker at random.
			if light.get_script() == null:
				var path := numbers.sub(str(map.get_path_to(light)), "", true)
				lights[path] = lights.get(path, 0) + 1
				now["light %s %d" % [path, lights[path]]] = "%s %.2f" % [light.is_visible_in_tree(), light.light_energy]
		var camera := get_viewport().get_camera_3d()
		if camera:
			now["camera"] = "%s tilt %.3f lens %.2f" % [_at(camera.global_position), camera.global_rotation.x, camera.fov]
		var box = map.get("dialogue")
		if box:
			now["words"] = "%s: %s" % [box._name.text, box._text.text] if box.is_open() else "closed"
			now["letters shown"] = str(box._text.visible_characters)
			now["note"] = box._toast.text if box._toast.visible else ""
		var battle = map.get("battle")
		if battle:
			now["battle"] = battle.hud.words() if battle.visible_now() else "closed"
		var cues = map.get("cues")
		if cues:
			now["prompt"] = cues.word.text if cues.plate.visible else ""
		if map.has_node("HarbourSound"):
			var sound := map.get_node("HarbourSound")
			now["room sound"] = " ".join(SOUND.filter(func(key): return sound.get(key) == true))

	func _actor(label: String, n: Node3D) -> void:
		var pose := []
		for key in ["facing", "pose", "pose_facing"]:
			if n.get(key):
				pose.append(str(n.get(key)))
		now[label] = "%s %s%s" % [_at(n.global_position), " ".join(pose), "" if n.is_visible_in_tree() else " hidden"]

	func _scenery(map: Node, path: String, depth: int) -> void:
		for n in map.get_node(path).get_children():
			if not n is Node3D:
				continue
			var id := path + "/" + n.name.validate_node_name()
			var picture := ""
			if n is Sprite3D and n.texture:
				picture = " " + n.texture.resource_path.get_file()
			now[id] = "%s%s%s" % [_at(n.position), picture, "" if n.visible else " hidden"]
			if depth > 1:
				_scenery(map, path + "/" + n.name, depth - 1)

	func _at(p: Vector3) -> String:
		return "(%.3f, %.3f, %.3f)" % [p.x, p.y, p.z]


func _init() -> void:
	_start.call_deferred()


func _start() -> void:
	# As fast as the machine allows. Game time still runs at 60 fps.
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	var watch := Watch.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--replay-log="):
			watch.log_file = FileAccess.open(arg.get_slice("=", 1), FileAccess.WRITE)
	if watch.log_file == null or not root.has_node("Game"):
		printerr("replay: no log file, or the game didn't load")
		quit(2)
		return
	root.add_child(watch)
	change_scene_to_file("res://ui/title_screen.tscn")
