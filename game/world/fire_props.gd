extends Node3D
## Brief, held props. Use the same tracks as the walkers so Confirm lands
## both the object and the hand before the next line.

const OPEN := preload("res://art/world/props/case_open.png")
const HALF := preload("res://art/world/props/case_half.png")
const SHUT := preload("res://art/world/props/case_shut.png")
const BOWL := preload("res://art/world/props/wick_dish.png")
const FILE := preload("res://art/world/props/cottage_note.png")
const PENCIL := preload("res://art/world/props/kit_pencil.png")

@onready var acting: HarbourActing = get_parent()
@onready var room: Harbour = acting.get_parent()
var will_page: Sprite3D
var bag: Sprite3D
var dish: Sprite3D
var pencil: Sprite3D
var kit: Walker
var receiver: Sprite3D
var cradle: Transform3D
var receiver_offset: Vector2
var receiver_billboard: int


func restore_receiver() -> void:
	if is_instance_valid(receiver):
		if receiver.get_parent() == self:
			receiver.hide()
			receiver.queue_free()
			receiver = null
			return
		receiver.transform = cradle
		receiver.offset = receiver_offset
		receiver.billboard = receiver_billboard
		receiver.reset_physics_interpolation()
		receiver = null


func _prop(tex: Texture2D, at: Vector3) -> Sprite3D:
	var item := WorldScale.sprite(tex)
	item.layers = 1 | Walker.CHAR_LAYER
	item.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	item.global_position = at
	item.reset_physics_interpolation()
	return item


func play(cue: String) -> void:
	var rook := room.rook
	var wick := room.wick
	var side := 1.0 if rook.pose_facing == "right" else -1.0
	match cue:
		"unpack":
			bag = _prop(OPEN, rook.position.lerp(wick.position, 0.5) + Vector3(0, -0.11, 0.13))
			dish = _prop(BOWL, wick.position + Vector3(-side * 0.48, 0.02, 0.26))
			acting._frames(acting._track(wick), wick, ["sniff", "lower"], 0.13)
		"pack":
			var rim := bag.position + Vector3(0, 0.66, 0.12)
			acting._hold(wick, "listen")
			var t := acting._track(rook)
			t.tween_callback(rook.set_pose.bind("bend"))
			t.tween_property(dish, "position", wick.position + Vector3(-side * 0.54, 0.66, 0.16), 0.16)
			t.tween_property(dish, "position", rim, 0.14)
			t.tween_property(dish, "position:y", bag.position.y + 0.32, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_callback(wick.set_pose.bind("lower"))
			t.tween_callback(rook.set_pose.bind("lower"))
			t.tween_interval(0.14)
			t.tween_callback(dish.hide)
			t.tween_callback(bag.set_texture.bind(HALF))
			t.tween_interval(0.16)
			t.tween_callback(bag.set_texture.bind(SHUT))
			t.tween_callback(rook.set_pose.bind("ready"))
			t.tween_callback(wick.set_pose.bind("sit"))
			var papers := _prop(FILE, rook.position + Vector3(side * 0.18, 0.61, 0.15))
			papers.rotation.z = -side * 0.24
			papers.hide()
			t.tween_callback(papers.show)
		"will":
			var reader := room.find_npc("paper_kit")
			if reader:
				will_page = _prop(FILE, reader.position + Vector3(-0.66, 0.91, 0.04))
				will_page.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				will_page.rotation.x = -0.6
		"file_away":
			if will_page:
				will_page.hide()
		"kit_phone", "rook_phone", "pike_phone":
			kit = room.find_npc("paper_kit")
			if cue == "kit_phone" and not kit:
				kit = preload("res://world/cost_stage.gd")._find_frames(room, "kit")
			var on_call := rook if cue == "rook_phone" else kit
			if cue == "pike_phone":
				on_call = room.find_npc("cost_pike")
			if not on_call:
				return
			side = 1.0 if on_call.facing == "right" else -1.0
			if on_call == rook:
				acting._hold(rook, "phone")
			if not receiver:
				receiver = room.get_node_or_null("World/PaperScenery/DeskReceiver")
				if not receiver:
					receiver = _prop(preload("res://art/world/props/flat_handset.png"), on_call.position)
				cradle = receiver.transform
				receiver_offset = receiver.offset
				receiver_billboard = receiver.billboard
			receiver.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			receiver.offset = Vector2.ZERO
			var grip := Vector3(0.02 * side, 1.28, 0.13) if on_call == rook else Vector3(0.12 * side, 1.2, 0.16)
			receiver.position = on_call.position + grip
			receiver.rotation.z = deg_to_rad(-62 * side if on_call == rook else 62 * side)
			receiver.reset_physics_interpolation()
		"hang":
			restore_receiver()
			acting._hold(rook, "")
		"pencil":
			kit = room.find_npc("paper_kit")
			acting._hold(rook, "ready")
			pencil = _prop(PENCIL, rook.position + Vector3(-side * 0.08, 0.61, 0.14))
			pencil.rotation.z = side * 0.78
			pencil.flip_h = side < 0
		"ask":
			acting._hold(kit, "take")
		"pass":
			acting._hold(rook, "reach")
			var t := acting._track(rook)
			pencil.position = rook.position + Vector3(side * 0.46, 0.83, 0.14)
			pencil.rotation.z = side * 0.24
			t.tween_property(pencil, "position", kit.position + Vector3(-side * 0.54, 1.03, 0.15), 0.34).set_trans(Tween.TRANS_SINE)
			t.tween_callback(rook.set_pose.bind(""))
			t.tween_property(pencil, "position", Vector3(6.68, 0.86, -2.34), 0.21)
			t.parallel().tween_property(pencil, "rotation:z", 0.0, 0.21)
			t.tween_callback(kit.set_pose.bind(""))


func put_away() -> void:
	if bag:
		hide()
		acting._hold(room.wick, "")
		acting._hold(room.rook, "")
