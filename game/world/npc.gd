class_name Npc
extends Actor
## A person or creature on the map that can be talked to.

@export var dlg_label := ""
@export var blocks := true
@export var hidden_if_flag := ""
@export var start_facing := Vector2i.DOWN


func _ready() -> void:
	cell = Vector2i(floori(position.x / TILE), floori((position.y - 1.0) / TILE))
	super._ready()
	facing = start_facing


func is_present(state: GameStateData) -> bool:
	return hidden_if_flag == "" or not state.has_flag(hidden_if_flag)
