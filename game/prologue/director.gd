extends Node
## Stages the prologue's own scenes: the feed, Laundry Row, the city, the
## telephone and the last bus. It puts the cast in a room that's already open,
## plays the scene and waits for the player. Maps, saves and what comes next
## belong to the scripts that extend this, in res://prologue for the game and
## res://tools/draft for the rehearsal. docs/story/prologue-expanded.md is the
## script it follows.
##
## `auto` and `fast` play a scene without a player. Only tests and the
## rehearsal set them.

const Memories := preload("res://prologue/greyhallow.gd")
var memories: Memories
const CallSounds := preload("res://prologue/call_sounds.gd")
const Replay := preload("res://prologue/replay.gd")

## Every physics tick. Waiting on this ends quietly when this node is freed.
signal ticked

const YOUNG := "res://art/world/chars/young_rook"
const SOCK := "res://art/world/chars/young_rook_sock"
const PUP := "res://art/world/chars/puppy_wick"
const DUNMORE := "res://art/world/chars/dunmore"
const ADA := "res://art/world/chars/ada"
const PROPS := "res://art/world/props/"
const LAUNDRY := "res://prologue/laundry.tscn"
const CITY := "res://prologue/city.tscn"
const FLAT := "res://prologue/flat.tscn"
const DARK := Color("#100F1A")

## The parts of the prologue this covers.
var first := 1
var through := 7
var auto := false
var fast := false
var goodbye := 2
var pick := -1
## Offer the skip even to someone who hasn't finished the prologue.
var offer := false
## The saves that might know of a finished run. Empty means nobody asks.
var known: Array = []
var replay: Replay

var room: Harbour
var shade := ColorRect.new()
var hint := Label.new()
var star: Sprite3D
var spots := {}
var goal: Trigger
## The last conversation to finish.
var ended := ""
var part := 0
var rumble := AudioStreamPlayer.new()
var tune := AudioStreamPlayer.new()

# Whoever is on stage in this part.
var ada: Sprite3D
var pup: Sprite3D
var props := {}
var home := Vector3.ZERO
var leading := false
var _ringing := false
var _next_ring := 0.0
var _bell: AudioStreamWAV
var _shake := 0.0
var _pace := 0.0
var _clock := 0.0
var _gesture: Tween
var _skipping := false
## Ada's walk upstairs outlasts her last beat, so it has its own timeline.
var _exit: Tween
var _sliding: Tween


## The curtain, the hint and the two players every part uses.
func _set_up() -> void:
	var top := CanvasLayer.new()
	top.layer = 110
	add_child(top)
	shade.color = DARK
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(shade)
	DialogueBox.style_body(hint)
	hint.add_theme_font_size_override("font_size", Tv.pt(DialogueBox.FONT_SIZE))
	hint.position = Vector2(0, 328)
	hint.size = Vector2(640, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = DialogueBox.GOLD
	hint.modulate.a = 0.0
	top.add_child(hint)
	for player: AudioStreamPlayer in [rumble, tune]:
		player.bus = &"Effects"
		add_child(player)


## Only someone who has been to the funeral is told they can skip to it.
func _offer_skip() -> void:
	var before := Replay.recall(known)
	if first != 1 or (before.is_empty() and not offer):
		return
	replay = Replay.new()
	replay.name = "Replay"
	replay.draft = self
	replay.last = before.get("goodbye", -1)
	replay.picked.connect(_skip_with)
	add_child(replay)


func _withdraw_skip() -> void:
	if replay:
		replay.queue_free()
		replay = null


## What Back does belongs to whoever owns the save, so the owner overrides this.
func _skip_with(_answer: int) -> void:
	_withdraw_skip()


func _forget_rehearsal() -> void:
	for flag: String in Game.state.flags.keys():
		if flag == "draft" or flag.begins_with("d_"):
			Game.state.set_flag(flag, false)


# ---------------------------------------------------------------- parts

## 1. Keep the same kitchen and props across both evenings and the feed.
func _kitchen_mark(at: Vector3, facing: Vector3) -> void:
	room.rook.position = at
	room.rook.face_toward(facing)
	room.rook.reset_physics_interpolation()
	room.rig.global_position = room.rig._goal()
	room.rig.reset_physics_interpolation()


func _evenings() -> void:
	ada = _doll("Ada", ADA, Vector3(1.1, 0, -0.55), "idle_right_0")
	_kitchen_mark(Vector3(3.2, 0, 1.6), ada.position)
	await _lift_curtain()
	await _say("d1_evening")
	await _visit("d1_chair", Vector3(2.13, 0, -2.0), Vector3(1.3, 1.8, 0.55), Vector3(2.13, 1.35, -2.5), "Check the chair")
	await _visit("d1_basket", Vector3(3.28, 0, -1.3), Vector3(0.8, 1.8, 0.6), Vector3(3.28, 0.68, -1.3), "Put the needle away")
	_frame(ada, "idle_up_0")
	await _visit("d1_coat", Vector3(0.34, 0, -2.94), Vector3(0.9, 1.8, 0.6), Vector3(0.34, 1.9, -3.3), "Empty the pockets")
	_frame(ada, "idle_right_0", true)
	await _visit("d1_lease", Vector3(-1.65, 0, -2.08), Vector3(1.45, 1.8, 0.55), Vector3(-1.57, 1.2, -2.47), "Read the letter")
	await _drop_curtain()
	_luggage("case_upright", Vector3(0.95, 0, 2.95))
	ada.position = Vector3(-1.48, 0, 0.74)
	_frame(ada, "idle_right_0")
	_kitchen_mark(Vector3(0.8, 0, 1.55), ada.position)
	await _lift_curtain()
	await _say("d1_packing")
	_frame(ada, "idle_down_0")
	await _visit("d1_tea", Vector3(-4.15, 0, 1.98), Vector3(1.8, 1.8, 0.55), Vector3(-4.13, 1.45, 1.2), "Make tea")
	await _drop_curtain()


func _feed() -> void:
	await _open("cottage", true)
	_clear_spots()
	memories = Memories.new()
	await memories.play(self)
	memories = null
	await _evenings()
	_before_dawn()
	ada.position = Vector3(-2.35, 0, 0.9)
	_kitchen_mark(Vector3(3.2, 0, 1.6), ada.position)
	_frame(ada, "idle_right_0")
	home = Vector3(-4.75, 0, 1.5)
	pup = _baby("Pup", home)
	_frame(pup, "peek")
	await _lift_curtain()
	await _say("d1_start")
	await _visit("d1_bottles", Vector3(-5, 0, -2.6), Vector3(2.2, 1.8, 0.7), Vector3(-4.5, 2.0, -2.9), "Take the bottles")
	# Give the litter a clear patch of floor around Rook, away from the hutch.
	Game.busy = true
	var litter := preload("res://world/littermates.gd").new()
	room.add_child(litter)
	litter.sound_callback = _sound
	_sound("whistle")
	await _trot(room.rook, Vector3(-0.85, 0, -0.85))
	room.rook.input_override = null
	room.rook.face_toward(Vector3(0, 0, 2))
	litter.call_in(room.rook.position + Vector3(0, 0, 0.95))
	while litter.is_moving():
		await ticked
		if (auto and fast) or Input.is_action_just_pressed("confirm"):
			litter.land()
	# Let the whole entrance play wide, then show all five faces above the text.
	_close_up(Vector3(-1.08, 0.22, 0.35), 32, 18)
	Game.busy = false
	await _say("d1_count")
	room.rig.release()
	var table := _spot("d1_table", Vector3(-4.6, 0, 1.75), Vector3(2.4, 1.8, 0.6), Vector3(-4.75, 0.75, 1.75), "Look under the table")
	_want(table)
	await _until_sitting("d1_table")
	await _sit_still(table, Vector3(-4.3, 0, 2.4), "Let go of the controls and wait.")
	_drop("d1_table")
	await _onto_boot()
	await _say("d1_asleep")
	if auto and (room.rook.frames_dir != SOCK or props.Bundle.get_parent() != ada or pup.get_parent() != props.Bundle):
		push_error("Ada must lift the sleeping puppy and boot together, leaving Rook in one sock")
	await _see_them_off()
	_dawn()
	room.rook.pose_facing = ""
	room.rook.set_pose("")
	room.rig.release()
	litter.scatter()
	await _visit("d1_boots", Vector3(-1.41, 0, 3.0), Vector3(0.9, 1.8, 0.5), Vector3(-1.2, 0.45, 3.07), "Put on the boots")
	if auto and room.rook.frames_dir != SOCK:
		push_error("Rook changed footwear before reaching Ada's boots")
	room.get_node("World/Boots").hide()
	room.rook.use_frames(YOUNG)
	_sound("step_wood")
	_withdraw_skip()
	await _wait(0.5)


## 4. Laundry Row, the first night.
func _first_night() -> void:
	await _open(LAUNDRY, true)
	# The rehearsal opens the bare room, so tune the rain here as Laundry Row does.
	var sound := room.get_node("HarbourSound") as HarbourSound
	sound.indoors = true
	sound.rain = true
	sound.dress_streams()
	Game.state.set_flag("d_tried_sitting", false)
	_clear_spots()
	_basket(Vector3(0.9, 0, 0.75))
	pup = _baby("Pup", Vector3(0.9, _px(19), 0.78))
	_frame(pup, "idle_down_0")
	_luggage("case_upright", Vector3(1.75, 0, 1.6))
	var night := preload("res://prologue/first_night.gd").new()
	night.name = "FirstNight"
	night.draft = self
	props.Night = night
	room.add_child(night)
	await _lift_curtain()
	await _say("d4_start")
	var window := _spot("d4_window", Vector3(-0.35, 0, -2.2), Vector3(1.2, 1.8, 0.8), Vector3(-0.35, 1.9, -2.5), "Look outside")
	var shelf := _spot("d4_shelf", Vector3(3.3, 0, -2.3), Vector3(1.0, 1.8, 0.7), Vector3(3.35, 1.8, -2.4), "Check the shelf")
	_want(window)
	# After a look round, or a few seconds, the machines start.
	var since := 0.0
	while since < 14.0 and ended not in ["d4_window", "d4_shelf"]:
		await get_tree().physics_frame
		since += _dt() * (0.0 if Game.busy else 1.0)
	while Game.busy:
		await get_tree().physics_frame
	# Clear both prompts before the mug moves. A second Examine here would
	# cover the shelf and let another conversation run over the escape.
	_drop("d4_window")
	_drop("d4_shelf")
	await _wait(0.5)
	_sound("rumble")
	_shake = 1.0
	await _wait(0.7)
	home = Vector3(-2.35, 0, -0.98)
	_frame(pup, "idle_right_0", true)
	await _scamper(pup, Vector3(-0.6, 0, 0.3), 0.45)
	await _scamper(pup, home, 0.4)
	_frame(pup, "peek")
	await _say("d4_machines")
	var bed := _spot("d4_bed", Vector3(-2.5, 0, -0.85), Vector3(2.3, 1.8, 0.5), Vector3(-2.35, 0.8, -0.9), "Sit by the bed")
	_want(bed)
	await _until_sitting("d4_bed")
	# Out from under the bed and round Rook's back, then in to the knee.
	await _sit_still(bed, Vector3(-1.75, 0, -0.3), "", 2, Vector3(-0.35, 0, -0.95))
	_drop("d4_bed")
	_close_up(room.rook.position + Vector3(0.3, 0.25, 0), 22, 16)
	await _say("d4_lean")
	await _wait(1.6)
	_shake = 0.0
	_wind_down()
	night.quiet()
	await _wait(0.8)
	room.rig.release()
	room.rook.pose_facing = ""
	room.rook.set_pose("")
	await _onto_bed()
	for label in ["d4_lift", "d4_lift_again"]:
		await _visit(label, Vector3(-2.6, 0, -0.85), Vector3(2.3, 1.8, 0.5), Vector3(-2.5, 1.35, -0.9), "Pick her up")
	await _visit("d4_call", Vector3(3.95, 0, 1.15), Vector3(0.5, 1.8, 1.0), Vector3(3.95, 1.65, 1.25), "Call Ada")
	if auto and night.landed != ["lean", "bed", "basket", "bed", "basket", "bed",
			"burrow", "phone", "tail", "ears", "falls", "found"]:
		push_error("First night beats landed as %s" % [night.landed])
	# Lights out. One small flame in the middle of the bed.
	await _drop_curtain()
	for light: Light3D in room.get_node("Lights").get_children():
		light.visible = light.name in ["Window", "HallLamp"]
		if light.name == "Window":
			light.light_energy *= 0.5
	room.get_node("World/TableLamp").modulate = Color("#272335")
	_air().ambient_light_energy = 0.35
	night.night()
	room.rig.cut_story(Vector3(-2.4, 0.5, -0.9), 26, 15)
	await _lift_curtain()
	await _wait(3.2)


## The cut end stays with the baker when Rook takes the rest of the loaf.
## Both pieces use the same sole line as the other city props.
func _open_bakery() -> void:
	var baker := _npc("Baker", "baker", Vector3(16.6, 0, -0.45), "left")
	for piece in ["Loaf", "Heel"]:
		var bread := _sprite_prop(piece, "city_" + piece.to_lower(), baker.position)
		bread.offset.y -= 8
		bread.flip_h = true
	props.Loaf.position += Vector3(-_px(15), _px(52), 0.08)
	props.Heel.position += Vector3(-_px(27), _px(52), 0.1)


func _buy_loaf() -> void:
	if auto and pick == 1 and ended != "d5_near":
		push_error("Wick missed the bakery next door")
	leading = false
	var baker := room.get_node("Npcs/Baker") as Npc
	var r := room.rook
	var wick := room.wick
	wick.input_override = Vector2.ZERO
	var counter := baker.position
	_close_up(counter + Vector3(-1.1, 0.62, 0.3), 17, 16)
	var t := _begin_gesture().set_parallel()
	_take_mark(t, r, counter + Vector3(-1.26, 0, 0.05), 0.6, Vector3.RIGHT)
	_take_mark(t, wick, counter + Vector3(-2.35, 0, 0.5), 0.6, Vector3.RIGHT)
	t.chain().tween_callback(_pose.bind(baker, "give", "left"))
	t.parallel().tween_callback(_pose.bind(r, "reach"))
	t.parallel().tween_callback(_pose.bind(wick, "sit"))
	t.parallel().tween_property(props.Loaf, "position", counter + Vector3(-0.56, 0.84, 0.15), 0.18)
	t.parallel().tween_property(props.Heel, "position", counter + Vector3(-0.36, 0.84, 0.18), 0.18)
	t.chain().tween_property(props.Loaf, "position", counter + Vector3(-0.82, 0.8, 0.15), 0.25)
	t.chain().tween_interval(0.25)
	t.chain().tween_callback(_gesture_sound.bind("paper"))
	t.parallel().tween_property(props.Loaf, "position", counter + Vector3(-1.37, 0.53, 0.16), 0.32)
	t.chain().tween_callback(props.Loaf.hide)
	t.parallel().tween_callback(_pose.bind(r, ""))


func _give_heel() -> void:
	var baker := room.get_node("Npcs/Baker") as Npc
	var wick := room.wick
	var counter := baker.position
	var t := _begin_gesture().set_parallel()
	_take_mark(t, room.rook, counter + Vector3(-2.4, 0, 0.05), 0.54, Vector3.RIGHT)
	_take_mark(t, wick, counter + Vector3(-1.31, 0, 0.25), 0.54, Vector3.RIGHT)
	t.chain().tween_callback(_pose.bind(baker, "lower", "left"))
	t.parallel().tween_callback(_pose.bind(wick, "chin"))
	# The palm drops in one painted frame. Move the heel with it.
	t.parallel().tween_callback(func():
		props.Heel.position = counter + Vector3(-0.59, 0.51, 0.32)
		props.Heel.reset_physics_interpolation())
	t.chain().tween_interval(0.48)
	t.chain().tween_property(props.Heel, "position", counter + Vector3(-0.68, 0.51, 0.33), 0.17)
	t.chain().tween_callback(props.Heel.hide)
	t.parallel().tween_callback(_pose.bind(wick, "happy"))
	t.chain().tween_interval(0.6)
	t.chain().tween_callback(_pose.bind(baker, ""))


# Jean carries both by the heels. Mirror the pair on her way to the cafe.
const SHOE_HAND := Vector3(0.23, 0.54, 0.16)


const SHOE_PAIR := Vector3(-0.15, -0.04, 0.025)


func _shoes(jean: Npc) -> void:
	for i in 2:
		var shoe := WorldScale.sprite(load(PROPS + "city_shoe.png"))
		jean.add_child(shoe)
		shoe.offset.y -= 8
		props["Shoe%d" % i] = shoe
		shoe.position = SHOE_HAND + SHOE_PAIR * i


func _face_shoes(left: bool) -> void:
	for i in 2:
		var shoe: Sprite3D = props["Shoe%d" % i]
		shoe.flip_h = left
		shoe.position.x = (SHOE_HAND.x + SHOE_PAIR.x * i) * (-1 if left else 1)


# Mirror the shoe on the same frame as the painted hand.
func _turn_with_shoe(r: Walker, shoe: Sprite3D, side: int) -> void:
	_pose(r, "reach", "left" if side < 0 else "right")
	shoe.global_position = r.position + Vector3(0.5 * side, 0.63, 0.16)
	shoe.reset_physics_interpolation()


func _take_mark(t: Tween, actor: Walker, at: Vector3, duration := 0.68, look := Vector3.LEFT) -> void:
	actor.velocity = Vector3.ZERO
	var start := actor.position
	actor.face_toward(at)
	t.tween_method(func(w: float):
		actor.position = start.lerp(at, w)
		actor._animate(_dt(), 3.0)
	, 0.0, 1.0, duration)
	t.tween_callback(actor.face_toward.bind(at + look)).set_delay(duration)


## Jean can get there before the player. Turn back to meet Rook.
func _to_cafe(jean: Npc) -> void:
	var door := Vector3(-17.4, 0, 0.2)
	_face_shoes(true)
	jean.face_toward(door)
	while is_instance_valid(jean) and jean.visible and jean.position.distance_to(door) > 0.05:
		jean.position = jean.position.move_toward(door, 4.4 * _dt())
		jean._animate(_dt(), 4.4)
		await get_tree().physics_frame
	if is_instance_valid(jean) and jean.visible:
		jean.face_toward(door + Vector3.RIGHT)
		_face_shoes(false)


## 5. A spring morning. Wick leads.
func _slippers() -> void:
	GameData._table("speakers").merge({
		"jean": {"name": "Jean", "voice": 1.08}, "dunmore": {"name": "Mr Dunmore", "voice": 0.66}})
	await _open(CITY, false)
	CityDawn.apply(room)
	_at_corner = false
	_visited_cafe = false
	_sat_low = false
	_clear_spots()
	var sound := room.get_node("HarbourSound") as HarbourSound
	sound.indoors = false
	sound.city_street = true
	sound.dress_streams()
	var wick := room.wick
	wick.use_frames("res://art/world/chars/wick_city")
	wick.show()
	room.place.wick_chat = "d5_wick_walk"
	_open_bakery()
	await _lift_curtain()
	await _say("d5_start")
	room.rig.release()
	_pose(wick, "", "")
	_spot("d5_near", Vector3(7.2, 0, -0.5), Vector3(2.0, 1.8, 1.0), Vector3(7.2, 2.2, -0.8), "Buy bread")
	var good := _spot("d5_good", Vector3(16.2, 0, -0.5), Vector3(2.4, 1.8, 1.0), Vector3(15.6, 2.2, -0.8), "Buy bread")
	_want(good)
	_lead([Vector3(5.0, 0, 1.6), Vector3(10.0, 0, 1.6), Vector3(15.2, 0, 0.9)])
	await _heard("d5_good")
	if auto and (props.Loaf.visible or props.Heel.visible or wick.pose != "happy"):
		push_error("The baker did not finish both handoffs")
	room.rig.release()
	_pose(wick, "")
	_drop("d5_good")
	_drop("d5_near")
	room.place.wick_chat = "d5_wick_bread"
	wick.input_override = null
	var jean := _npc("Jean", "jean", Vector3(2.4, 0, 1.0), "right")
	_shoes(jean)
	var meet := _spot("d5_jean", Vector3(2.4, 0, 1.8), Vector3(5.0, 1.8, 5.0), Vector3(2.4, 2.1, 1.0), "", "step")
	_want(meet)
	await _heard("d5_jean")
	_drop("d5_jean")
	room.place.wick_chat = "d5_wick_trail"
	room.rig.release()
	_spot("d5_cafe", Vector3(-15.4, 0, 1.6), Vector3(4.0, 1.8, 5.0), Vector3.INF, "", "step")
	_want(null)
	await _lead([Vector3(-5.6, 0, 1.6), Vector3(-7.0, 0, 3.2)])
	while room.rook.position.x > -5.3 and room.rook.position.z < 4.2:
		await get_tree().physics_frame
	await _say("d5_corner")
	_at_corner = true
	# Wick waits at the turn until Rook actually enters the lane. Walking
	# on to the cafe must not draw her halfway down the road.
	var player := room.rook
	while player.position.z < 3.0 or (player.position.z < 4.2 and absf(player.position.x + 7.0) > 1.9):
		await get_tree().physics_frame
	_drop("d5_cafe")
	Game.state.set_flag("d_jean_away")
	jean.hidden_if_flag = "d_jean_away"
	jean.hide()
	# A fast player can outrun Wick. Wait for both actors instead of
	# teleporting her to the bench after she has already answered.
	await _lead([Vector3(-7.0, 0, 8.6), Vector3(-6.0, 0, 11.9), Vector3(0, 0, 12.3), Vector3(3.7, 0, 12.25)])
	wick.input_override = Vector2.ZERO
	wick.velocity = Vector3.ZERO
	wick.set_physics_process(false)
	_pose(wick, "sprawl")
	while player.position.x < 1.3 or player.position.z < 9.5:
		await get_tree().physics_frame
	leading = false
	await _say("d5_bench")
	room.place.wick_chat = "d5_low"
	_spot("d5_leave", Vector3(-2.2, 0, 12.4), Vector3(1.6, 1.8, 4.6), Vector3.INF, "", "step")
	var behind := _spot("d5_found", Vector3(5.3, 0, 10.1), Vector3(2.4, 1.8, 0.8), Vector3(5.4, 2.6, 10.2), "", "step")
	# Only the slipper is visible under the advert, even at ground level.
	props.Dunmore = _doll("Dunmore", DUNMORE, Vector3(5.3, 0, 10.2), "pose_sleep")
	props.Dunmore.hide()
	var reunion := preload("res://prologue/reunion.gd").new()
	reunion.draft = self
	room.add_child(reunion)
	reunion.start()
	props.Reunion = reunion
	_want(behind, not auto)
	# If Rook got behind the sign first, the step may already be occupied.
	if behind.distance_to_point(player.position) == 0.0:
		await _say("d5_found")
	else:
		await _heard("d5_found")
	if auto:
		print("CITY cafe=%s leave=%s low=%s" % [_visited_cafe, Game.state.has_flag("d_walked_away"), _sat_low])
	# Rook can't move again before the city fades out.
	room.place.wick_chat = "d5_nothing"
	_drop("d5_found")
	_drop("d5_leave")
	if auto and (not props.has("Bus") or props.Bus.visible or shade.modulate.a < 0.99):
		push_error("The bus sequence did not finish before the cut")
	reunion.leave()
	Game.state.set_flag("d_jean_away")
	jean.hidden_if_flag = "d_jean_away"
	jean.hide()
	await _wait(0.5)
	var r := room.rook
	# Both sit on the plank. Keep gravity from sliding Rook off its lip.
	r.set_physics_process(false)
	r.position = Vector3(3.15, 0.5, 11.16)
	_pose(r, "sit", "right")
	wick.position = Vector3(4.12, 0.5, 11.18)
	_pose(wick, "sit", "left")
	room.rig.cut_story(Vector3(3.65, 0.92, 11.16), 15, 16)
	await _lift_curtain()
	# The game's own knee tap is a kneeling pose, and Rook's on a bench.
	# Keep the sound and leave them sitting.
	room.dialogue.request_sound.disconnect(room.acting.sound)
	room.dialogue.request_sound.connect(_sound)
	await _say("d5_sorry")
	# Closing the words stands Rook up. Stay on the bench for the fade.
	room.acting._stop_rise()
	_pose(r, "sit", "right")


## 6. The flat. Ada's last call, then Pike's, then the suitcase.
func _telephone() -> void:
	await _open(FLAT, false)
	_clear_spots()
	_fresh_air()
	var phone := preload("res://prologue/telephone.gd").new()
	phone.draft = self
	room.add_child(phone)
	props.Phone = phone
	var r := room.rook
	var wick := room.wick
	wick.show()
	wick.input_override = Vector2.ZERO
	if not Game.state.has_flag("postponed_visit"):
		room.place.wick_chat = "d6_late"
		var window := room.get_node("Lights/Window") as OmniLight3D
		var daylight := window.light_color
		var energy := window.light_energy
		var pane := room.get_node("World/Pane") as MeshInstance3D
		var sky: Color = pane.material_override.albedo_color
		_sky(Color("#1B2342"), 0.0)
		window.light_color = Color("#7F9BE0")
		window.light_energy = 1.1
		room.get_node("World/Letter").hide()
		phone.lay_lead()
		_luggage("case_upright", Vector3(3.65, 0, 1.6))
		r.position = Vector3(-0.9, 0, 0.3)
		wick.position = Vector3(1.45, 0, 0.43)
		_pose(wick, "sit", "left")
		_air().ambient_light_energy = 0.62
		await _lift_curtain()
		await _say("d6_cancel")
		await _visit("d6_friday", PHONE[0], PHONE[1], PHONE[2], "Call Ada")
		await _say("d6_lead")
		await _drop_curtain()
		phone.carrying_lead = false
		phone.lead.free()
		room.get_node("World/Letter").show()
		_sky(sky, 0.0)
		window.light_color = daylight
		window.light_energy = energy
		props.Case.free()
		props.erase("Case")
		_pose(r, "")
		await room.rig.release()
	room.place.wick_chat = "d6_wick_park"
	wick.input_override = Vector2.ZERO
	r.position = Vector3(1.0, 0, 0.2)
	r.face_toward(Vector3(-0.3, 0, -3))
	wick.position = Vector3(0.0, 0, 0.5)
	_pose(wick, "sit", "right")
	_air().ambient_light_energy = 1.05
	await _lift_curtain()
	await _say("d6_start")
	var letter := _spot("d6_letter", Vector3(-0.3, 0, -1.6), Vector3(1.3, 1.8, 1.0), Vector3(-0.3, 1.25, -1.5), "Read the letter")
	_spot("d6_window", Vector3(0.75, 0, -2.2), Vector3(0.6, 1.8, 0.8), Vector3(0.6, 1.9, -2.5), "Look outside")
	_want(letter)
	var since := 0.0
	while since < 14.0 and ended != "d6_letter":
		await get_tree().physics_frame
		since += _dt() * (0.0 if Game.busy else 1.0)
	while Game.busy:
		await get_tree().physics_frame
	_want(null)
	# Once is enough. A quick Confirm would keep opening it over the phone.
	if ended == "d6_letter":
		_drop("d6_letter")
	await _wait(1.0)
	_ringing = true
	_pose(wick, "alert", "right")
	await _wait(1.2)
	await _say("d6_sunday")
	room.place.wick_chat = "d6_wick_ringing"
	await _visit("d6_call", PHONE[0], PHONE[1], PHONE[2], "Answer the phone")
	_drop("d6_letter")
	_drop("d6_window")
	# Leave them on the mat a moment. It's the last good one.
	Game.busy = true
	await _wait(1.6)
	await _drop_curtain()
	phone.hang_up()
	# Four nights later.
	_pose(r, "", "")
	r.hide()
	room.rig.release()
	for light: Light3D in room.get_node("Lights").get_children():
		light.visible = light.name == "Window"
	var moon := room.get_node("Lights/Window") as OmniLight3D
	moon.light_color = Color("#7F9BE0")
	moon.light_energy = 1.5
	_sky(Color("#1B2342"), 0.0)
	for id in ["TableLamp", "KitchenLamp"]:
		(room.get_node("World/" + id) as Sprite3D).modulate = Color(0.2, 0.2, 0.28)
	_air().ambient_light_energy = 0.5
	_air().ambient_light_color = Color("#7F8CC0")
	phone.lay_slippers()
	wick.set_physics_process(false)
	wick.position = Vector3(-2.6, 0.62, -1.05)
	_pose(wick, "sleep")
	room.rig.cut_story(Vector3(-1.2, 0.6, -0.8), 28, 23)
	await _lift_curtain()
	await _wait(2.4)
	_ringing = true
	await _wait(1.6)
	await _say("d6_night")
	# Getting up happens in the dark. It keeps ringing.
	await _drop_curtain()
	Game.busy = true
	_pose(wick, "alert", "right")
	room.place.wick_chat = "d6_wick_late"
	r.position = Vector3(-1.2, 0, -0.35)
	r.show()
	r.face_toward(Vector3(4, 0, 0))
	_sound("bedding")
	room.rig.release()
	await _lift_curtain()
	Game.busy = false
	await _visit("d6_pike", PHONE[0], PHONE[1], PHONE[2], "Answer the phone")
	await phone.vigil()
	if auto:
		if not phone.receiver.global_position.is_equal_approx(phone.BASE + phone.CRADLE):
			push_error("Receiver missed its cradle before the second call")
		if phone.off_hook or phone.carried or wick.pose != "chin" or r.pose != "sit":
			push_error("Wick and Rook did not settle before Pike rang again")
		for i in 2:
			if not phone.slippers[i].global_position.is_equal_approx(phone.DROPS[i]):
				push_error("Wick did not bring slipper %d" % (i + 1))
	_ringing = true
	Game.busy = true
	await _wait(2.0)
	Game.busy = false
	await _say("d6_found")
	Game.busy = true
	await _wait(0.8)
	await _drop_curtain()
	phone.hang_up()
	_pack_up()
	await _lift_curtain()
	await _say("d6_saturday")
	await _visit("d6_key", Vector3(-0.3, 0, -1.6), Vector3(1.3, 1.8, 1.0), Vector3(0.05, 1.25, -1.5), "Take the key")
	if auto and props.Key.visible:
		push_error("Ada's key is still on the table")
	room.place.wick_chat = "d6_wick_wait"
	room.rig.release()
	await _visit("d6_case", Vector3(-2.3, 0, -0.8), Vector3(2.4, 1.8, 0.5), Vector3(-2.2, 1.6, -0.9), "Close the suitcase")
	if auto and props.Case.texture != preload("res://art/world/props/case_shut.png"):
		push_error("Rook left for the last bus with the suitcase open")
	await _wait(0.5)


const PHONE := [Vector3(3.15, 0, -1.6), Vector3(1.3, 1.8, 0.9), Vector3(3.25, 1.6, -2.1)]


## The flat changes hour four times. Work on copies, so jumping back to
## this part starts on the Sunday again.
func _fresh_air() -> void:
	var world := room.get_node("Environment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	var pane := room.get_node("World/Pane") as MeshInstance3D
	pane.material_override = pane.material_override.duplicate()


func _pack_up() -> void:
	var r := room.rook
	var wick := room.wick
	r.set_physics_process(true)
	_pose(r, "", "")
	r.position = Vector3(0.6, 0, 0.1)
	r.face_toward(Vector3(0, 0, -3))
	wick.position = Vector3(3.1, 0, 0.75)
	_pose(wick, "sit", "left")
	room.place.wick_chat = "d6_wick_bowl"
	room.rig.release()
	for slipper in props.Phone.slippers:
		slipper.hide()
	(room.get_node("World/Letter") as Node3D).hide()
	_sky(Color("#B9C2CC"), 0.0)
	var day := room.get_node("Lights/Window") as OmniLight3D
	day.light_color = Color("#D5DEE8")
	day.light_energy = 3.2
	_air().ambient_light_color = Color("#A9AFBE")
	_air().ambient_light_energy = 1.1
	var key := _sprite_prop("Key", "house_key", Vector3(0.05, 0.84, -1.68))
	key.offset.y -= 8
	key.rotation_degrees.x = -80
	_luggage("case_open", Vector3(-2.1, 0.56, -0.93))


func _sky(tint: Color, time: float) -> void:
	var pane := (room.get_node("World/Pane") as Node3D)
	var mesh := (pane if pane is MeshInstance3D else pane.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var mat := mesh.get_active_material(0) as StandardMaterial3D
	if time <= 0.0:
		mat.albedo_color = tint
	else:
		create_tween().tween_property(mat, "albedo_color", tint, time)


## Wick walks somewhere on her own.
func _trot(who: Walker, to: Vector3) -> void:
	var lost := 0.0
	while lost < 4.0:
		var d := Vector2(to.x - who.position.x, to.z - who.position.z)
		if d.length() < 0.12:
			break
		who.input_override = d.normalized()
		lost += _dt()
		await get_tree().physics_frame
	who.input_override = Vector2.ZERO
	who.position = Vector3(to.x, who.position.y, to.z)
	who.velocity = Vector3.ZERO
	await get_tree().physics_frame


## 7. The same two on the last bus, then the real Chapter 1.
func _last_bus() -> void:
	await _open("churchyard", false)
	var mem := await _memory()
	Game.busy = true
	mem._board()
	mem.play("years")
	mem.land()
	# The same close view the first bus went dark on. Boarding leaves room on
	# the right for two answers, and nobody's asking this time.
	room.rig.cut_story(mem._stage(0.5), 19, 14.5)
	_night_windows(mem.ride.get_node("Wall"))
	# Hold the words until the seat is in view, however fast Confirm goes.
	await _lift_curtain()
	await room.dialogue.run("d7_bus")
	await _drop_curtain()
	await _hand_over()


## The bus panels are cut from the daylight exterior. Cool the upper
## panels and let the same rain as the quay run down the five panes.
func _night_windows(wall: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 611
	for panel: Sprite3D in wall.get_children():
		if panel.position.y <= 0:
			continue
		panel.modulate = Color(0.22, 0.42, 0.9)
		for pane in 5:
			for n in 3:
				var drop := WorldScale.sprite(preload("res://art/world/fx/rain_streak.png"))
				drop.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				drop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
				drop.shaded = false
				drop.modulate.a = 0.0
				drop.position = Vector3(_px(pane * 57 - 115 + rng.randf_range(-18, 18)), _px(35), 0.015)
				panel.add_child(drop)
				var slide := drop.create_tween().set_loops()
				slide.tween_interval(rng.randf_range(0.1, 1.9))
				var duration := rng.randf_range(0.36, 0.85)
				slide.tween_property(drop, "position:y", _px(22), duration).from(_px(35))
				slide.parallel().tween_property(drop, "modulate:a", 0.72, duration * 0.3)
				slide.parallel().tween_property(drop, "modulate:a", 0.0, duration * 0.4).set_delay(duration * 0.6)


## The end of the last bus. The game's passage opens the funeral by itself, and
## the rehearsal overrides this to do the same.
func _hand_over() -> void:
	pass


# ---------------------------------------------------------------- acting

# Keep every movement in a dialogue beat on one timeline. Confirm can then
# finish the gesture before the next pose starts, even on consecutive beats.
func _finish_gesture() -> void:
	if _gesture and _gesture.is_valid() and _gesture.is_running():
		_skipping = true
		_gesture.custom_step(60.0)
		_skipping = false
		for actor in [pup, room.rook, room.wick, ada, props.get("Bundle")]:
			if is_instance_valid(actor):
				actor.reset_physics_interpolation()
	_gesture = null


## Whether the scene is still carrying someone to their next mark.
func is_moving() -> bool:
	return [_gesture, _exit, _sliding].any(func(t): return t and t.is_valid() and t.is_running())


func _gesture_sound(cue: String) -> void:
	if not _skipping:
		_sound(cue)


func _begin_gesture() -> Tween:
	_finish_gesture()
	_gesture = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _gesture


## The script's `@pose draft x` lines land here.
func _on_pose(actor: String, what: String) -> void:
	if actor != "draft":
		return
	var r := room.rook
	var wick := room.wick
	match what:
		"small_rook", "mouse_out", "sleeve", "doze", "kit_pup", "trace", "star":
			memories.act(what)
		"fetch_lead":
			props.Phone.fetch_lead()
		"take_lead":
			props.Phone.take_lead()
		"last_knee":
			_pose(wick, "chin", "left")
			var t := _begin_gesture()
			# Her muzzle settles over the hand on the same knee Rook tapped.
			t.tween_property(wick, "position:x", r.position.x + _px(57), 0.34).set_trans(Tween.TRANS_SINE)
		"shy":
			_frame(pup, "idle_right_0", true)
			_begin_gesture().tween_property(pup, "position", home + Vector3(-0.25, 0, -0.05), 0.18).set_trans(Tween.TRANS_SINE)
			_pose(r, "reach", "left" if pup.position.x < r.position.x else "right")
		"peek":
			_pose(r, "offer", "left" if pup.position.x < r.position.x else "right")
			_frame(pup, "peek", pup.position.x > r.position.x)
			_begin_gesture().tween_property(pup, "position", home + Vector3(0.1, 0, 0.35), 0.6).set_trans(Tween.TRANS_SINE)
		"tea_together":
			r.face_toward(ada.position)
			_frame(ada, "idle_right_0", true)
		"turn_away":
			_frame(ada, "idle_down_0")
			r.face_toward(ada.position)
		"turn_back":
			_frame(ada, "idle_right_0", true)
		"ada_looks":
			var t := _begin_gesture()
			t.tween_callback(_frame.bind(ada, "idle_down_0"))
			t.tween_interval(0.55)
			t.tween_callback(_frame.bind(ada, "idle_right_0", true))
		"ada_lifts":
			_lift_both(_begin_gesture())
		"ada_leaves":
			_finish_gesture()
			_exit = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_carry_upstairs(_exit)
		"lean":
			props.Night.lean()
		"into_basket":
			props.Night.into_basket()
		"out_again":
			props.Night.out_again()
		"burrow":
			props.Night.burrow()
		"phone":
			props.Night.phone()
		"tail":
			props.Night.show_tail()
		"ears":
			props.Night.ears()
		"falls":
			props.Night.falls()
		"found":
			props.Night.found()
		"bakery":
			r.face_toward(wick.position)
			_pose(wick, "sniff", "right")
			_close_up(r.position.lerp(wick.position, 0.5) + Vector3.UP * 0.35, 22, 19)
		"buy_loaf":
			_buy_loaf()
		"give_heel":
			_give_heel()
		"meet_jean":
			var jean := room.get_node("Npcs/Jean") as Npc
			_close_up(jean.position + Vector3(1.35, 0.32, 0.4), 20, 16)
			wick.input_override = Vector2.ZERO
			var t := _begin_gesture().set_parallel()
			_take_mark(t, r, jean.position + Vector3(1.25, 0, 0.1))
			_take_mark(t, wick, jean.position + Vector3(2.77, 0, 0.12))
		"sniff":
			var t := _begin_gesture()
			var shoe: Sprite3D = props.Shoe0
			_pose(r, "reach", "left")
			t.tween_property(shoe, "global_position", r.position + Vector3(-0.5, 0.63, 0.16), 0.32)
			t.tween_interval(0.18)
			t.tween_callback(_turn_with_shoe.bind(r, shoe, 1))
			t.tween_property(shoe, "global_position", r.position + Vector3(0.72, 0.71, 0.16), 0.18)
			t.tween_callback(_pose.bind(wick, "sniff", "left"))
		"return_shoe":
			var t := _begin_gesture()
			var shoe: Sprite3D = props.Shoe0
			_turn_with_shoe(r, shoe, -1)
			t.tween_property(shoe, "position", SHOE_HAND, 0.48).set_trans(Tween.TRANS_SINE)
			t.tween_callback(_pose.bind(r, "", ""))
		"jean_goes":
			if auto and not props.Shoe0.position.is_equal_approx(SHOE_HAND):
				push_error("Jean left without the borrowed shoe")
			_pose(r, "", "")
			_to_cafe(room.get_node("Npcs/Jean"))
		"answer", "answer_pike":
			props.Phone.answer(what == "answer_pike")
		"wick_looks":
			wick.face_toward(r.position)
			_pose(wick, "listen", "right")
		"phone_down":
			props.Phone.to_wick()
		"to_the_door":
			props.Phone.to_the_door()
		"on_the_mat":
			props.Phone.on_the_mat()
		"pen":
			_sound("pen")
		"pick_up":
			props.Phone.from_the_floor()
		"take_key":
			_close_up(Vector3(0.2, 0.8, -1.3), 24, 15)
			var key: Sprite3D = props.Key
			var t := _begin_gesture().set_parallel()
			_take_mark(t, r, Vector3(0.65, 0, -1.28), 0.5)
			t.chain().tween_callback(_pose.bind(r, "reach", "left"))
			t.chain().tween_property(key, "position", Vector3(0.1, 0.82, -1.16), 0.18)
			t.parallel().tween_property(key, "rotation_degrees:x", 0.0, 0.18)
			t.chain().tween_callback(_gesture_sound.bind("chain"))
			t.chain().tween_property(key, "position", Vector3(0.66, 0.52, -1.14), 0.24)
			t.chain().tween_callback(key.hide)
			t.parallel().tween_callback(_pose.bind(r, ""))
		"shut_case":
			_close_up(Vector3(-1.86, 0.73, -0.85), 22, 14)
			var luggage: Sprite3D = props.Case
			var t := _begin_gesture().set_parallel()
			_take_mark(t, r, Vector3(-1.34, 0, -0.8), 0.58)
			t.chain().tween_callback(_pose.bind(r, "reach", "left"))
			t.parallel().tween_callback(_gesture_sound.bind("creak"))
			t.chain().tween_interval(0.28)
			t.chain().tween_callback(luggage.set_texture.bind(preload("res://art/world/props/case_half.png")))
			t.chain().tween_interval(0.18)
			t.chain().tween_callback(luggage.set_texture.bind(preload("res://art/world/props/case_shut.png")))
			t.parallel().tween_callback(_gesture_sound.bind("timber"))
			t.chain().tween_interval(0.3)
			t.chain().tween_callback(_pose.bind(r, "", ""))
			t.parallel().tween_callback(r.face_toward.bind(wick.position))
			t.parallel().tween_callback(room.rig.release)
		"low":
			# A last fraction of a step would immediately clear the seated pose.
			r.velocity = Vector3.ZERO
			_pose(r, "sit", "right" if r.position.x < room.wick.position.x else "left")
			_close_up(Vector3(4.55, 0.34, 11.0), 2.5, 13)
			_low_view()
		"high":
			if auto and (props.Dunmore.visible or not room.get_node("World/Slipper").visible):
				push_error("The low view should reveal only the slipper")
			if auto and r.pose != "sit":
				push_error("Rook lost the seated pose before the low view ended")
			_pose(r, "", "")
			room.rig.release()
		"advert_gone":
			_want(null)
			props.Dunmore.show()
			for id in ["Advert", "AdvertText", "Poster", "Slipper", "Roof", "Post29", "Post44", "Post63"]:
				(room.get_node("World/" + id) as Node3D).hide()
			r.velocity = Vector3.ZERO
			r.position = Vector3(6.35, 0, 10.35)
			_pose(r, "crouch", "left")
			r.reset_physics_interpolation()
			# Cut round behind the panel, so nobody sees the shelter vanish.
			room.rig.cut_story(Vector3(5.7, 0.45, 10.4), 20, 17)
		"dunmore_wakes":
			_frame(props.Dunmore, "awake")
		"coat":
			props.Reunion.coat()
		"feet":
			var t := _begin_gesture().set_parallel()
			_take_mark(t, wick, Vector3(4.95, 0, 10.95), 0.8, Vector3.RIGHT)
			t.tween_callback(_pose.bind(wick, "sprawl")).set_delay(0.8)
			_morning()
		"jean_comes":
			# Rook listens to the reunion before speaking again.
			room.dialogue._cast[true] = room.dialogue._find_portrait("rook", "shirt_neutral")
			var jean := room.get_node("Npcs/Jean") as Npc
			jean.position = Vector3(-1.5, 0, 12.0)
			jean.hidden_if_flag = ""
			_face_shoes(false)
			jean.show()
			_close_up(Vector3(5.0, 0.5, 10.9), 22, 21)
			_take_mark(_begin_gesture().set_parallel(), jean, Vector3(3.9, 0, 11.5), 1.3, Vector3.RIGHT)
		"shoes_on":
			props.Reunion.shoes()
		"help_up":
			props.Reunion.up()
		"first_bus":
			if auto and (props.Shoe0.visible or props.Shoe1.visible or wick.pose != "sit"):
				push_error("Jean did not finish changing the shoes before the bus")
			props.Reunion.bus()
		"they_go":
			props.Reunion.home()
		"bread":
			# Stay seated for the invitation. The standing offer pose floats above the bench.
			_pose(wick, "chin", "left")
		"climbs_up":
			_sound("bedding")
			_pose(r, "sit", "right")
			var t := _begin_gesture()
			t.tween_property(wick, "position", r.position + Vector3(0.8, 0, 0.1), 0.24)
			t.tween_callback(_pose.bind(wick, "paws", "left"))
			_close_up(r.position + Vector3(0.5, 0.45, 0), 18, 14)


## The low view is brief. The rehearsal holds it long enough for a picture.
func _low_view() -> void:
	pass


## Two painted frames per footfall. Keep the bundle attached to the
## same hand through the turn and the short backward step after the lift.
func _steps(t: Tween, from: Vector3, to: Vector3, count: int, time: float, carrying := false, left := true) -> void:
	t.tween_property(ada, "position", to, time).from(from)
	for i in count * 2:
		var at := time * i / (count * 2)
		var stride := i % 4
		if carrying:
			t.parallel().tween_callback(_hold.bind("carry_%d" % stride, -1.0 if left else 1.0)).set_delay(at)
		else:
			t.parallel().tween_callback(_frame.bind(ada, "walk_right_%d" % stride, left)).set_delay(at)
		if i % 2 == 1:
			t.parallel().tween_callback(_gesture_sound.bind("step_wood")).set_delay(at + time / (count * 2))
	if carrying:
		t.parallel().tween_callback(_hold.bind("carry", -1.0 if left else 1.0)).set_delay(time)


# Rook's front boot in the sitting frame, cut from the painted sheet.
const BOOT := Rect2(70, 107, 19, 13)


## Where Ada holds them, in painted pixels from her feet: crouched, bent,
## then upright against her chest.
const HOLD := {"tie": Vector2(28, 17), "bend": Vector2(30, 33), "carry": Vector2(18, 56)}


# The kitchen stairs, as in world/prologue.gd.
const STAIR_FOOT := Vector3(5.0, 0.263, 0.31)


const STAIR_STEP := Vector3(0, 0.23, -0.32)


const STAIR_TOP := 10


## She drops off across Rook's foot. From here she and the boot are one
## thing, so whoever picks up one has the other.
func _onto_boot() -> void:
	Game.busy = true
	var r := room.rook
	r.velocity = Vector3.ZERO
	_pose(r, "tap", "right")
	var both := Node3D.new()
	both.name = "Bundle"
	room.add_child(both)
	both.position = r.position + Vector3(_px(BOOT.get_center().x - 64), 0, 0.05)
	props.Bundle = both
	var boot := WorldScale.sprite(load(YOUNG + "/pose_tap.png"))
	boot.region_enabled = true
	boot.region_rect = BOOT
	boot.offset = Vector2(0, BOOT.size.y * 0.5)
	boot.layers = 1 | Walker.CHAR_LAYER
	boot.material_override = Walker.actor_material(boot.texture, false)
	boot.name = "Boot"
	both.add_child(boot)
	both.reset_physics_interpolation()
	pup.reparent(both)
	var seat := r.position
	var t := _begin_gesture()
	var from := pup.position
	var on := Vector3(_px(4), _px(8), 0.03)
	_frame(pup, "idle_right_0", true)
	t.tween_method(func(w: float):
		pup.position = from.lerp(on, w) + Vector3.UP * sin(w * PI) * _px(5)
	, 0.0, 1.0, 0.3)
	t.tween_callback(_frame.bind(pup, "peek"))
	t.tween_interval(0.45)
	t.tween_callback(_frame.bind(pup, "sleep"))
	t.tween_callback(_gesture_sound.bind("bedding"))
	t.tween_interval(0.5)
	# Ada comes over to look.
	_close_up(seat + Vector3(0.75, 0.25, 0), 24, 17)
	t.tween_callback(_frame.bind(ada, "idle_down_0"))
	_steps(t, ada.position, seat + Vector3(1.6, 0, 0.1), 4, 1.0)
	t.tween_callback(_frame.bind(ada, "idle_right_0", true))
	t.tween_interval(0.3)
	await t.finished
	Game.busy = false


## Ada has them in her hands. `side` is which way she's facing.
func _hold(frame: String, side: float) -> void:
	_frame(ada, frame, side < 0.0)
	var hand: Vector2 = HOLD.get(frame, HOLD.carry)
	props.Bundle.position = Vector3(_px(hand.x) * side, _px(hand.y), 0.08)


func _lift_both(t: Tween) -> void:
	var both: Node3D = props.Bundle
	# Frame Ada’s hands and the sleeping puppy as the boot comes off.
	_close_up(both.position + Vector3(0.45, 0.43, 0), 18, 13)
	var by := both.position + Vector3(_px(HOLD.tie.x), 0, 0.02)
	_frame(ada, "idle_right_0", true)
	_steps(t, ada.position, by, 2, 0.26)
	t.tween_callback(_frame.bind(ada, "tie", true))
	t.tween_interval(0.3)
	t.tween_callback(_gesture_sound.bind("bedding"))
	t.tween_callback(func():
		both.reparent(ada)
		room.rook.use_frames(SOCK)
		_hold("tie", -1.0)
		both.reset_physics_interpolation())
	t.tween_interval(0.16)
	t.tween_callback(_hold.bind("bend", -1.0))
	t.tween_interval(0.22)
	t.tween_callback(_hold.bind("carry", -1.0))
	# A step back, clear of Rook's knee.
	_steps(t, by, by + Vector3(0.36, 0, 0), 1, 0.24, true)


## Across the kitchen and up past the top of the frame, one tread a stride.
func _carry_upstairs(t: Tween) -> void:
	var both: Node3D = props.Bundle
	_hold("carry", 1.0)
	var foot := STAIR_FOOT - STAIR_STEP
	foot.y = 0.0
	_steps(t, ada.position, foot, 11, 2.7, true, false)
	t.parallel().tween_callback(_close_up.bind(Vector3(3.4, 1.1, 0), 24, 25)).set_delay(0.7)
	# With the stair lamp out, the puppy's own flame has to show the way.
	for light in pup.get_children():
		if light is OmniLight3D:
			t.parallel().tween_property(light, "light_energy", 0.45, 1.5)
			t.parallel().tween_property(light, "omni_range", 2.6, 1.5)
			t.parallel().tween_property(light, "light_energy", 1.1, 0.4).set_delay(2.5)
	t.tween_callback(func():
		# Held in front of her, with a tail and a boot heel past her elbow.
		both.position = Vector3(-_px(22), _px(44), -0.06)
		both.reset_physics_interpolation())
	for i in STAIR_TOP + 1:
		# Each foot lands on its own tread.
		var stride := 0 if i % 2 else 2
		t.tween_callback(_frame.bind(ada, "walk_up_%d" % stride))
		t.tween_property(ada, "position", STAIR_FOOT + STAIR_STEP * i, 0.17).set_trans(Tween.TRANS_SINE)
		t.tween_callback(_gesture_sound.bind("step_wood"))
		t.tween_callback(_frame.bind(ada, "walk_up_%d" % (stride + 1)))
		t.tween_interval(0.1)
	t.tween_callback(ada.hide)


## The words are over but Ada's still on her way. A fresh Confirm skips it.
func _see_them_off() -> void:
	Game.busy = true
	var since := 0.0
	while _exit and _exit.is_valid():
		await ticked
		since += _dt()
		if since > 0.4 and ((auto and fast) or Input.is_action_just_pressed("confirm")):
			_skipping = true
			_exit.custom_step(60.0)
			_skipping = false
	Game.busy = false


## Five in the morning: no sun yet, and only the lamp by Ada is lit.
func _before_dawn() -> void:
	var world := room.get_node("Environment") as WorldEnvironment
	# The map shares its air with Chapter 1. Work on a copy.
	world.environment = world.environment.duplicate()
	_air().ambient_light_color = Color("#6F7FB4")
	_air().ambient_light_energy = 0.8
	room.rook.get_node("Fill").light_energy = 1.2
	for id in ["DeskLight", "StairLight"]:
		room.get_node("Lights/" + id).hide()
		(room.get_node("World/" + id) as Sprite3D).modulate = Color(0.22, 0.24, 0.34)
	var lamp := room.get_node("Lights/TeaLight") as FlickerLight
	lamp.base_energy = 3.4
	lamp.omni_range = 7.0
	for id in ["WestWindow", "EastWindow"]:
		# The same panes as later this morning, before the light gets there.
		var pane := room.get_node("World/" + id) as Sprite3D
		pane.texture = load(PROPS + "day_window.png")
		# The night view is a shader on the pane; daylight is the texture alone.
		pane.material_override = null
		pane.modulate = Color(0.2, 0.27, 0.5)
		var light := room.get_node("Lights/" + id) as OmniLight3D
		light.light_color = Color("#6488D8")
		light.light_energy = 2.6
		light.omni_range = 6.0


## The sky gets there while Rook finds Ada's boots.
func _dawn() -> void:
	# The room owns this, so it can't outlive the kitchen.
	var t := room.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_air(), "ambient_light_color", Color("#C9BCC0"), 5.0)
	t.tween_property(_air(), "ambient_light_energy", 1.0, 5.0)
	for id in ["WestWindow", "EastWindow"]:
		t.tween_property(room.get_node("World/" + id), "modulate", Color(1.0, 0.92, 0.86), 5.0)
		t.tween_property(room.get_node("Lights/" + id), "light_color", Color("#FFD2A0"), 5.0)
		t.tween_property(room.get_node("Lights/" + id), "light_energy", 3.0, 5.0)


## A beat is over, in its own time or by Confirm. What it was playing must not
## run on under the next line. A phone nobody has answered keeps ringing.
func _beat_over() -> void:
	_finish_gesture()
	if not _ringing:
		tune.stop()


func _onto_bed() -> void:
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	props.Night.bed_run(t)
	await t.finished


func _bound(t: Tween, from: Vector3, to: Vector3, duration: float) -> void:
	t.tween_callback(_gesture_sound.bind("paw"))
	t.tween_method(func(w: float):
		pup.position = from.lerp(to, w) + Vector3.UP * absf(sin(w * TAU * 3)) * _px(4)
	, 0.0, 1.0, duration)


func _morning() -> void:
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	var t := create_tween().set_parallel()
	t.tween_property(sun, "light_color", Color("#FFE2B0"), 6.0)
	t.tween_property(sun, "light_energy", 1.9, 6.0)
	t.tween_property(_air(), "ambient_light_color", Color("#D8D6D2"), 6.0)
	t.tween_property(_air(), "background_color", Color("#E3CDB4"), 6.0)


## Rook sits with their back to her. She comes out while the player leaves
## the controls alone, and stops if they get up.
## `past` bends her path, so she can come round rather than through them.
func _sit_still(spot: Trigger, seat: Vector3, tip: String, steps := 4, past := Vector3.INF) -> void:
	var r := room.rook
	var gone := 0.0
	var sitting := false
	var quiet := 0.0
	var from := pup.position
	var to := from
	while gone < 1.0:
		if Game.state.has_flag("d_sitting"):
			Game.state.set_flag("d_sitting", false)
			sitting = true
			quiet = 0.0
			r.velocity = Vector3.ZERO
			await _go_and_sit(r, seat)
			_pose(r, "tap", "right")
			to = r.position + Vector3(0.42, 0, 0.06)
			from = pup.position.lerp(home, 0.0)
			spot.requires_flag = "d_never"
			_want(null)
			_close_up(r.position + Vector3(0.3, 0.3, 0), 27, 19)
			if tip != "":
				_hint(tip)
		await ticked
		if Game.busy:
			continue
		if sitting and Vector2(r.velocity.x, r.velocity.z).length() > 0.3:
			sitting = false
			spot.requires_flag = ""
			spot.action_text = "Sit back down"
			_pose(r, "", "")
			room.rig.release()
			_want(spot)
			_frame(pup, "peek")
			_hint("She's stopped. Sit down again." if tip != "" else "")
			home = pup.position
			from = home
			gone = 0.0
		if not sitting:
			continue
		quiet += _dt()
		if quiet < 1.2:
			continue
		# She recognises Rook sooner on the second approach.
		var before := gone
		gone = minf(1.0, gone + _dt() / (1.75 * steps))
		var step := floorf(gone * steps)
		var along := (step + smoothstep(0.0, 0.45, gone * steps - step)) / steps
		along = minf(along, 1.0)
		var bend := past if past.is_finite() else from.lerp(to, 0.5)
		pup.position = from.lerp(bend, along).lerp(bend.lerp(to, along), along)
		var moving := gone * steps - step < 0.45
		if moving:
			_frame(pup, "idle_right_0", to.x < from.x)
			pup.position.y = absf(sin(gone * 60.0)) * _px(2)
		else:
			_frame(pup, "peek" if int(step) % 2 else "idle_down_0")
		if floorf(before * steps) != step:
			_sound("paw")
	_hint("")
	pup.position = to


## Wick walks ahead, and waits whenever Rook falls behind.
func _lead(path: Array) -> void:
	leading = true
	var wick := room.wick
	for p: Vector3 in path:
		var stuck := 0.0
		while leading and is_instance_valid(wick):
			var d := Vector2(p.x - wick.position.x, p.z - wick.position.z)
			if d.length() < 0.2:
				break
			var r := room.rook
			var gap := Vector2(r.position.x - wick.position.x, r.position.z - wick.position.z)
			var ahead := gap.dot(d.normalized()) > 0.0
			# Keep following the path if Rook ran past the turn before Wick.
			var past_turn := part == 5 and spots.has("d5_cafe") and (r.position.x < -5.3 or r.position.z > 4.2)
			if Game.busy or (gap.length() > 3.2 and not ahead and not past_turn):
				wick.input_override = Vector2.ZERO
				if not Game.busy and wick.velocity.length() < 0.1:
					wick.face_toward(r.position)
					if gap.length() > 5.0 and wick.pose == "":
						_pose(wick, "sit", "right" if gap.x > 0 else "left")
			else:
				wick.running = r.running or gap.length() < 1.2
				wick.input_override = d.normalized()
				stuck += _dt() if wick.velocity.length() < 0.2 else 0.0
				if stuck > 1.5:
					wick.position = p
			await get_tree().physics_frame
	if leading and is_instance_valid(wick):
		wick.input_override = Vector2.ZERO


# ---------------------------------------------------------------- stage

## Every scene asks for its place first. Whoever owns the map overrides this
## and has to leave `room` set and its dialogue connected (see _adopt).
func _open(_place: String, _young: bool, _dress := true, _pending := false) -> void:
	pass


func _adopt() -> void:
	room = get_tree().current_scene as Harbour
	_listen()


func _listen() -> void:
	room.dialogue.request_pose.connect(_on_pose)
	room.dialogue.beat_finished.connect(_beat_over)
	room.dialogue.closed.connect(_dialogue_closed)


var _at_corner := false


var _visited_cafe := false


var _sat_low := false


func _dialogue_closed(label: String) -> void:
	if auto and label == "d4_machines":
		var mug := room.get_node("World/Mug") as Node3D
		if not is_equal_approx(mug.position.x, 3.37) or not is_zero_approx(mug.rotation.z):
			push_error("The mug did not settle on the shelf before the puppy hid.")
		print("LAUNDRY after=", ended)
	ended = label
	if label == "d5_cafe":
		_visited_cafe = true
		_drop("d5_cafe")
	elif label == "d5_low":
		_sat_low = true
	elif label == "d5_leave":
		_drop("d5_leave")


## The goodbye's own stage, without the part that starts it.
func _memory() -> Node:
	var here := get_tree().current_scene as Harbour
	if not here or here.map_id not in ["churchyard", LongOpening.BUS]:
		await _open("churchyard", true)
	elif here != room:
		_adopt()
	var mem = load("res://world/prologue.gd").new()
	mem.name = "Memory"
	room.add_child(mem)
	Game.state.set_flag("prologue_pending")
	await get_tree().physics_frame
	return mem


func _air() -> Environment:
	return (room.get_node("Environment") as WorldEnvironment).environment


func _clear_spots() -> void:
	for t in room.triggers():
		t.free()


func _doll(id: String, dir: String, at: Vector3, initial := "idle_down_0") -> Sprite3D:
	var tex: Texture2D = load(dir + "/" + initial + ".png")
	var s := WorldScale.sprite(tex)
	s.name = id
	s.offset.y -= 8
	s.layers = 1 | Walker.CHAR_LAYER
	s.material_override = Walker.actor_material(tex, dir == PUP)
	s.set_meta("dir", dir)
	room.add_child(s)
	s.position = at
	if dir == ADA:
		s.add_child(room.rook.get_node("Shadow").duplicate())
	return s


func _baby(id: String, at: Vector3) -> Sprite3D:
	var s := _doll(id, PUP, at)
	s.material_override.set_shader_parameter("candle_energy", 0.45)
	var light := OmniLight3D.new()
	light.name = "TailLight"
	light.light_color = Color("#F8C786")
	light.light_energy = 0.22
	light.omni_range = 1.1
	light.light_specular = 0.0
	light.position = preload("res://world/prologue.gd").puppy_light("idle_down_0", false)
	s.add_child(light)
	return s


func _frame(who: Sprite3D, frame: String, left := false) -> void:
	var plain := frame.begins_with("idle") or frame.begins_with("walk")
	var tex: Texture2D = load("%s/%s.png" % [who.get_meta("dir"), frame if plain else "pose_" + frame])
	who.texture = tex
	who.flip_h = left
	if who == pup:
		who.get_node("TailLight").position = preload("res://world/prologue.gd").puppy_light(frame, left)
	if who.material_override:
		who.material_override.set_shader_parameter("tex", tex)


func _pose(who: Walker, pose: String, look := "right") -> void:
	who.pose_facing = look if pose != "" else ""
	who.set_pose(pose)


func _npc(id: String, frames: String, at: Vector3, look: String) -> Npc:
	var n := Npc.new()
	n.frames_dir = "res://art/world/chars/" + frames
	n.foot_inset_px = 8
	n.start_facing = look
	n.name = id
	n.collision_layer = 0
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	shape.shape = CapsuleShape3D.new()
	n.add_child(shape)
	n.add_child(room.rook.get_node("Shadow").duplicate())
	room.get_node("Npcs").add_child(n)
	# Walker starts with idle_down. The baker and Jean only have profiles.
	var profile := n.get_node("Sprite") as Sprite3D
	profile.offset.y = profile.texture.get_height() * 0.5
	n.position = at
	return n


## The seat can be over a metre from where the player stood to choose it.
func _go_and_sit(who: Walker, seat: Vector3) -> void:
	_pose(who, "", "")
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	who.stroll(t, seat, maxf(0.2, who.position.distance_to(seat) / who.walk_speed))
	_sliding = t
	await t.finished


func _scamper(who: Sprite3D, to: Vector3, time: float) -> void:
	_frame(who, "idle_right_0", to.x < who.position.x)
	var from := who.position
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(w: float):
		if is_instance_valid(who):
			who.position = from.lerp(to, w) + Vector3.UP * absf(sin(w * time * 22.0)) * _px(4)
	, 0.0, 1.0, time)
	_sound("paw")
	await t.finished


func _luggage(frame: String, at: Vector3) -> void:
	var luggage := _sprite_prop("Case", frame, at)
	luggage.offset.y -= 8


func _sprite_prop(id: String, key: String, at: Vector3) -> Sprite3D:
	var s := WorldScale.sprite(load(PROPS + key + ".png"))
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	room.add_child(s)
	s.position = at
	props[id] = s
	return s


func _basket(at: Vector3) -> void:
	_sprite_prop("BasketBack", "wicker_basket", at)
	_sprite_prop("BasketFront", "wicker_front", at + Vector3(0, 0, 0.08))


## Something to press Confirm on. `mark` is where the star floats.
func _spot(label: String, at: Vector3, size: Vector3, mark := Vector3.INF, word := "", kind := "examine") -> Trigger:
	var t := Trigger.new()
	t.trigger_id = label
	t.dlg_label = label
	t.kind = kind
	t.size = size
	t.collision_layer = 0
	t.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	t.add_child(shape)
	t.action_text = word
	t.prompt_point = mark
	t.position = at + Vector3.UP * size.y * 0.5
	room.get_node("Triggers").add_child(t)
	if kind == "step":
		t.body_entered.connect(room.step_on.bind(t))
	spots[label] = t
	return t


func _drop(label: String) -> void:
	if spots.has(label):
		if goal == spots[label]:
			_want(null)
		spots[label].queue_free()
		spots.erase(label)


## Where the player should go next. Draws a small star there.
func _want(spot: Trigger, hidden := false) -> void:
	goal = spot
	if star:
		star.queue_free()
		star = null
	if not spot or hidden or not spot.prompt_point.is_finite():
		return
	var img := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	for i in 9:
		img.set_pixel(4, i, Color("#FFF8E6"))
		img.set_pixel(i, 4, Color("#FFF8E6"))
	img.fill_rect(Rect2i(3, 3, 3, 3), Color("#FFF8E6"))
	star = Sprite3D.new()
	star.texture = ImageTexture.create_from_image(img)
	star.pixel_size = 2.0 / WorldScale.TEXELS_PER_METRE
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	star.no_depth_test = true
	room.add_child(star)
	star.position = spot.prompt_point


func _say(label: String) -> void:
	while Game.busy:
		await get_tree().process_frame
	await room.play_scene(label)
	await get_tree().physics_frame


func _heard(label: String) -> void:
	while ended != label:
		await ticked
	while Game.busy:
		await ticked


func _visit(label: String, at: Vector3, size: Vector3, mark: Vector3, word := "") -> void:
	_want(_spot(label, at, size, mark, word))
	await _heard(label)
	_drop(label)


func _until_sitting(label: String) -> void:
	while not (ended == label and Game.state.has_flag("d_sitting")):
		await ticked


func _close_up(aim: Vector3, pitch: float, lens: float) -> void:
	room.rig.frame_story(aim, pitch, lens)


func _drop_curtain() -> void:
	if shade.modulate.a >= 1.0:
		return
	Game.busy = true
	var t := create_tween()
	t.tween_property(shade, "modulate:a", 1.0, 0.45)
	await t.finished
	if room and is_instance_valid(room) and not room.dialogue.is_open():
		Game.busy = false


func _lift_curtain() -> void:
	var t := create_tween()
	t.tween_interval(0.15)
	t.tween_property(shade, "modulate:a", 0.0, 0.6)
	await t.finished


func _hint(words: String) -> void:
	var t := create_tween()
	if words != "":
		hint.text = words
	t.tween_property(hint, "modulate:a", 1.0 if words != "" else 0.0, 0.25)


func _px(n: float) -> float:
	return WorldScale.px(n)


func _dt() -> float:
	return 0.0 if get_tree().paused else get_physics_process_delta_time()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout


# ---------------------------------------------------------------- sound

func bell_shaking() -> bool:
	return _ringing and CallSounds.ringing_at(_clock - (_next_ring - CallSounds.PERIOD))


## The controller goes with the bell until somebody answers.
func _buzz() -> void:
	for start: float in CallSounds.STRIKES:
		if start > 0.0:
			await get_tree().create_timer(start, false).timeout
		if _ringing:
			Controls.rumble("bell")


func _sound(cue: String) -> void:
	match cue:
		"whistle":
			tune.stream = CallSounds.whistle()
			tune.play()
		"ring":
			if not _bell:
				_bell = CallSounds.ring()
			tune.stream = _bell
			tune.play()
		"pen":
			tune.stream = CallSounds.pen()
			tune.play()
		"rumble":
			rumble.stream = CallSounds.machines()
			rumble.volume_linear = 1.0
			rumble.play()
			_rattle_mug()
		_:
			room.get_node("HarbourSound").foley.play_cue(cue)


## The first jolts walk the mug along the shelf just before the puppy bolts.
## Bind to the prop so a part jump also cancels the sound cue.
func _rattle_mug() -> void:
	var mug := room.get_node("World/Mug") as Node3D
	var at := mug.position
	var motion := mug.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in 4:
		var landing := at + Vector3.RIGHT * _px(4 * (i + 1))
		var tilt := 0.18 if i % 2 == 0 else -0.18
		motion.tween_property(mug, "rotation:z", tilt, 0.07)
		motion.parallel().tween_property(mug, "position", landing + Vector3.UP * _px(2), 0.07)
		motion.tween_property(mug, "rotation:z", 0.0, 0.08)
		motion.parallel().tween_property(mug, "position", landing, 0.08)
		if i == 0:
			motion.tween_callback(_sound.bind("glass"))


## The machines finish their cycle. A hard stop sounds like a fault.
func _wind_down() -> void:
	var t := create_tween()
	t.tween_property(rumble, "volume_linear", 0.0, 0.7)
	t.tween_callback(rumble.stop)


# ---------------------------------------------------------------- every tick

func _physics_process(delta: float) -> void:
	_clock += delta
	ticked.emit()
	if _ringing and _clock > _next_ring and room and is_instance_valid(room):
		_next_ring = _clock + CallSounds.PERIOD
		_sound("ring")
		_buzz()
	if is_instance_valid(star) and star:
		star.modulate.a = 0.55 + 0.45 * sin(_clock * 5.0)
		star.visible = not Game.busy and not room.cues.showing_for(goal)
	if room and is_instance_valid(room):
		var cam := room.rig.get_node("Camera") as Camera3D
		cam.v_offset = sin(_clock * 46.0) * 0.012 * _shake
		if auto and not (replay and replay.is_open()):
			_autoplay(delta)


# ---------------------------------------------------------------- self-play

func _auto_stop() -> void:
	if room and is_instance_valid(room):
		room.rook.input_override = null


func _autoplay(delta: float) -> void:
	var box := room.dialogue
	if box.is_open():
		_auto_stop()
		_pace += delta
		if box.in_beat():
			_pace = 0.0
			if fast:
				box.advance()
		elif box.choice_pending():
			if _pace > (0.1 if fast else 1.8):
				_pace = 0.0
				var last := box._choice_options.size() - 1
				var want := last if pick < 0 else mini(pick, last)
				if box._choice_options[0].text.begins_with("The kettle"):
					want = goodbye
				# Never go round the same wrong answer for ever.
				if want != last and Game.state.has_flag("d_auto_" + str(box._choice_options[want].label)):
					want = last
				Game.state.set_flag("d_auto_" + str(box._choice_options[want].label))
				box.choose(want)
		elif _pace > (0.05 if fast else 0.6 + box._plain.length() / 17.0):
			_pace = 0.0
			box.advance()
			if box._typing():
				box.advance()
		return
	_pace = 0.0
	if Game.busy or shade.modulate.a > 0.5 or part == 2:
		return
	if part == 5 and _city_detour():
		return
	if goal and is_instance_valid(goal):
		if part == 4 and goal.trigger_id == "d4_window":
			# The laundry starts even if the player hasn't examined anything.
			if pick == 2:
				_auto_stop()
				return
			if pick == 1:
				_go_to(spots.d4_shelf)
				return
		_go_to(goal)
	elif leading:
		_toward(room.wick.position, 1.4)
	else:
		_auto_stop()


# Use movement and the normal interaction target so the alternate routes
# exercise the same triggers, facing and reach as a player.
func _city_detour() -> bool:
	var r := room.rook
	if pick == 1 and spots.has("d5_near") and ended == "d5_start":
		_go_to(spots.d5_near)
		return true
	if spots.has("d5_cafe") and _at_corner and pick == 0:
		_toward(Vector3(-16, 0, 1.6), 0.1)
		return true
	if leading and ended in ["d5_corner", "d5_cafe"] and r.position.z < 3.0:
		_toward(Vector3(-7, 0, 3.4), 0.1)
		return true
	if not spots.has("d5_found"):
		return false
	if pick == 0 and not Game.state.has_flag("d_walked_away"):
		_toward(Vector3(-2.2, 0, 12.4), 0.1)
		return true
	if pick != 0 and pick != 1 and not _sat_low:
		var at := room.wick.position
		if r.position.distance_to(at) > 1.1:
			_toward(at, 0.1)
		else:
			_auto_stop()
			r.face_toward(at)
			room.interact()
		return true
	return false


func _go_to(spot: Trigger) -> void:
	var r := room.rook
	if spot.kind == "examine" and spot.distance_to_point(r.position) < (0.75 if part == 1 else 1.15):
		_auto_stop()
		r.face_toward(Vector3(spot.position.x, r.position.y, spot.position.z))
		room.interact()
		return
	# Round the end of the shelter rather than through it.
	if spot.trigger_id == "d5_found" and (r.position.x < 6.7 or r.position.z > 10.4):
		_toward(Vector3(7.0, 0, 12.4 if r.position.x < 6.7 else 10.0), 0.1)
		return
	if spot.trigger_id in ["d1_table", "d1_string"] and r.position.z < 2.25:
		_toward(Vector3(-2.7, 0, 0.3 if r.position.x < -2.95 else 2.5), 0.1)
		return
	_toward(spot.position, 0.1)


func _toward(at: Vector3, stop: float) -> void:
	var d := Vector2(at.x - room.rook.position.x, at.z - room.rook.position.z)
	room.rook.input_override = Vector2.ZERO if d.length() < stop else d.normalized()
