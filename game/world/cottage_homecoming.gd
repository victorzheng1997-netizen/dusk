class_name CottageHomecoming
extends Node
## Wick knows the house. Her search plays before any dialogue. On a
## mid-scene quit the arrival save still starts at the front door.

@onready var rook: Walker = $"../Rook"
@onready var wick: Follower = $"../Wick"
@onready var camera: CameraRig = $"../CameraRig"


func play() -> void:
	Game.busy = true
	wick.running = true
	rook.input_override = Vector2.ZERO
	await _walk(wick, Vector2(-3.35, -1.54))
	wick.set_pose("search")
	await _wait(0.52)
	await _walk(wick, Vector2(2.29, -1.58))
	wick.set_pose("listen")
	await _wait(0.42)
	await _walk(wick, Vector2(3.31, 0.97))
	await _walk(wick, Vector2(5, 0.97))
	wick.face_toward(Vector3(5, 0, -2))
	# Climb at the tread slope, then disappear beyond the landing.
	await _flight(false)
	wick.hide()
	await _walk(rook, Vector2(4.98, 1.02))
	rook.face_toward(Vector3(5, 0, -2))
	await _wait(0.64)
	wick.show()
	await _flight(true)
	wick.running = false
	await _walk(wick, Vector2(3.78, 1.12))
	wick.face_toward(rook.global_position)
	rook.face_toward(wick.global_position)
	wick.set_pose("uneasy")
	camera.frame_story(Vector3(4.42, 0.18, 1.11), 21, 15.0)
	await _wait(1.12)
	await get_parent().dialogue.run("ada_homecoming")
	get_parent().acting.finish()
	camera.release()
	wick.input_override = null
	rook.input_override = null
	wick._trail.clear()
	wick._side = -1.0
	get_parent().refresh()
	Game.autosave()
	queue_free()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


func _walk(who: Walker, to: Vector2) -> void:
	# Follow the ordinary collision and gait code on the floor.
	for i in 180:
		var d := to - Vector2(who.position.x, who.position.z)
		if d.length() < 0.055:
			break
		who.input_override = (d / 0.54).limit_length(1.0)
		await get_tree().physics_frame
	who.input_override = Vector2.ZERO
	who.velocity = Vector3.ZERO


func _flight(descend: bool) -> void:
	# The stair is a map exit with a blocking collider. Only the scripted
	# crossing leaves the floor. Animate feet and follow the flame in 3D.
	wick.set_physics_process(false)
	var foot := Vector3(5, 0, 0.99)
	var top := Vector3(5, 2.55, -3.06)
	wick.facing = "down" if descend else "up"
	var sound := get_node("../HarbourSound") as HarbourSound
	var count := 54 if descend else 43
	for i in count:
		var t := float(i+1) / count
		wick.position = foot.lerp(top, 1.0-t if descend else t)
		wick._animate(get_physics_process_delta_time(), 3.6)
		if i % 12 == 2:
			sound.play_cue("paw")
		await get_tree().physics_frame
	wick.set_pose("")
	if descend:
		wick.set_physics_process(true)
