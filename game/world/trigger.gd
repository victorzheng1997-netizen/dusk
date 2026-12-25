class_name Trigger
extends Area3D
## A story hotspot: a box on the ground. "examine": face it and press
## confirm. "step": fires when Rook walks into it.

@export var trigger_id := ""
@export var dlg_label := ""
@export_enum("examine", "step") var kind := "examine"
@export var requires_flag := ""
@export var hidden_if_flag := ""
@export var required_for_slice := false
@export var size := Vector3.ONE

## Optional cues for props placed while the scene is running.
var action_text := ""
var prompt_point := Vector3.INF


static func make(label: String, at: Vector3, size: Vector3) -> Trigger:
	var t := Trigger.new()
	t.name = label.to_pascal_case()
	t.trigger_id = label
	t.dlg_label = label
	t.size = size
	t.position = at + Vector3(0, size.y / 2.0, 0)
	t.collision_layer = 0
	t.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.name = "Shape"
	t.add_child(shape)
	return t


func is_active(state: GameStateData) -> bool:
	if requires_flag != "" and not state.has_flag(requires_flag):
		return false
	return hidden_if_flag == "" or not state.has_flag(hidden_if_flag)


## Ground distance (x and z) from p to the box; 0 inside it.
func distance_to_point(p: Vector3) -> float:
	# The washhouse passage is within reach through the office wall.
	if dlg_label == "kennel_kettle" and p.x < 2.85:
		return INF
	var local := to_local(p)
	var half := size / 2.0
	var dx := maxf(absf(local.x) - half.x, 0.0)
	var dz := maxf(absf(local.z) - half.z, 0.0)
	return Vector2(dx, dz).length()
