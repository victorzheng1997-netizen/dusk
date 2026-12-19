extends Place
## Ada's house, downstairs and up. Wick searches it on the first visit. Friends
## who aren't travelling live here.

var _residents: Residents
var _visiting := ""


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = "wick_home"


func refresh() -> void:
	if room.map_id == "cottage" and not Game.state.has_flag("prologue_pending"):
		if not _residents:
			_residents = Residents.new(room)
		_residents.settle_in()


## Somebody without words of their own still looks up.
func scene_for(label: String) -> String:
	_visiting = Residents.species_at(label)
	if _visiting != "" and not _visiting in ["gull", "tinclaw", "haarmoth", "thistlehop"]:
		return "home_someone"
	return super(label)


func after_dialogue(label: String) -> void:
	if _visiting != "" and label.begins_with(Residents.LABEL):
		_visiting = ""
		room.pause_menu.open_party.call_deferred()


func tune(sound: HarbourSound) -> void:
	sound.indoors = true
	sound.has_clock = room.map_id == "cottage"


func arrive() -> void:
	if room.map_id == "cottage" and Game.state.has_flag("ada_key") and not Game.state.has_flag("homecoming"):
		var visit := CottageHomecoming.new()
		visit.name = "Homecoming"
		room.add_child(visit)
		visit.play()
