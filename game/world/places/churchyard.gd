extends Place
## The hilltop stop and Ada's grave. The bus pulls away on the first visit.

var _bus: Sprite3D


func open() -> void:
	_bus = room.get_node("World/Bus")
	_bus.visible = room.congregation and not Game.state.has_flag("bus_arrived")


func tune(sound: HarbourSound) -> void:
	sound.hilltop = true
	sound.windy = true
	sound.gulls = true


func is_here(_npc: Npc) -> bool:
	return Game.state.has_flag("funeral_pending") and Game.state.has_flag("service_done")


func arrive() -> void:
	if not _bus.visible:
		return
	Game.busy = true
	# Start high on the bell tower and settle behind the travellers.
	var rig := room.rig
	var camera := rig.get_node("Camera") as Camera3D
	var sound := room.get_node("HarbourSound") as HarbourSound
	rig.set_physics_process(false)
	var stop := rig.position
	rig.position = Vector3(-3.6, 4.06, -2.72)
	camera.fov = 39.0
	rig.reset_physics_interpolation()
	var departure := room.create_tween()
	departure.tween_interval(0.68)
	departure.tween_callback(sound.play_cue.bind("bus"))
	departure.tween_property(_bus, "position:x", -23.0, 2.88).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	departure.parallel().tween_property(rig, "position", stop + Vector3(0, 0, 0.7), 2.82).set_trans(Tween.TRANS_SINE)
	departure.parallel().tween_property(camera, "fov", rig.fov, 2.82).set_trans(Tween.TRANS_SINE)
	await departure.finished
	_bus.hide()
	sound.play_cue("bell")
	await room.play_scene("arrival")
	rig.set_physics_process(true)
