extends Place
## Ada's house, downstairs and up. Wick searches it on the first visit.


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_home"


func tune(sound: HarbourSound) -> void:
	sound.indoors = true
	sound.has_clock = room.map_id == "cottage"


func arrive() -> void:
	if room.map_id == "cottage" and Game.state.has_flag("ada_key") and not Game.state.has_flag("homecoming"):
		var visit := CottageHomecoming.new()
		visit.name = "Homecoming"
		room.add_child(visit)
		visit.play()
