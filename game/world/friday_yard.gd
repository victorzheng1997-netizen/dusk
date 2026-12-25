extends Node3D
## Temporary cast for the visit. The walking map stays unchanged after the car leaves.

const DOG := "res://art/world/chars/lurcher/"
const Knew := preload("res://world/knew_stage.gd")
const FOSTER := "res://art/world/chars/foster/"
var dog: Sprite3D
var woman: Sprite3D


func _sprite(path: String, at: Vector3) -> Sprite3D:
	var actor := WorldScale.sprite(load(path + ".png"))
	actor.offset.y -= 8
	actor.layers = 1 | Walker.CHAR_LAYER
	actor.position = at
	add_child(actor)
	var shadow := WorldScale.contact_shadow()
	shadow.top_level = true
	actor.add_child(shadow)
	if path.ends_with("foster_car"):
		shadow.scale = Vector3(3.2,1,1.6)
	shadow.position = Vector3(at.x,0.024,at.z)
	return actor


func _process(_delta: float) -> void:
	for actor in [dog, woman]:
		if is_instance_valid(actor):
			actor.get_node("Shadow").position = Vector3(actor.position.x,0.024,actor.position.z)


func play(room: Harbour, cue: String) -> void:
	var a := room.acting
	a.land_beat()
	var kit := room.find_npc("paper_kit")
	match cue:
		"yard":
			_sprite("res://art/world/props/foster_car", Vector3(-5.35, 0, 0.32))
			dog = _sprite(DOG + "idle_right_0", Vector3(-3.98, 0.59, 0.42))
			woman = _sprite(FOSTER + "idle_right_0", Vector3(-4.83, 0, 0.65))
			_place(a, room.rook, Vector3(0.65, 0, 0.72), "left")
			_place(a, kit, Vector3(-0.62, 0, 0.56), "left")
			_place(a, room.wick, Vector3(1.17, 0, 1.04), "left")
			room.wick.input_override = Vector2.ZERO
			a._framed = true
			room.rig.cut_story(Vector3(-2.68, 0.17, 0.5), 29, 18)
		"steps":
			room.rig.cut_story(Vector3(-3.23, 0.22, 0.52), 31, 12)
			var t := a._track(kit)
			for i in 6:
				t.tween_callback(dog.set_texture.bind(load(DOG + "walk_right_%d.png" % (i % 2))))
				var at := Vector3(-3.98 + (i + 1) * 0.31, maxf(0, 0.59 - (i + 1) * 0.155), 0.48)
				t.tween_property(dog, "position", at, 0.17)
			t.tween_callback(dog.set_texture.bind(load(DOG + "pose_turn.png")))
		"wait":
			Knew.walk_prop(a._track(kit), woman, woman, "foster", Vector3(-2.87, 0, 0.65), 1.2)
		"lead":
			room.rig.cut_story(Vector3(-1.1, 0.18, 0.5), 29, 16)
			woman.position = Vector3(-1.84, 0, 0.56)
			woman.texture = load(FOSTER + "pose_lead.png")
			dog.position = Vector3(-2.82, 0, 0.88)
			dog.texture = load(DOG + "idle_right_0.png")
			a._hold(kit, "take")
		"office":
			hide()
			queue_free()
			_place(a, room.rook, Vector3(6.54, 0, -1.43), "right")
			_place(a, kit, Vector3(7.78, 0, -1.5), "left")
			_place(a, room.wick, Vector3(5.27, 0, -1.23), "right")
			a._hold(room.wick, "sit")
			room.rig.cut_story(Vector3(6.38, 0.26, -1.48), 27, 13)


func _place(a: HarbourActing, actor: Walker, at: Vector3, direction: String) -> void:
	actor.position = at
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	a._face(actor, direction)
