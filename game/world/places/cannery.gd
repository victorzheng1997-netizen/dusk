extends Place
## The cannery yard, guarded by Pike and Drownbell, and Coyle's office.


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_works"


func tune(sound: HarbourSound) -> void:
	sound.works = true
	sound.indoors = room.map_id == "office"


func refresh() -> void:
	if room.map_id != "cannery":
		return
	room.get_node("World/Latch").visible = not Game.state.has_flag("pike_won")
	room.get_node("World/Sleeper").visible = Game.state.has_flag("ring_won")
	room.get_node("World/Pulley").material_override.set_shader_parameter("amp_px", 0.0 if Game.state.has_flag("bell_tied") else 4.0)


func after_dialogue(label: String) -> void:
	if label == "yard_rest" and Game.state.has_flag("yard_rest_pending"):
		Game.state.set_flag("yard_rest_pending", false)
		for c in Game.state.party:
			c.heal_full()


## Solving the pair away from the book leaves the reveal at the desk.
func deduction_for(label: String) -> String:
	if label == "deduce_d_payoff" and room.map_id == "office" \
			and room.rook.position.distance_to(room.get_node("World/Ledger").position) <= 2.45:
		return "last_page"
	return label


func before_battle(_battle_id: String) -> void:
	room.acting.finish()


func after_battle(battle_id: String, _result: String) -> void:
	room.acting.begin(battle_id)
