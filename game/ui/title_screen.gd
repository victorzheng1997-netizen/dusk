extends Control
## Stub until Task 12: starts a new game straight into the harbour.


func _ready() -> void:
	Game.new_game()
	get_tree().change_scene_to_file.call_deferred("res://maps/harbour.tscn")
