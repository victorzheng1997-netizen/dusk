extends "res://world/ward_motion.gd"
## Chapter 7 crew ending: the people, the little one, the blanket and the two
## carriers in the net loft. Visual only. Local space matches cost_loft.gd:
## floor y = 0, camera from +Z, back wall at z -2.4.

const WOMAN := "crew_member"
const PUP := "litter_0"
const WOMAN_AT := Vector3(-0.95, 0.0, -0.12)
## Where the little one lies down, across the woman's foot.
const FOOT := Vector3(-1.04, 0.0, 0.52)
## The blanket's left edge (under the woman's knees) and its full width.
const BLANKET_EDGE := Vector3(-1.58, 0.0, 0.04)
const BLANKET_SIZE := Vector3(2.02, 0.04, 1.36)
const CARRIER_A := Vector3(1.2, 0.0, -0.78)
const CARRIER_B := Vector3(2.3, 0.0, -1.0)
## Just inside carrier A's open door (doors face the blanket).
const DOOR_A := Vector3(0.66, 0.0, -0.62)
const KIT_A := Vector3(1.95, 0.0, -0.22)
const KIT_B := Vector3(3.0, 0.0, -0.45)
const WICK_AT := Vector3(0.12, 0.0, 0.18)
const WICK_BACK := Vector3(-0.35, 0.0, 0.62)
const WICK_CHIN := Vector3(1.26, 0.0, -0.06)

var blanket: Node3D
var _carriers := {}


func build_loft() -> void:
	settle()
	_clear()
	_walk_mode = false
	_elapsed = 0.0
	_spawn_actor("rook", Vector3(-2.15, 0.0, -0.6), false)
	_spawn_actor(WOMAN, WOMAN_AT, false)
	_spawn_actor("kit", KIT_B, true)
	_spawn_actor("wick", WICK_AT, false)
	_spawn_actor(PUP, DOOR_A, true)
	actors[PUP].visible = false
	actors[PUP].get_node("Shadow").scale = Vector3(0.55, 1, 0.55)
	_build_blanket()
	_carriers["a"] = _prop("CarrierA", "travel_carrier", CARRIER_A)
	_carriers["b"] = _prop("CarrierB", "travel_carrier", CARRIER_B)
	for k in _carriers:
		_carriers[k].flip_h = true
	_prop("WaterBowl", "enamel_bowl", Vector3(2.62, 0.0, 0.44))
	_set_frame(WOMAN, "idle_right_0", false)
	_set_frame("kit", "pose_unlock", true)
	_set_frame("wick", "pose_sit", false)
	_wick_idle = "sit"
	_wick_flip = false
	set_process(true)


## Opening beat: the blanket goes down, Kit opens the far carrier, shuffles
## along and opens the near one.
func open_scene() -> void:
	var cloth := _new_tween()
	cloth.tween_interval(0.35)
	cloth.tween_property(blanket, "scale:x", 1.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	cloth.tween_callback(_set_frame.bind(WOMAN, "pose_kneel", false))
	_catch("b", 0.5)
	var kit := _new_tween()
	kit.tween_interval(1.15)
	kit.tween_callback(_set_frame.bind("kit", "pose_stride_0", true))
	kit.tween_property(actors.kit, "position", KIT_A, 0.75).set_trans(Tween.TRANS_SINE)
	kit.tween_callback(_set_frame.bind("kit", "pose_unlock", true))
	_catch("a", 2.15)


func cue(id: String) -> void:
	if actors.is_empty():
		return
	settle()
	match id:
		"nose":
			_cue_nose()
		"foot":
			_cue_foot()
		"chin":
			_cue_chin()


# Each cue starts from the end of the one before, so a skip lands the same.
func _arrive_open() -> void:
	blanket.scale.x = 1.0
	_set_frame(WOMAN, "pose_kneel", false)
	actors.kit.position = KIT_A
	_set_frame("kit", "pose_unlock", true)


func _cue_nose() -> void:
	_arrive_open()
	var pup: Node3D = actors[PUP]
	pup.position = DOOR_A
	pup.visible = true
	_set_frame(PUP, "pose_peek", true)
	var out := _new_tween()
	out.tween_property(pup, "position", DOOR_A + Vector3(-0.18, 0, 0.1), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Wick lowers and gives it room, still facing it.
	_wick_idle = ""
	_set_frame("wick", "pose_lower", false)
	var back := _new_tween()
	back.tween_interval(0.25)
	back.tween_property(actors.wick, "position", WICK_BACK, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_callback(_set_frame.bind("wick", "pose_sit", false))
	back.tween_callback(_resume_sit)


func _cue_foot() -> void:
	_arrive_open()
	actors.wick.position = WICK_BACK
	# Let the pup pass behind Wick, then clear the blanket for its turns.
	var aside := _new_tween()
	aside.tween_property(actors.wick, "position", Vector3(0.03, 0, 0.82), 0.65).set_trans(Tween.TRANS_SINE)
	var pup: Node3D = actors[PUP]
	pup.visible = true
	pup.position = DOOR_A + Vector3(-0.18, 0, 0.1)
	var middle := Vector3(-0.45, 0.0, 0.05)
	_step_walk(PUP, middle, 1.0, true, "idle_right_0", true, 0.0, "wood", -6.0, false)
	# Turns twice on the spot, then lies down on the woman's foot.
	var turn := _new_tween()
	turn.tween_interval(1.15)
	for i in 2:
		for step in [["idle_down_0", false], ["idle_right_0", false], ["idle_down_0", true], ["idle_right_0", true]]:
			turn.tween_callback(_set_frame.bind(PUP, step[0], step[1]))
			turn.tween_property(_sprites[PUP], "position:y", FOOT_Y + 0.025, 0.1)
			turn.tween_property(_sprites[PUP], "position:y", FOOT_Y, 0.1)
	turn.tween_callback(_set_frame.bind(PUP, "idle_right_0", true))
	turn.tween_property(pup, "position", FOOT, 0.7).set_trans(Tween.TRANS_SINE)
	turn.tween_callback(_set_frame.bind(PUP, "pose_sleep", true))
	_resume_sit()


func _cue_chin() -> void:
	_arrive_open()
	var pup: Node3D = actors[PUP]
	pup.visible = true
	pup.position = FOOT
	_set_frame(PUP, "pose_sleep", true)
	_wick_idle = ""
	_walk_actor("wick", WICK_CHIN, 1.0, "pose_lower", false, 0.35, -4.0)
	var chin := _new_tween()
	chin.tween_interval(0.4)
	chin.tween_callback(_set_frame.bind("kit", "pose_hesitate", true))
	chin.tween_interval(1.1)
	chin.tween_callback(_set_frame.bind("wick", "pose_chin", false))


func _resume_sit() -> void:
	_wick_idle = "sit"
	_elapsed = 0.0


## A carrier catch springs: the box gives a small jolt.
func _catch(which: String, delay: float) -> void:
	var box: Sprite3D = _carriers[which]
	var home := box.position
	var t := _new_tween()
	t.tween_interval(delay)
	t.tween_property(box, "position:x", home.x + 0.03, 0.06)
	t.tween_property(box, "position:x", home.x, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A wool blanket from home: faded green with cream stripes near each end. It
## unrolls to the right from under the woman's knees (scale.x 0.08 to 1).
func _build_blanket() -> void:
	blanket = Node3D.new()
	blanket.name = "Blanket"
	blanket.position = BLANKET_EDGE
	add_child(blanket)
	var tex: Texture2D = _tex("textures/plaster_wall")
	var w := BLANKET_SIZE.x
	_cloth(tex, Vector3(w / 2.0, 0.022, 0), BLANKET_SIZE, "5f7880")
	for x in [0.16, 0.26, w - 0.26, w - 0.16]:
		_cloth(tex, Vector3(x, 0.045, 0), Vector3(0.07, 0.004, BLANKET_SIZE.z - 0.02), "f5d4ac")
	_cloth(tex, Vector3(w / 2.0, 0.045, 0), Vector3(w - 0.7, 0.004, 0.04), "9a8968")
	blanket.scale.x = 0.08


func _cloth(tex: Texture2D, at: Vector3, size: Vector3, tint: String) -> void:
	var mat := WorldScale.block_material(tex)
	mat.albedo_color = Color(tint)
	mat.emission_enabled = true
	mat.emission = Color(tint) * 0.48
	var mesh := BoxMesh.new()
	mesh.size = size
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = at
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blanket.add_child(piece)


func _clear() -> void:
	super._clear()
	blanket = null
	_carriers.clear()
