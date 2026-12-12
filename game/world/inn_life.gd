extends Node
## The taproom keeps moving during interviews. Upstairs the arrival save
## precedes the whole joke, so quitting halfway through can safely replay it.

const GUESTS := [
	[preload("res://art/world/props/inn_regular_a_0.png"), preload("res://art/world/props/inn_regular_a_1.png"), preload("res://art/world/props/inn_regular_a_2.png")],
	[preload("res://art/world/props/inn_regular_b_0.png"), preload("res://art/world/props/inn_regular_b_1.png"), preload("res://art/world/props/inn_regular_b_2.png")],
]
@onready var wick: Follower = $"../Wick"
@onready var rook: Walker = $"../Rook"
@onready var rig: CameraRig = $"../CameraRig"
var keeper: Npc
var guests: Array[Sprite3D] = []
var elapsed := 0.0
var sleeping := false


func _ready() -> void:
	if get_parent().map_id == "inn":
		Game.state.set_flag("inn_visited")
		keeper = get_parent().find_npc("bryony")
		guests = [$"../World/Guest0", $"../World/Guest1"]
		return
	Game.state.set_flag("room_visited")
	sleeping = not Game.state.has_flag("bed_claimed")
	if sleeping:
		wick.set_physics_process(false)
		wick.get_node("Shadow").hide()
		wick.position = $"../World/Bed".position + Vector3(0.21, WorldScale.px(29), 0.045)
		wick.reset_physics_interpolation()
		wick.face_toward(wick.position + Vector3.RIGHT)
		wick.set_pose("sleep")
	else:
		set_process(false)


func _process(delta: float) -> void:
	elapsed += delta
	if sleeping:
		if wick.pose in ["sleep", "sleep_breathe"]:
			var next := "sleep_breathe" if fmod(elapsed, 2.45) > 1.43 else "sleep"
			if wick.pose != next:
				wick.set_pose(next)
		return
	for i in 2:
		var phase := fmod(elapsed + i * 2.55, 6.3 if i == 0 else 4.65)
		var frame := 2 if phase < 0.71 else (1 if phase < 1.04 or phase > (6.0 if i == 0 else 4.35) else 0)
		if guests[i].texture != GUESTS[i][frame]:
			guests[i].texture = GUESTS[i][frame]
	if not Game.busy:
		var gesture := "polish" if fmod(elapsed, 7.1) < 2.1 else ""
		if keeper.pose != gesture or keeper.facing != "right":
			keeper.face_toward(keeper.position + Vector3.RIGHT)
			keeper.set_pose(gesture)


func play() -> void:
	Game.busy = true
	for i in 180:
		var d := Vector2(-1.02, -0.53) - Vector2(rook.position.x, rook.position.z)
		if d.length() < 0.055:
			break
		rook.input_override = (d / 0.54).limit_length()
		await get_tree().physics_frame
	rook.input_override = Vector2.ZERO
	rook.velocity = Vector3.ZERO
	rook.face_toward(rook.position + Vector3.LEFT)
	rig.frame_story(Vector3(-2.06, 0.4, -0.92), 22, 15.0)
	await get_tree().create_timer(0.82).timeout
	await get_parent().dialogue.run("bed_claimed")
	Game.busy = true
	set_process(false)
	sleeping = false
	rig.release()
	if Game.state.has_flag("inn_rest_pending"):
		await rest(true)
	else:
		wick.set_pose("peek")
		var hop := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		hop.tween_interval(0.25)
		hop.tween_callback(wick.set_pose.bind("alert"))
		hop.tween_property(wick, "position", Vector3(-2.46, 1.11, -1.08), 0.18).set_trans(Tween.TRANS_SINE)
		hop.tween_property(wick, "position", Vector3(-2.1, 0, -0.5), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await hop.finished
		_wake()
	rook.input_override = null
	Game.busy = false
	Game.autosave()


func _wake() -> void:
	wick.position = Vector3(-2.1, 0, -0.5)
	wick.reset_physics_interpolation()
	wick.set_pose("")
	wick._trail.clear()
	wick._side = -1.0
	wick.get_node("Shadow").show()
	wick.set_physics_process(true)


func rest(first_visit := false) -> void:
	Game.busy = true
	Game.state.set_flag("inn_rest_pending", false)
	var curtain := CanvasLayer.new()
	curtain.layer = 100
	add_child(curtain)
	var shade := ColorRect.new()
	shade.color = Color("#100F1A")
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.modulate.a = 0
	curtain.add_child(shade)
	await create_tween().tween_property(shade, "modulate:a", 1.0, 0.49).finished
	$"../HarbourSound".play_cue("bedding")
	if first_visit:
		_wake()
	for creature in Game.state.party:
		creature.heal_full()
	await get_tree().create_timer(0.75).timeout
	await create_tween().tween_property(shade, "modulate:a", 0.0, 0.58).finished
	curtain.queue_free()
	get_parent().dialogue.show_toast("Party fully rested")
	Game.busy = false
