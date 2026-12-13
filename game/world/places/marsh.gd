extends Place
## The salt marsh: two wild creatures and Ferris's gate.


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_reeds"


func tune(sound: HarbourSound) -> void:
	sound.marsh = true


func arrive() -> void:
	if not Game.state.has_flag("marsh_arrived"):
		room.play_scene("marsh_arrival")


func refresh() -> void:
	room.get_node("World/Chain").visible = not Game.state.has_flag("gate_open")


func before_battle(_battle_id: String) -> void:
	room.acting.finish()


func after_battle(battle_id: String, result: String) -> void:
	if result == "won" and battle_id.begins_with("wild_"):
		# A beaten wild animal returns on the next visit. No permanent
		# gate closes on a player who accidentally knocks one out.
		var animal := room.find_npc(battle_id)
		if animal:
			animal.set_meta("resting", true)
			animal.set_present(false)
	if battle_id == "marsh_gate":
		room.acting.begin("ferris")
