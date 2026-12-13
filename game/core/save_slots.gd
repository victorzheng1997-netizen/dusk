class_name SaveSlots
extends RefCounted
## The saved games side by side: where they are, which was played last and
## how far each has got. Only reads. Game.save_path is the one being played.

const PLACES := {
	"cottage": "Ada's cottage", "bedroom": "Rook's old room",
	"laundry_row": "Laundry Row", "city_walk": "The city",
	"city_flat": "The flat", "last_bus": "The last bus",
	"churchyard": "Churchyard", "chapel": "Chapel", "harbour": "Greyhallow quay",
	"inn": "The Drowned Lantern", "inn_room": "Room Three", "marsh": "Salt marsh",
	"cannery": "Coyle's cannery", "office": "Weigh office",
}
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## A save of its own (the preview slot, a rehearsal) has no neighbours.
static func paths() -> Array[String]:
	if Game.save_path in Game.slots:
		return Game.slots
	return [Game.save_path]


## The game to continue, or "" if there is none.
static func latest() -> String:
	var best := ""
	var when := -1
	for path in paths():
		if FileAccess.file_exists(path) and SaveSystem.load_state(path):
			var at := FileAccess.get_modified_time(path)
			if at > when:
				best = path
				when = at
	return best


## {empty, broken, place, part, when} for the title's list.
static func describe(path: String) -> Dictionary:
	var out := {"empty": not FileAccess.file_exists(path), "broken": false, "place": "Empty", "part": "", "when": ""}
	if out.empty:
		return out
	out.when = _when(FileAccess.get_modified_time(path))
	var s := SaveSystem.load_state(path)
	if s == null:
		out.broken = true
		out.place = "Can't be opened"
		return out
	out.place = PLACES.get(s.map, PLACES.harbour)
	out.part = "Chapter 1"
	if s.has_flag("prologue_pending"):
		out.part = "Prologue"
	elif s.has_flag("chapter1_complete"):
		out.part = "Chapter 1 finished"
	return out


static func _when(unix: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d %s, %02d:%02d" % [t.day, MONTHS[t.month - 1], t.hour, t.minute]


## Saves, and the notes they leave when replaced, that show the player has
## been through the whole prologue. The game being played isn't one.
static func finished() -> Array[String]:
	var out: Array[String] = []
	for path in paths():
		if path != Game.save_path:
			var s := SaveSystem.load_state(path)
			if s and s.has_flag("prologue_done") and s.has_flag("heard_pike"):
				out.append(path)
		if FileAccess.file_exists(path + ".finished"):
			out.append(path + ".finished")
	return out
