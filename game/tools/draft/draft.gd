extends Node
## THROWAWAY. Runs the longer prologue on top of the real game without
## changing it. It opens each place, puts stand-ins in it and waits for the
## player. docs/story/prologue-expanded.md is the script it follows.

const YOUNG := "res://art/world/chars/young_rook"
const PUP := "res://art/world/chars/puppy_wick"
const ADA := "res://art/world/chars/ada"
const PROPS := "res://art/world/props/"
const LAUNDRY := "res://tools/draft/laundry.tscn"
const CITY := "res://tools/draft/city.tscn"
const FLAT := "res://tools/draft/flat.tscn"
const SAVE := "user://prologue_draft.json"
const DARK := Color("#100F1A")

var first := 1
var auto := false
var fast := false
var stills := ""
var goodbye := 2
var pick := -1

var room: Harbour
var shade := ColorRect.new()
var hint := Label.new()
var star: Sprite3D
var spots := {}
var goal: Trigger
## The last conversation to finish.
var ended := ""
var part := 0
var times := {}
var rumble := AudioStreamPlayer.new()
var tune := AudioStreamPlayer.new()

# Whoever is on stage in this part.
var ada: Sprite3D
var pup: Sprite3D
var baby_flame: OmniLight3D
var props := {}
var home := Vector3.ZERO
var leading := false
var _ringing := false
var _next_ring := 0.0
var _shake := 0.0
var _pace := 0.0
var _still_at := 0.0
var _still_n := 0
var _clock := 0.0


func _ready() -> void:
	process_physics_priority = -2
	Game.save_path = SAVE
	Game.options.apply(get_tree())
	var extra := DlgParser.parse(FileAccess.get_file_as_string("res://tools/draft/draft.dlg"))
	for e: String in extra.errors:
		# Most "unknown" labels are in the real script.
		if not (e.contains("unknown label") and Game.story.has(e.get_slice("'", 1))):
			push_error("draft.dlg: " + e)
	Game.story.merge(extra.nodes, true)
	GameData._table("speakers").merge({
		"jean": {"name": "Jean", "voice": 1.08}, "dunmore": {"name": "Mr Dunmore", "voice": 0.66}})
	var top := CanvasLayer.new()
	top.layer = 110
	add_child(top)
	shade.color = DARK
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(shade)
	DialogueBox.style_body(hint)
	hint.position = Vector2(0, 328)
	hint.size = Vector2(640, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = DialogueBox.GOLD
	hint.modulate.a = 0.0
	top.add_child(hint)
	for player: AudioStreamPlayer in [rumble, tune]:
		player.bus = &"Effects"
		add_child(player)
	_play_from(first)


func _play_from(n: int) -> void:
	Game.new_game()
	Game.state.set_flag("draft")
	if n > 3:
		Game.state.set_flag(["miss_kettle", "miss_pups", "miss_ada"][goodbye])
	if n > 2:
		Game.state.set_flag("packed_ticket")
	var parts := [_feed, _tickets, _bus_stop, _first_night, _slippers, _telephone, _last_bus]
	for i in range(n, parts.size() + 1):
		part = i
		var began := _clock
		await parts[i - 1].call()
		times[i] = _clock - began
		print("PART %d: %.0f s" % [i, times[i]])
	_report()


func _report() -> void:
	var total := 0.0
	var lines := PackedStringArray()
	for i in times:
		total += times[i]
		lines.append("Part %d: %d:%02d" % [i, int(times[i]) / 60, int(times[i]) % 60])
	lines.append("All: %d:%02d" % [int(total) / 60, int(total) % 60])
	print("\n".join(lines))
	var f := FileAccess.open("user://prologue_draft_times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	if auto:
		await get_tree().create_timer(2.0).timeout
		get_tree().quit()
	else:
		queue_free()  # The real Chapter 1 carries on.


# ---------------------------------------------------------------- parts

## 1. Ada's kitchen before dawn.
func _feed() -> void:
	await _open("cottage", true)
	room.rook.position = Vector3(3.2, 0, 1.6)
	room.rook.face_toward(Vector3(-3, 0, 1.0))
	_clear_spots()
	_prop_box("Case", Vector3(0.95, 0.24, 2.95), Vector3(0.7, 0.48, 0.24), Color("#8A4F35"))
	ada = _doll("Ada", ADA, Vector3(-2.35, 0, 0.9))
	_frame(ada, "idle_right_0")
	home = Vector3(-4.75, 0, 1.5)
	pup = _baby("Pup", home)
	_frame(pup, "peek")
	await _lift_curtain()
	await _say("d1_start")
	await _visit("d1_bottles", Vector3(-5, 0, -2.6), Vector3(2.2, 1.8, 0.7), Vector3(-4.5, 2.0, -2.9))
	_sound("whistle")
	await _wait(1.5)
	var litter := []
	for i in 5:
		var start: Vector3 = [Vector3(6.2, 0, 1.4), Vector3(0.4, 0, 3.2), Vector3(4.6, 0, -0.8), Vector3(5.6, 0, 2.4), Vector3(1.4, 0, 2.8)][i]
		var p := _baby("Litter%d" % i, start)
		litter.append(p)
		var spot := Vector3([-0.5, 0.15, 0.8, -0.15, 0.6][i], 0, [-0.5, -0.8, -0.55, 0.1, 0.0][i])
		_scamper(p, spot, 0.9 + i * 0.22)
	await _wait(2.2)
	for p in litter:
		_frame(p, "paw", true)
	await _say("d1_count")
	var table := _spot("d1_table", Vector3(-4.6, 0, 1.75), Vector3(2.4, 1.8, 0.6), Vector3(-4.75, 0.75, 1.75))
	_want(table)
	await _until_sitting("d1_table")
	await _sit_still(table, Vector3(-4.3, 0, 2.4), "Let go of the controls and wait.")
	_drop("d1_table")
	_frame(pup, "sleep")
	await _wait(1.0)
	_close_up(room.rook.position + Vector3(0.75, 0.25, 0), 24, 17)
	ada.position = room.rook.position + Vector3(1.75, 0, 0.02)
	_frame(ada, "idle_right_0", true)
	await _say("d1_asleep")
	room.rook.pose_facing = ""
	room.rook.set_pose("")
	room.rig.release()
	for p in litter:
		_scamper(p, Vector3(5.2, 0, 1.0), 1.4)
	await _visit("d1_boots", Vector3(-1.41, 0, 3.0), Vector3(0.9, 1.8, 0.5), Vector3(-1.2, 0.45, 3.07))
	room.get_node("World/Boots").hide()
	_sound("step_wood")
	await _wait(0.5)


## 2. The real ticket hunt. Ends when Rook opens the front door.
func _tickets() -> void:
	await _open("cottage", true, false, true)
	_lift_curtain()
	while not get_tree().root.has_node("MapPassage"):
		if auto:
			_auto_tickets()
		await get_tree().physics_frame
	_auto_stop()
	# The next place must not start the old version by itself.
	Game.state.set_flag("prologue_pending", false)
	while shade.modulate.a < 1.0:
		shade.modulate.a = minf(1.0, shade.modulate.a + 0.08)
		await get_tree().physics_frame
	while get_tree().root.has_node("MapPassage"):
		await get_tree().process_frame


## 3. The real goodbye, played by the real scene.
func _bus_stop() -> void:
	var mem := await _memory()
	_lift_curtain()
	await room.dialogue.run("morning_goodbye")
	await _drop_curtain()
	mem.queue_free()


## 4. Laundry Row, the first night.
func _first_night() -> void:
	await _open(LAUNDRY, true)
	Game.state.set_flag("d_tried_sitting", false)
	_clear_spots()
	_basket(Vector3(0.9, 0, 0.75))
	pup = _baby("Pup", Vector3(0.9, _px(19), 0.78))
	_frame(pup, "idle_down_0")
	_prop_box("Case", Vector3(1.75, 0.24, 1.6), Vector3(0.7, 0.48, 0.24), Color("#8A4F35"))
	await _lift_curtain()
	await _say("d4_start")
	var window := _spot("d4_window", Vector3(-0.35, 0, -2.2), Vector3(1.2, 1.8, 0.8), Vector3(-0.35, 1.9, -2.5))
	var shelf := _spot("d4_shelf", Vector3(3.3, 0, -2.3), Vector3(1.0, 1.8, 0.7), Vector3(3.35, 1.8, -2.4))
	_want(window)
	# After a look round, or a few seconds, the machines start.
	var since := 0.0
	while since < 14.0 and ended not in ["d4_window", "d4_shelf"]:
		await get_tree().physics_frame
		since += _dt() * (0.0 if Game.busy else 1.0)
	while Game.busy:
		await get_tree().physics_frame
	_want(null)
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
	_drop("d4_window")
	_drop("d4_shelf")
	var bed := _spot("d4_bed", Vector3(-2.5, 0, -0.85), Vector3(2.3, 1.8, 0.5), Vector3(-2.35, 0.8, -0.9))
	_want(bed)
	await _until_sitting("d4_bed")
	await _sit_still(bed, Vector3(-1.75, 0, -0.3), "")
	_drop("d4_bed")
	_frame(pup, "idle_right_0", true)
	_close_up(room.rook.position + Vector3(0.3, 0.25, 0), 22, 16)
	await _say("d4_lean")
	await _wait(1.6)
	_shake = 0.0
	rumble.stop()
	await _wait(0.8)
	room.rig.release()
	room.rook.pose_facing = ""
	room.rook.set_pose("")
	await _onto_bed()
	for label in ["d4_lift", "d4_lift_again"]:
		await _visit(label, Vector3(-2.6, 0, -0.85), Vector3(2.3, 1.8, 0.5), Vector3(-2.2, 1.2, -0.9), "Pick her up")
	await _visit("d4_call", Vector3(3.95, 0, 1.15), Vector3(0.5, 1.8, 1.0), Vector3(3.95, 1.65, 1.25), "Call Ada")
	room.rig.release()
	# Lights out. One small flame in the middle of the bed.
	await _drop_curtain()
	room.rook.hide()
	for light: Light3D in room.get_node("Lights").get_children():
		light.visible = light.name == "Window"
		light.light_energy *= 0.5
	_air().ambient_light_energy = 0.35
	_frame(pup, "sleep")
	pup.position = Vector3(-2.75, 0.62, -1.1)
	_close_up(Vector3(-2.4, 0.5, -0.9), 26, 17)
	await _lift_curtain()
	await _wait(3.2)


## 5. A spring morning. Wick leads.
func _slippers() -> void:
	await _open(CITY, false)
	_clear_spots()
	var sound := room.get_node("HarbourSound") as HarbourSound
	sound.indoors = false
	sound.hilltop = true
	var wick := room.wick
	wick.show()
	room.place.wick_chat = "d5_nothing"
	_npc("Baker", "bryony", Vector3(16.6, 0, -0.45), "left")
	await _lift_curtain()
	await _say("d5_start")
	var near := _spot("d5_near", Vector3(7.2, 0, -0.5), Vector3(2.0, 1.8, 1.0), Vector3(7.2, 2.2, -0.8))
	var good := _spot("d5_good", Vector3(16.2, 0, -0.5), Vector3(2.4, 1.8, 1.0), Vector3(15.6, 2.2, -0.8), "Buy bread")
	_want(good)
	_lead([Vector3(5.0, 0, 1.6), Vector3(10.0, 0, 1.6), Vector3(15.2, 0, 0.9)])
	await _heard("d5_good")
	leading = false
	_drop("d5_good")
	_want(null)
	wick.input_override = null
	var jean := _npc("Jean", "lettie", Vector3(2.4, 0, 1.0), "right")
	var meet := _spot("d5_jean", Vector3(2.4, 0, 1.8), Vector3(5.0, 1.8, 5.0), Vector3(2.4, 2.1, 1.0), "", "step")
	_want(meet)
	await _heard("d5_jean")
	_drop("d5_jean")
	_drop("d5_near")
	room.rig.release()
	_spot("d5_corner", Vector3(-7.0, 0, 1.6), Vector3(3.4, 1.8, 5.0), Vector3.INF, "", "step")
	_spot("d5_cafe", Vector3(-15.4, 0, 1.6), Vector3(4.0, 1.8, 5.0), Vector3.INF, "", "step")
	_spot("d5_bench", Vector3(2.8, 0, 12.4), Vector3(3.0, 1.8, 4.6), Vector3.INF, "", "step")
	_want(null)
	_lead([Vector3(-5.6, 0, 1.6), Vector3(-7.0, 0, 3.2), Vector3(-7.0, 0, 8.6), Vector3(-6.0, 0, 11.9), Vector3(0, 0, 12.3), Vector3(3.7, 0, 11.75)])
	await _heard("d5_corner")
	_drop("d5_corner")
	await _heard("d5_bench")
	_drop("d5_bench")
	leading = false
	_drop("d5_cafe")
	jean.hide()
	wick.input_override = Vector2.ZERO
	wick.set_physics_process(false)
	wick.position = Vector3(3.7, 0, 11.75)
	_pose(wick, "sprawl")
	room.place.wick_chat = "d5_low"
	_spot("d5_leave", Vector3(-2.2, 0, 12.4), Vector3(1.6, 1.8, 4.6), Vector3.INF, "", "step")
	var behind := _spot("d5_found", Vector3(5.3, 0, 10.1), Vector3(2.4, 1.8, 0.8), Vector3(5.4, 2.6, 10.2), "", "step")
	_sprite_prop("Dunmore", "inn_regular_a_0", Vector3(5.3, -_px(6), 10.15))
	_want(behind, not auto)
	await _heard("d5_found")
	room.place.wick_chat = "d5_nothing"
	_drop("d5_found")
	_drop("d5_leave")
	props.Dunmore.hide()
	jean.hide()
	await _wait(0.5)
	var r := room.rook
	r.position = Vector3(2.75, 0, 11.35)
	_pose(r, "sit", "right")
	wick.position = Vector3(3.85, 0, 11.42)
	_pose(wick, "sit", "left")
	_close_up(Vector3(3.6, 0.4, 11.3), 18, 17)
	await _lift_curtain()
	await _say("d5_sorry")


## 6. The flat. Ada's last call, then Pike's, then the suitcase.
func _telephone() -> void:
	await _open(FLAT, false)
	_clear_spots()
	var r := room.rook
	var wick := room.wick
	wick.show()
	room.place.wick_chat = "d5_nothing"
	wick.input_override = Vector2.ZERO
	r.position = Vector3(1.0, 0, 0.2)
	r.face_toward(Vector3(-0.3, 0, -3))
	wick.position = Vector3(0.0, 0, 0.5)
	_pose(wick, "sit", "right")
	_air().ambient_light_energy = 1.05
	await _lift_curtain()
	await _say("d6_start")
	var letter := _spot("d6_letter", Vector3(-0.3, 0, -1.6), Vector3(1.3, 1.8, 1.0), Vector3(-0.3, 1.25, -1.5))
	_spot("d6_window", Vector3(0.75, 0, -2.2), Vector3(0.6, 1.8, 0.8), Vector3(0.6, 1.9, -2.5))
	_want(letter)
	var since := 0.0
	while since < 14.0 and ended != "d6_letter":
		await get_tree().physics_frame
		since += _dt() * (0.0 if Game.busy else 1.0)
	while Game.busy:
		await get_tree().physics_frame
	_want(null)
	await _wait(1.0)
	_ringing = true
	await _wait(1.2)
	await _say("d6_sunday")
	await _visit("d6_call", PHONE[0], PHONE[1], PHONE[2])
	_drop("d6_letter")
	_drop("d6_window")
	await _wait(0.6)
	await _drop_curtain()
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
	_air().ambient_light_energy = 0.4
	_air().ambient_light_color = Color("#7F8CC0")
	for side in [0, 1]:
		_prop_box("Slipper%d" % side, SLIPPERS[side], Vector3(0.34, 0.12, 0.17), Color("#E0705F"))
	wick.set_physics_process(false)
	wick.position = Vector3(-2.6, 0.62, -1.05)
	_pose(wick, "sleep")
	_close_up(Vector3(-1.2, 0.6, -0.8), 28, 23)
	await _lift_curtain()
	await _wait(2.4)
	_ringing = true
	await _wait(1.6)
	await _say("d6_night")
	_pose(wick, "alert", "right")
	r.position = Vector3(-1.2, 0, -0.35)
	r.show()
	r.face_toward(Vector3(4, 0, 0))
	_sound("bedding")
	room.rig.release()
	await _visit("d6_pike", PHONE[0], PHONE[1], PHONE[2])
	await _floor()
	await _wait(0.8)
	await _drop_curtain()
	_pack_up()
	await _lift_curtain()
	await _say("d6_saturday")
	await _visit("d6_key", Vector3(-0.3, 0, -1.6), Vector3(1.3, 1.8, 1.0), Vector3(0.05, 1.25, -1.5))
	await _visit("d6_case", Vector3(-2.3, 0, -0.8), Vector3(2.4, 1.8, 0.5), Vector3(-2.2, 1.6, -0.9))
	await _wait(0.5)


const PHONE := [Vector3(3.95, 0, -0.7), Vector3(0.5, 1.8, 1.0), Vector3(3.95, 1.75, -0.7)]
const SLIPPERS := [Vector3(-1.35, 0.07, -0.55), Vector3(-0.2, 0.07, 1.45)]


## Nobody asks the player for anything here. Wick brings one slipper, goes
## back for the other, then leans.
func _floor() -> void:
	Game.busy = true
	var r := room.rook
	var wick := room.wick
	_pose(r, "", "")
	await _wait(0.5)
	r.set_physics_process(false)
	await _slide(r, Vector3(2.75, 0, -1.35), 0.9)
	_sound("bedding")
	_pose(r, "sit", "left")
	_close_up(Vector3(2.0, 0.5, -0.9), 24, 22)
	await _wait(2.6)
	_sound("bedding")
	await _slide(wick, Vector3(-1.75, 0, -0.45), 0.5)
	wick.set_physics_process(true)
	for side in [0, 1]:
		var slipper: MeshInstance3D = props["Slipper%d" % side]
		await _trot(wick, slipper.position + Vector3(0.1, 0, 0.1))
		_pose(wick, "lower", "left")
		await _wait(0.7)
		slipper.reparent(wick)
		slipper.position = Vector3(0.42, 0.42, 0.05)
		await _trot(wick, Vector3(1.75, 0, -0.85 + side * 0.12))
		_pose(wick, "lower", "right")
		await _wait(0.5)
		slipper.reparent(room)
		slipper.position = Vector3(2.0 + side * 0.45, 0.07, -0.72)
		_sound("paw")
		await _wait(0.9 if side == 0 else 1.2)
		if side == 0:
			# Light comes into the window while she's busy.
			_sky(Color("#8C93B8"), 14.0)
			var t := create_tween().set_parallel()
			t.tween_property(_air(), "ambient_light_energy", 0.75, 14.0)
			t.tween_property(room.get_node("Lights/Window"), "light_energy", 2.6, 14.0)
	await _trot(wick, Vector3(2.2, 0, -1.28))
	wick.set_physics_process(false)
	_pose(wick, "chin", "right")
	_close_up(Vector3(2.45, 0.4, -1.1), 22, 14)
	_sound("bedding")
	await _wait(5.5)
	_ringing = true
	await _wait(2.2)
	Game.busy = false
	await _say("d6_found")


func _pack_up() -> void:
	var r := room.rook
	var wick := room.wick
	r.set_physics_process(true)
	_pose(r, "", "")
	r.position = Vector3(0.6, 0, 0.1)
	r.face_toward(Vector3(0, 0, -3))
	wick.position = Vector3(3.1, 0, 0.75)
	_pose(wick, "sit", "left")
	room.rig.release()
	for side in [0, 1]:
		props["Slipper%d" % side].hide()
	(room.get_node("World/Letter") as Node3D).hide()
	_sky(Color("#B9C2CC"), 0.0)
	var day := room.get_node("Lights/Window") as OmniLight3D
	day.light_color = Color("#D5DEE8")
	day.light_energy = 3.2
	_air().ambient_light_color = Color("#A9AFBE")
	_air().ambient_light_energy = 1.1
	_prop_box("Key", Vector3(0.05, 0.86, -1.55), Vector3(0.2, 0.04, 0.07), Color("#D9A84A"))
	_prop_box("Case", Vector3(-2.1, 0.66, -0.85), Vector3(1.15, 0.26, 0.4), Color("#8A4F35"))
	_prop_box("Lid", Vector3(-2.1, 1.0, -1.16), Vector3(1.15, 0.46, 0.06), Color("#8A4F35"))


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
	mem._board()
	mem.land()
	mem.play("years")
	await _wait(0.7)
	_lift_curtain()
	await _say("d7_bus")
	await _drop_curtain()
	Game.state.set_flag("prologue_pending", false)
	Game.state.set_flag("prologue_done")
	Game.state.set_flag("funeral_pending")
	for f in ["draft", "d_tried_sitting", "d_sitting"]:
		Game.state.set_flag(f, false)
	Game.busy = false
	Game.travel("churchyard", Vector3.INF, Vector2.DOWN)
	await get_tree().scene_changed
	_lift_curtain()
	await _wait(0.6)


# ---------------------------------------------------------------- acting

## The script's `@pose draft x` lines land here.
func _on_pose(actor: String, what: String) -> void:
	if actor != "draft":
		return
	var r := room.rook
	var wick := room.wick
	match what:
		"shy":
			_frame(pup, "idle_right_0", true)
			_slide(pup, home + Vector3(-0.25, 0, -0.05), 0.18)
			_pose(r, "reach", "left" if pup.position.x < r.position.x else "right")
		"peek":
			_pose(r, "offer", "left" if pup.position.x < r.position.x else "right")
			_frame(pup, "peek", pup.position.x > r.position.x)
			_slide(pup, home + Vector3(0.1, 0, 0.35), 0.6)
		"ada_looks":
			_frame(ada, "idle_down_0")
		"ada_lifts":
			_frame(ada, "tie", true)
			await _wait(0.5)
			_sound("bedding")
			_frame(ada, "bend", true)
			_slide(pup, ada.position + Vector3(-0.45, 0.55, 0.1), 0.5)
		"ada_leaves":
			pup.hide()
			_frame(ada, "idle_right_0")
			_slide(ada, ada.position + Vector3(4.5, 0, 0), 1.3)
		"into_basket":
			_pose(r, "lift", "left")
			_frame(pup, "held")
			_slide(pup, r.position + Vector3(-0.4, 0.6, 0.1), 0.25)
			await _wait(0.45)
			_sound("bedding")
			_pose(r, "hold", "right")
			await _slide(pup, Vector3(0.9, _px(19), 0.78), 0.6)
			_frame(pup, "idle_down_0")
		"out_again":
			_pose(r, "", "")
			_onto_bed()
		"burrow":
			_sound("bedding")
			_frame(pup, "sleep")
			await _wait(0.5)
			_under_blanket(true)
		"phone":
			_pose(r, "ticket", "left")
			_close_up(Vector3(1.1, 0.75, 0.1), 24, 25)
		"tail":
			_close_up(Vector3(-1.9, 0.65, -0.7), 24, 17)
			await _wait(0.8)
		"ears":
			_under_blanket(false)
			_frame(pup, "peek")
			_close_up(Vector3(-1.9, 0.65, -0.7), 24, 17)
		"falls":
			_frame(pup, "idle_right_0")
			await _slide(pup, Vector3(-1.1, 0.6, -0.4), 0.3)
			_sound("timber")
			_frame(pup, "sleep")
			await _slide(pup, Vector3(-0.8, 0, 0.0), 0.16)
			await _wait(0.5)
			_frame(pup, "idle_right_0")
			_close_up(Vector3(1.1, 0.75, 0.1), 24, 25)
			_scamper(pup, r.position + Vector3(-0.55, 0, 0.1), 0.9)
		"sniff":
			var jean := room.get_node("Npcs/Jean") as Npc
			_close_up(jean.position.lerp(r.position, 0.5) + Vector3(0, 0.3, 0), 22, 19)
			_pose(r, "offer", "left" if wick.position.x < r.position.x else "right")
			_pose(wick, "sniff", "right" if wick.position.x < r.position.x else "left")
		"jean_goes":
			_pose(r, "", "")
			_walk(room.get_node("Npcs/Jean"), Vector3(-17.4, 0, 0.2), 4.4)
		"answer":
			_ringing = false
			tune.stop()
			_sound("timber")
			_pose(r, "ticket" if r._has_frame("pose_ticket") else "reach", "right")
			_close_up(Vector3(2.9, 0.75, -0.5), 24, 23)
		"wick_looks":
			wick.face_toward(r.position)
			_pose(wick, "listen", "right")
		"phone_down":
			_pose(r, "offer", "left")
			wick.position = r.position + Vector3(-0.95, 0, 0.05)
			_pose(wick, "listen", "right")
			await _wait(0.5)
			_sound("whistle")
		"to_the_door":
			_sound("paw")
			_trot(wick, Vector3(3.6, 0, 0.75))
			await _wait(0.9)
			_pose(wick, "paws", "right")
		"on_the_mat":
			_sound("bedding")
			_slide(r, Vector3(2.85, 0, 0.55), 0.35)
			_pose(r, "sit", "right")
		"pen":
			_sound("pen")
		"pick_up":
			_ringing = false
			tune.stop()
			_sound("timber")
		"shut_case":
			_sound("creak")
			props.Lid.position = Vector3(-2.1, 0.82, -0.85)
			props.Lid.rotation_degrees.x = 90
		"low":
			_pose(r, "sit", "right" if r.position.x < room.wick.position.x else "left")
			_close_up(Vector3(4.55, 0.34, 11.0), 2.5, 13)
		"high":
			_pose(r, "", "")
			room.rig.release()
		"advert_gone":
			_want(null)
			props.Dunmore.position = Vector3(5.3, -_px(6), 10.2)
			for id in ["Advert", "AdvertText", "Slipper", "Roof"]:
				(room.get_node("World/" + id) as Node3D).hide()
			r.position = Vector3(6.35, 0, 10.35)
			_pose(r, "crouch", "left")
			_close_up(Vector3(5.7, 0.45, 10.4), 20, 17)
		"feet":
			var paws := wick
			paws.position = Vector3(4.85, 0, 10.95)
			_pose(paws, "sprawl")
			_morning()
		"jean_comes":
			var jean := room.get_node("Npcs/Jean") as Npc
			jean.position = Vector3(-1.5, 0, 12.0)
			jean.show()
			_close_up(Vector3(5.0, 0.5, 10.9), 22, 21)
			_walk(jean, Vector3(3.9, 0, 11.5), 4.2)
		"first_bus":
			_sound("bus")
			var bus := _sprite_prop("Bus", "chapel_bus", Vector3(17, 0, 14.0))
			_close_up(Vector3(4.6, 1.0, 11.4), 22, 30)
			_slide(bus, Vector3(-16, 0, 14.0), 5.0)
		"they_go":
			_drop_curtain()
		"bread":
			_pose(r, "offer", "right")
			_pose(wick, "chin", "left")
		"climbs_up":
			_sound("bedding")
			_pose(r, "sit", "right")
			wick.position = r.position + Vector3(0.62, 0.12, 0.1)
			_pose(wick, "paws", "left")
			_close_up(r.position + Vector3(0.5, 0.45, 0), 18, 14)


func _on_sound(cue: String) -> void:
	if cue in ["ring"]:
		_sound(cue)


func _onto_bed() -> void:
	_frame(pup, "idle_right_0", true)
	await _scamper(pup, Vector3(-1.1, 0, -0.4), 0.8)
	_sound("bedding")
	await _slide(pup, Vector3(-2.3, 0.56, -1.0), 0.3)
	_frame(pup, "idle_down_0")


## Only the end of her tail shows. Crop the frame around her flame.
func _under_blanket(on: bool) -> void:
	pup.region_enabled = on
	if on:
		_frame(pup, "idle_down_0")
		# Only her painted flame and the tip of her tail show.
		pup.region_enabled = true
		pup.region_rect = Rect2(16, 33, 5, 10)
		pup.offset = Vector2(0, 5)
		pup.position = Vector3(-2.6, 0.82, -0.9)
		var glow := OmniLight3D.new()
		glow.name = "TailGlow"
		glow.light_color = Color("#FFB45E")
		glow.light_energy = 0.8
		glow.omni_range = 1.1
		glow.position = Vector3(0, 0.3, 0.3)
		pup.add_child(glow)
	else:
		if pup.has_node("TailGlow"):
			pup.get_node("TailGlow").queue_free()
		pup.shaded = true
		pup.region_enabled = false
		pup.offset = Vector2(0, pup.texture.get_height() * 0.5 - 8)
		pup.material_override = Walker.actor_material(pup.texture, true)
		pup.position = Vector3(-2.2, 0.56, -0.98)


func _morning() -> void:
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	var t := create_tween().set_parallel()
	t.tween_property(sun, "light_color", Color("#FFE2B0"), 6.0)
	t.tween_property(sun, "light_energy", 1.9, 6.0)
	t.tween_property(_air(), "ambient_light_color", Color("#D8D6D2"), 6.0)
	t.tween_property(_air(), "background_color", Color("#E3CDB4"), 6.0)


## Rook sits with their back to her. She comes out while the player leaves
## the controls alone, and stops if they get up.
func _sit_still(spot: Trigger, seat: Vector3, tip: String) -> void:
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
			await _slide(r, seat, 0.2)
			_pose(r, "tap", "right")
			to = r.position + Vector3(0.42, 0, 0.06)
			from = pup.position.lerp(home, 0.0)
			spot.requires_flag = "d_never"
			_want(null)
			_close_up(r.position + Vector3(0.3, 0.3, 0), 27, 19)
			if tip != "":
				_hint(tip)
		await get_tree().physics_frame
		if Game.busy:
			continue
		if sitting and Vector2(r.velocity.x, r.velocity.z).length() > 0.3:
			sitting = false
			spot.requires_flag = ""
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
		# A few steps, then a look, four times over.
		var before := gone
		gone = minf(1.0, gone + _dt() / 7.0)
		var step := floorf(gone * 4.0)
		var along := (step + smoothstep(0.0, 0.45, gone * 4.0 - step)) / 4.0
		pup.position = from.lerp(to, minf(along, 1.0))
		var moving := gone * 4.0 - step < 0.45
		if moving:
			_frame(pup, "idle_right_0", to.x < from.x)
			pup.position.y = absf(sin(gone * 60.0)) * _px(2)
		else:
			_frame(pup, "peek" if int(step) % 2 else "idle_down_0")
		if floorf(before * 4.0) != step:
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
			if Game.busy or (gap.length() > 3.2 and not ahead):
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

func _open(place: String, young: bool, dress := true, pending := false) -> void:
	await _drop_curtain()
	leading = false
	_ringing = false
	star = null
	goal = null
	spots.clear()
	props.clear()
	_shake = 0.0
	rumble.stop()
	ended = ""
	Game.busy = false
	Game.state.set_flag("prologue_pending", pending)
	Game.state.position = Vector3.INF
	Game.state.facing = Vector2.DOWN
	var path := place if place.begins_with("res://") else Game.map_path(place)
	Game.state.map = "bedroom" if place.begins_with("res://") else place
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	_adopt()
	if dress:
		room.wick.hide()
		room.wick.set_physics_process(false)
		if young:
			room.rook.use_frames(YOUNG)
		else:
			room.wick.set_physics_process(true)
		# Tells the dialogue box which Rook to show.
		Game.state.set_flag("prologue_pending", young)
	room.case_ui.process_mode = Node.PROCESS_MODE_DISABLED
	room.rig.global_position = room.rig._goal()


func _adopt() -> void:
	room = get_tree().current_scene as Harbour
	room.dialogue.request_pose.connect(_on_pose)
	room.dialogue.request_sound.connect(_on_sound)
	room.dialogue.closed.connect(func(label): ended = label)


## The goodbye's own stage, without the part that starts it.
func _memory() -> Node:
	var here := get_tree().current_scene as Harbour
	if not here or here.map_id != "churchyard":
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


func _doll(id: String, dir: String, at: Vector3) -> Sprite3D:
	var tex: Texture2D = load(dir + "/idle_down_0.png")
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
	light.light_color = Color("#F8C786")
	light.light_energy = 0.22
	light.omni_range = 1.1
	light.light_specular = 0.0
	light.position = Vector3(-_px(14), _px(20), 0.1)
	s.add_child(light)
	return s


func _frame(who: Sprite3D, frame: String, left := false) -> void:
	var plain := frame.begins_with("idle") or frame.begins_with("walk")
	var tex: Texture2D = load("%s/%s.png" % [who.get_meta("dir"), frame if plain else "pose_" + frame])
	who.texture = tex
	who.flip_h = left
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
	n.position = at
	return n


func _walk(who: Npc, to: Vector3, speed: float) -> void:
	while is_instance_valid(who) and who.position.distance_to(to) > 0.05:
		var d := to - who.position
		who._face(Vector2(d.x, d.z))
		who.position = who.position.move_toward(to, speed * _dt())
		who._animate(_dt(), speed)
		await get_tree().physics_frame
	if is_instance_valid(who):
		who._animate(0.0, 0.0)


func _slide(who: Node3D, to: Vector3, time: float) -> void:
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(who, "position", to, time).set_trans(Tween.TRANS_SINE)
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


func _prop_box(id: String, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var box := MeshInstance3D.new()
	box.mesh = mesh
	var mat := WorldScale.block_material(load("res://art/world/textures/plaster_wall.png"))
	mat.albedo_color = tint
	box.material_override = mat
	room.add_child(box)
	box.position = at
	props[id] = box
	return box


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


## Something to press Z on. `mark` is where the star floats.
func _spot(label: String, at: Vector3, size: Vector3, mark := Vector3.INF, _word := "", kind := "examine") -> Trigger:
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
	t.set_meta("mark", mark)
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
	if not spot or hidden or not (spot.get_meta("mark") as Vector3).is_finite():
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
	star.position = spot.get_meta("mark")


func _say(label: String) -> void:
	while Game.busy:
		await get_tree().process_frame
	await room.play_scene(label)
	await get_tree().physics_frame


func _heard(label: String) -> void:
	while ended != label:
		await get_tree().physics_frame
	while Game.busy:
		await get_tree().physics_frame


func _visit(label: String, at: Vector3, size: Vector3, mark: Vector3, word := "") -> void:
	_want(_spot(label, at, size, mark, word))
	await _heard(label)
	_drop(label)


func _until_sitting(label: String) -> void:
	while not (ended == label and Game.state.has_flag("d_sitting")):
		await get_tree().physics_frame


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
	return get_physics_process_delta_time()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


# ---------------------------------------------------------------- sound

func _sound(cue: String) -> void:
	match cue:
		"whistle":
			tune.stream = _notes([[880.0, 0.32], [740.0, 0.32], [587.0, 0.7]], 0.28, true)
			tune.play()
		"ring":
			tune.stream = _notes([[430.0, 0.35], [0.0, 0.2], [430.0, 0.35], [0.0, 0.9], [430.0, 0.35]], 0.16, false)
			tune.play()
		"pen":
			tune.stream = _scratch()
			tune.play()
		"rumble":
			rumble.stream = _drone()
			rumble.play()
		_:
			room.get_node("HarbourSound").foley.play_cue(cue)


## Stand-in tones until somebody records the real thing.
func _notes(tones: Array, level: float, breathy: bool) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var phase := 0.0
	for tone in tones:
		var n := int(tone[1] * rate)
		for i in n:
			var w := float(i) / n
			var f: float = tone[0] * (1.0 - 0.03 * w if breathy else 1.0)
			phase += TAU * f / rate
			var env := minf(1.0, minf(i, n - i) / 700.0)
			var v := sin(phase) * env
			if breathy:
				v = v * 0.92 + randf_range(-0.08, 0.08) * env
			elif tone[0] > 0.0:
				v = signf(sin(phase)) * 0.5 * env * (0.6 + 0.4 * signf(sin(i * TAU * 22.0 / rate)))
			else:
				v = 0.0
			var s := int(v * level * 32767.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	return _wav(data, rate)


## A nib on paper, in short strokes.
func _scratch() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var last := 0.0
	for i in int(rate * 2.4):
		var t := float(i) / rate
		var stroke := maxf(0.0, sin(t * TAU * 3.1)) * (0.0 if fmod(t, 0.9) > 0.72 else 1.0)
		var n := randf_range(-1.0, 1.0)
		var s := int((n - last) * stroke * 0.09 * 32767.0)
		last = n
		data.append(s & 0xFF)
		data.append((s >> 8) & 0xFF)
	return _wav(data, rate)


func _drone() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var low := 0.0
	for i in rate * 2:
		low = low * 0.97 + randf_range(-1.0, 1.0) * 0.03
		var beat := 0.55 + 0.45 * sin(i * TAU * 2.0 / rate)
		var v := (sin(i * TAU * 55.0 / rate) * 0.4 + low * 2.2) * beat
		var s := int(clampf(v * 0.5, -1.0, 1.0) * 32767.0)
		data.append(s & 0xFF)
		data.append((s >> 8) & 0xFF)
	var w := _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = rate * 2
	return w


func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


# ---------------------------------------------------------------- every tick

func _physics_process(delta: float) -> void:
	_clock += delta
	if _ringing and _clock > _next_ring and room and is_instance_valid(room):
		_next_ring = _clock + 3.4
		_sound("ring")
	if is_instance_valid(star) and star:
		star.modulate.a = 0.55 + 0.45 * sin(_clock * 5.0)
		star.visible = not Game.busy
	if room and is_instance_valid(room):
		var cam := room.rig.get_node("Camera") as Camera3D
		cam.v_offset = sin(_clock * 46.0) * 0.012 * _shake
		if auto:
			_autoplay(delta)
			if fmod(_clock, 20.0) < delta:
				print("  %.0fs part %d rook %s goal %s busy %s open %s ended %s leading %s" % [_clock, part, room.rook.position.snappedf(0.1), goal.trigger_id if is_instance_valid(goal) and goal else "-", Game.busy, room.dialogue.is_open(), ended, leading])
	if stills != "" and _clock - _still_at > 2.5 and shade.modulate.a < 0.1:
		_still_at = _clock
		_photograph()


func _photograph() -> void:
	await RenderingServer.frame_post_draw
	_still_n += 1
	DirAccess.make_dir_recursive_absolute(stills)
	get_viewport().get_texture().get_image().save_png("%s/p%d_%03d.png" % [stills, part, _still_n])


## Number keys jump to a part, so nobody has to replay the whole thing.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key or not key.pressed or key.echo or key.keycode < KEY_1 or key.keycode > KEY_7:
		return
	var next = load("res://tools/draft/draft.gd").new()
	next.name = "Draft%d" % Time.get_ticks_msec()
	next.first = key.keycode - KEY_0
	next.goodbye = goodbye
	Game.busy = false
	get_tree().root.add_child(next)
	queue_free()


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
	if part == 5 and ended == "d5_bench" and not Game.busy and not Game.state.has_flag("d_auto_low"):
		Game.state.set_flag("d_auto_low")
		_auto_stop()
		room.play_scene("d5_low")
		return
	if Game.busy or shade.modulate.a > 0.5 or part == 2:
		return
	if goal and is_instance_valid(goal):
		_go_to(goal)
	elif leading:
		_toward(room.wick.position, 1.4)
	else:
		_auto_stop()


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
	if spot.trigger_id == "d1_table" and r.position.z < 2.25:
		_toward(Vector3(-2.7, 0, 0.3 if r.position.x < -2.95 else 2.5), 0.1)
		return
	_toward(spot.position, 0.1)


func _toward(at: Vector3, stop: float) -> void:
	var d := Vector2(at.x - room.rook.position.x, at.z - room.rook.position.z)
	room.rook.input_override = Vector2.ZERO if d.length() < stop else d.normalized()


var _errand := 0


## The same walk the real prologue's shot list takes.
func _auto_tickets() -> void:
	if Game.busy or shade.modulate.a > 0.5:
		_auto_stop()
		return
	var r := room.rook
	var path := [Vector3(-2.6, 0, 2.35), Vector3(-4.24, 0, 2.35)] if not Game.state.has_flag("packed_ticket") else [Vector3(0, 0, 2.6)]
	if _errand < path.size():
		_toward(path[_errand], 0.2)
		if Vector2(path[_errand].x - r.position.x, path[_errand].z - r.position.z).length() < 0.25:
			_errand += 1
		return
	_auto_stop()
	if not Game.state.has_flag("packed_ticket"):
		r.face_toward(Vector3(-4.5, 0, 1))
		_errand = 0
	else:
		r.face_toward(Vector3(0, 0, 4))
	room.interact()
