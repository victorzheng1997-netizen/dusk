class_name Trigger
extends Marker2D
## A story hotspot on a cell. "examine": face it and press confirm.
## "step": fires when Rook walks onto it. `width` extends it rightwards.

@export var trigger_id := ""
@export var dlg_label := ""
@export_enum("examine", "step") var kind := "examine"
@export var requires_flag := ""
@export var hidden_if_flag := ""
@export var required_for_slice := false
@export var width := 1


func cells() -> Array[Vector2i]:
	var base := Vector2i((position / 16.0).floor())
	var out: Array[Vector2i] = []
	for i in maxi(width, 1):
		out.append(base + Vector2i(i, 0))
	return out


func is_active(state: GameStateData) -> bool:
	if requires_flag != "" and not state.has_flag(requires_flag):
		return false
	return hidden_if_flag == "" or not state.has_flag(hidden_if_flag)
