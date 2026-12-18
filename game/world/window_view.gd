class_name WindowView
extends Node3D
## What a window looks out on: sprites behind the frame, shaded each frame
## from the pane's colour, so the director's hour tints (evening, night,
## dawn, a grey Sunday) carry the view with them as silhouettes.

const SHADE := 0.85

@export var pane_path: NodePath

var _pane: MeshInstance3D
var _last_sky := Color(-1.0, -1.0, -1.0, -1.0)


func _ready() -> void:
	_pane = get_node_or_null(pane_path) as MeshInstance3D


func _process(_delta: float) -> void:
	if _pane == null:
		_pane = get_node_or_null(pane_path) as MeshInstance3D
	if _pane == null or not _pane.material_override is StandardMaterial3D:
		return
	var sky := (_pane.material_override as StandardMaterial3D).albedo_color
	if sky == _last_sky:
		return
	_last_sky = sky
	var shade := Color(sky.r * SHADE, sky.g * SHADE, sky.b * SHADE)
	for child in get_children():
		if child is Sprite3D:
			if child.name == &"Moon":
				# The night sky turns blue, then grey as Wick fetches the slippers.
				var light := 1.0 - smoothstep(0.15, 0.58, sky.g)
				child.visible = light > 0.0
				child.modulate = sky.lerp(Color.WHITE, light)
			else:
				child.modulate = shade
