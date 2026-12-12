extends Node
## The kitchen and bus stop are fresh instances of the present-day maps.
## The memory never changes a shared environment, a door or a party member.

@onready var room: Harbour = get_parent()


func _ready() -> void:
	room.wick.hide()
	room.wick.set_physics_process(false)
	var world := room.get_node("Environment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	world.environment.ambient_light_color = Color("#F5D4AC")
	world.environment.ambient_light_energy = 1.12
	if room.map_id == "cottage":
		# Begin halfway across the kitchen, looking up to Ada on the landing.
		# Keep Rook above the dialogue panel by the table and the front door.
		if not Game.state.has_position():
			room.rook.position = Vector3(0, 0, 0.25)
			room.rook.face_toward(Vector3(5, 0, -1))
			room.rook.reset_physics_interpolation()
		var kitchen := room.get_node("CameraRig") as CameraRig
		kitchen.limits_z = Vector2(-1.55, 2.45)
		kitchen.look_ahead_z = -0.58
		kitchen.position = kitchen._goal()
		kitchen.reset_physics_interpolation()
		for spot in room.triggers():
			spot.dlg_label = "morning_bus" if spot.dlg_label == "go_out" else "morning_" + spot.dlg_label
		for window in ["WestWindow", "EastWindow"]:
			var pane := room.get_node("World/" + window) as Sprite3D
			pane.modulate = Color(1.75, 1.48, 1.17)
			var light := room.get_node("Lights/" + window) as OmniLight3D
			light.light_color = Color("#F8C786")
			light.light_energy = 4.0
			light.omni_range = 6.0
		return
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	sun.light_color = Color("#F5D4AC")
	sun.light_energy = 1.05
	world.environment.fog_enabled = false
	world.environment.volumetric_fog_enabled = false
	room.get_node("World/Mist").hide()
	var basket := WorldScale.sprite(preload("res://art/world/props/cottage_basket.png"))
	basket.name = "Basket"
	basket.position = room.rook.position + Vector3(0.88, 0, 0.08)
	add_child(basket)
	room.rook.face_toward(basket.position)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#F8C786")
	glow.light_energy = 1.45
	glow.omni_range = 1.22
	glow.position = Vector3.UP * 0.4
	basket.add_child(glow)
	var breath := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(glow, "light_energy", 0.4, 0.85)
	breath.tween_property(glow, "light_energy", 1.45, 0.7)
	var rig := room.get_node("CameraRig") as CameraRig
	rig.frame_story(basket.position + Vector3(-0.45, 0.08, 0), 19, 16)
	room.dialogue.request_sound.disconnect(room.acting.sound)
	room.dialogue.request_sound.connect(_cue)


func _cue(cue: String) -> void:
	room.get_node("HarbourSound").play_cue(cue)
	if cue == "bedding":
		var bob := create_tween()
		bob.tween_property($Basket, "rotation_degrees:z", 6.0, 0.15)
		bob.tween_property($Basket, "rotation_degrees:z", 0.0, 0.26)
	elif cue == "bus_memory":
		room.rook.hide()
		$Basket.hide()
		room.get_node("HarbourSound").play_cue("bus")
		create_tween().tween_property(room.get_node("World/Bus"), "position:x", -23.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func arrive() -> void:
	if room.map_id == "cottage":
		if not Game.state.has_flag("morning_began"):
			await room._run_dialogue("before_we_left")
		return
	await room.dialogue.run("morning_goodbye")
	MapPassage.cross(room, "morning_bus")
