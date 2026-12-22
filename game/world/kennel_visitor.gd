extends RefCounted
## Chapter 4: the Sootmouse that comes back to the kennels for Ada's jumper.
## The mouse stays by the washhouse from the noise in the yard until the bus.

const MOUSE := Vector3(0.32, 0, -0.76)
const JUMPER := Vector3(0.28, 0.01, -0.84)
const ROOK := Vector3(2.0, 0, -1.0)
## For anyone who comes from the quay side, so Rook never stands across Kit.
const ROOK_WEST := Vector3(-1.75, 0, -0.75)
const WICK := Vector3(1.6, 0, -0.55)
const KIT := Vector3(-0.95, 0, -0.95)
const KIT_DESK := Vector3(7.78, 0, -1.5)
## Round the office wall and across the front of the yard.
const KIT_ROUTE := [KIT_DESK, Vector3(7.3, 0, -0.75), Vector3(3.4, 0, -0.1), Vector3(0.6, 0, 0.1), KIT]
const KIT_SPEED := 2.9
const STRIDE := 0.11
const HURRY := 1.8


static func _here(s: GameStateData) -> bool:
	return s.has_flag("fire_noise") and not s.has_flag("fire_bus")


static func _kit_out(s: GameStateData) -> bool:
	return s.has_flag("fire_noise") and not s.has_flag("fire_calls")


static func add(room: Harbour) -> void:
	var s := Game.state
	if room.map_id != "kennels" or not s.has_flag("fire_started") or s.has_flag("fire_bus"):
		return
	var mouse := room.chapter_two._add_person("Sootmouse", "fire_mouse", "sootmouse", MOUSE, "right")
	var shadow := mouse.get_node("Shadow") as MeshInstance3D
	shadow.scale = Vector3(0.55, 1, 0.55)
	var jumper := WorldScale.sprite(load("res://art/world/props/mouse_jumper.png"))
	jumper.name = "Jumper"
	jumper.position = JUMPER
	room.get_node("World").add_child(jumper)


static func presence(s: GameStateData) -> int:
	return 1 if _here(s) else 0


static func refresh(room: Harbour) -> void:
	var s := Game.state
	var mouse := room.find_npc("fire_mouse")
	if mouse:
		room.get_node("World/Jumper").visible = _here(s)
		mouse.set_pose("curl" if s.has_flag("fire_mouse_won") else "")
	var kit := room.get_node("Npcs/Kit") as Walker
	if not kit.has_meta("walk"):
		# At the desk, both sides of the handoff need the same depth.
		kit.position = KIT if _kit_out(s) else KIT_DESK


## Kit follows Rook out to the yard, and goes back to the phone afterwards.
static func walk_kit(room: Harbour, out: bool) -> void:
	land_kit(room)
	var kit := room.get_node("Npcs/Kit") as Walker
	var route := KIT_ROUTE.duplicate()
	if not out:
		if not kit.position.is_equal_approx(KIT):
			return
		route.reverse()
	kit.position = route[0]
	# Rook may be standing on the way.
	kit.collision_layer = 0
	var walk := kit.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	kit.set_meta("walk", walk)
	kit.facing = "left" if out else "right"
	var frame := 0
	for i in range(1, route.size()):
		var from: Vector3 = route[i - 1]
		var to: Vector3 = route[i]
		var steps := maxi(1, roundi(from.distance_to(to) / KIT_SPEED / STRIDE))
		for n in steps:
			walk.tween_callback(_stride.bind(kit, frame % 4))
			walk.tween_property(kit, "position", from.lerp(to, float(n + 1) / steps), STRIDE)
			frame += 1
	walk.tween_callback(func():
		kit.remove_meta("walk")
		kit.collision_layer = 1
		kit.set_pose("")
		kit.facing = "right" if out else "left")


static func _stride(kit: Walker, n: int) -> void:
	# The walker's own walk, a frame at a time, mirrored the way it faces.
	kit._walk_time = (n + 0.5) / Walker.WALK_FPS
	kit._animate(0.0, kit.walk_speed)


## Wherever Kit was going, they're there now.
static func land_kit(room: Harbour) -> void:
	var kit := room.get_node_or_null("Npcs/Kit") as Walker
	if kit and kit.has_meta("walk"):
		(kit.get_meta("walk") as Tween).custom_step(60.0)


## The three of them round the jumper.
static func frame(room: Harbour) -> void:
	var acting := room.acting
	var kit := room.get_node("Npcs/Kit") as Walker
	var mouse := room.find_npc("fire_mouse")
	if not mouse:
		return
	var west := room.rook.position.x < (KIT.x + MOUSE.x) * 0.5
	acting._step_clear(ROOK_WEST if west else ROOK)
	acting._face(room.rook, "right" if west else "left")
	if kit.has_meta("walk"):
		# Rook got here first. Kit hurries over while they talk.
		(kit.get_meta("walk") as Tween).set_speed_scale(HURRY)
	else:
		acting._face(kit, "right")
	mouse.facing = "right"
	# Head towards the mouse, with the flame on her tail well clear of it.
	var wick := room.wick
	wick.story_mark = WICK
	var walk := acting._track(wick)
	wick.step_to(walk, WICK)
	walk.tween_callback(func():
		wick.input_override = Vector2.ZERO
		acting._face(wick, "left"))
	acting._close_up(MOUSE + Vector3(-0.1 if west else 0.3, 0.32, 0.05), 27, 14.5)


## After the fight, with the conversation still running.
static func pose(room: Harbour, cue: String) -> void:
	var mouse := room.find_npc("fire_mouse")
	if not mouse:
		return
	mouse.show()
	var wick := room.wick
	if cue == "mouse_rest" and wick.pose == "sprawl":
		return # Already lying beside it. Let them be.
	frame(room)
	mouse.set_pose("curl" if cue == "mouse_rest" else "")
	if cue == "mouse_rest":
		wick.position = WICK
		wick.reset_physics_interpolation()
		wick.velocity = Vector3.ZERO
		wick.input_override = Vector2.ZERO
		room.acting._face(wick, "left")
		room.acting._frames(room.acting._track(wick), wick, ["sniff", "lower", "sprawl"], 0.22)


## With the mouse still to settle, Confirm reaches it before Wick, who waits
## beside it and would answer first.
static func comes_first(room: Harbour) -> bool:
	if room.map_id != "kennels" or not _kit_out(Game.state):
		return false
	var mouse := room.find_npc("fire_mouse")
	if not mouse:
		return false
	var d := room._flat(mouse.global_position - room.rook.global_position)
	return d.length() <= Harbour.REACH and room._in_front(d)
