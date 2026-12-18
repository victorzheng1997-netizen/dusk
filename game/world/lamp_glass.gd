class_name LampGlass
extends Sprite3D
## A room lamp's lit glass (the glow over its flame) shows only while the
## lamp's own light is on, so a lamp the story puts out (lights out in the
## flat, the cottage before dawn) stops glowing with it.

@export var light_path: NodePath

var _light: Light3D


func _ready() -> void:
	_light = get_node_or_null(light_path) as Light3D


func _process(_delta: float) -> void:
	if _light == null:
		_light = get_node_or_null(light_path) as Light3D
	if _light:
		var on := _light.is_visible_in_tree()
		if visible != on:
			visible = on
