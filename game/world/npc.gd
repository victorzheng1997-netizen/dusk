class_name Npc
extends Walker
## A person or creature standing in the harbour that can be talked to.
## Stands still; turns to face whoever talks to it. A non-zero block_size
## adds a solid box at its feet (the lad shutting the east quay).

@export var dlg_label := ""
@export var hidden_if_flag := ""
@export var start_facing := "down"
@export var block_size := Vector3.ZERO
## Sprite scale for stand-ins from the 2D build only; final art is 1.0.
@export var placeholder_scale := 1.0


func _ready() -> void:
	player_controlled = false
	super._ready()
	_sprite.pixel_size *= placeholder_scale
	facing = start_facing
	facing_vec = DIRS.get(start_facing, Vector2(0, 1))
	_animate(0.0, 0.0)
	# NPCs never walk; their bodies only block.
	set_physics_process(false)


func is_present(state: GameStateData) -> bool:
	return hidden_if_flag == "" or not state.has_flag(hidden_if_flag)


## Shows or hides the NPC together with everything that makes it solid.
func set_present(on: bool) -> void:
	visible = on
	for c in find_children("*", "CollisionShape3D", true, false):
		c.disabled = not on
