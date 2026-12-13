extends Place
## Full for the funeral, quiet afterwards.


func tune(sound: HarbourSound) -> void:
	sound.indoors = true


func is_here(_npc: Npc) -> bool:
	return room.congregation


func arrive() -> void:
	if room.congregation:
		room.play_scene("eulogy")


func scene_for(label: String) -> String:
	return "keeper_pew" if label == "keeper_yard" else super(label)
