class_name LampGlass
extends Sprite3D
## A room lamp's lit glass (the glow over its flame) shows only while the
## lamp's own light is on, so a lamp the story puts out (lights out in the
## flat, the cottage before dawn) stops glowing with it.

@export var light_path: NodePath


func _process(_delta: float) -> void:
	var light := get_node_or_null(light_path) as Light3D
	if light:
		visible = light.is_visible_in_tree()
