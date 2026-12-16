class_name WindowView
extends Node3D
## What a window looks out on: sprites behind the frame, shaded each frame
## from the pane's colour, so the director's hour tints (evening, night,
## dawn, a grey Sunday) carry the view with them as silhouettes.

const SHADE := 0.85

@export var pane_path: NodePath


func _process(_delta: float) -> void:
	var pane := get_node_or_null(pane_path) as MeshInstance3D
	if pane == null or not pane.material_override is StandardMaterial3D:
		return
	var sky := (pane.material_override as StandardMaterial3D).albedo_color
	var shade := Color(sky.r * SHADE, sky.g * SHADE, sky.b * SHADE)
	for child in get_children():
		if child is Sprite3D:
			(child as Sprite3D).modulate = shade
