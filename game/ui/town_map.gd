extends Control
## Greyhallow's walking routes. Each entry connects to its parent towards
## the quay. The last two fields are the door in and the door back out.

const Book := preload("res://ui/journal.gd")
const Pages := preload("res://case/case_pages.gd")
const Style := preload("res://ui/menu_style.gd")
const NextStep := preload("res://core/next_step.gd")
const SEA := Color("#29605D")
const ARROW := preload("res://art/ui/turn_arrow.png")
const PLACES := {
	"chapel": ["Chapel", Vector2(160, 78), "churchyard", "chapel_door", "chapel_out"],
	"churchyard": ["Churchyard", Vector2(160, 124), "harbour", "hill_road", "quay_road"],
	"harbour": ["Quay", Vector2(160, 170), "", "", ""],
	"west_road": ["West Road", Vector2(70, 216), "harbour", "west_sign", "west_quay"],
	"practice": ["Practice", Vector2(70, 262), "west_road", "practice_door", "practice_out"],
	"records": ["Records", Vector2(70, 170), "harbour", "town_road", "records_out"],
	"inn": ["Lantern", Vector2(70, 124), "harbour", "inn_door", "inn_out"],
	"inn_room": ["Room Three", Vector2(70, 78), "inn", "inn_up", "inn_down"],
	"cottage": ["Cottage", Vector2(160, 216), "harbour", "ada_door", "go_out"],
	"bedroom": ["Old room", Vector2(160, 262), "cottage", "go_up", "go_down"],
	"kit_home": ["Kit's house", Vector2(247, 124), "harbour", "kit_door", "kit_out"],
	"kennels": ["Kennels", Vector2(247, 216), "harbour", "kennel_drive", "kennels_out"],
	"marsh": ["Salt marsh", Vector2(338, 170), "harbour", "marsh_path", "marsh_out"],
	"cannery": ["Cannery", Vector2(338, 216), "marsh", "works_path", "works_out"],
	"office": ["Office", Vector2(338, 262), "cannery", "office_door", "office_out"],
	"marsh_road": ["Marsh Road", Vector2(338, 124), "marsh", "marsh_road", "road_marsh"],
	"marsh_pen": ["Holding pen", Vector2(338, 78), "marsh_road", "pen_path", "pen_out"],
	"feed_room": ["Feed room", Vector2(247, 78), "marsh_pen", "feed_door", "feed_out"],
}

# Directions for places reached before a case note is available.
const DIRECTIONS := {
	"harbour": "The steps lead up to the churchyard. The pier runs out into the harbour.",
	"churchyard": "At the top of the hill above the quay.",
	"inn": "West of the steps on the quay.",
	"cottage": "East of the steps on the quay.",
	"marsh": "Take the east road off the quay.",
	"cannery": "Across the boards at the far end of the marsh.",
	"west_road": "Take the signpost at the west end of the quay, below the town road.",
	"practice": "Through the door beside the clock on West Road.",
	"records": "Take the town road at the west end of the quay.",
	"kennels": "The gate is beside Ada’s cottage.",
	"kit_home": "On the top terrace above the quay.",
	"marsh_road": "Take the road at the top of the marsh.",
	"marsh_pen": "Follow the footpath off Marsh Road.",
	"feed_room": "Through the door at the holding pen.",
}

var places: Array = []
var selected := ""
var notes := {}
## What to do at each place the story goes next. Empty when that option is off.
var stops := {}
var keys: Label


func available() -> bool:
	return Game.state.map in PLACES and not Game.state.has_flag("prologue_pending")


func open(prompt: Label) -> void:
	keys = prompt
	var s := Game.state
	notes.clear()
	for note in Pages.places(s):
		notes[note.id] = note.text
	stops.clear()
	for stop in NextStep.stops(s) if Game.options.next_stop else []:
		if stop.map in PLACES:
			stops[stop.map] = (stops.get(stop.map, "") + " " + stop.goal).strip_edges()
	var known := {}
	for id in PLACES:
		if id == s.map or id in stops or id in notes or id in s.visited:
			for stop in _branch(id):
				known[stop] = true
	places = PLACES.keys().filter(func(id): return id in known)
	selected = s.map_pin if s.map_pin in places else stops.keys()[0] if stops else s.map
	show()
	Book.rustle(self)
	_refresh()


func _branch(id: String) -> Array:
	var result := []
	while id != "":
		result.append(id)
		id = PLACES[id][2]
	return result


func route(origin: String, destination: String) -> Array:
	var a := _branch(origin)
	var b := _branch(destination)
	while a.size() > 1 and b.size() > 1 and a[-2] == b[-2]:
		a.pop_back()
		b.pop_back()
	b.pop_back()
	b.reverse()
	return a + b


func _open_path(path: Array) -> bool:
	for i in range(1, path.size()):
		var inward: bool = PLACES[path[i]][2] == path[i - 1]
		var door: String = PLACES[path[i]][3] if inward else PLACES[path[i - 1]][4]
		if door in ["town_road", "kennel_drive", "kit_door", "marsh_road"] and not Game.state.has_flag("paper_morning"):
			return false
		if not MapPassage.available(door):
			return false
	return true


func navigate() -> void:
	var step := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if step:
		selected = places[posmod(places.find(selected) + step, places.size())]
		Controls.click("move")
	elif Input.is_action_just_pressed("confirm"):
		Game.state.map_pin = "" if selected == Game.state.map_pin else selected
		Controls.click("choose")
	else:
		return
	_refresh()


func _refresh() -> void:
	for child in get_children():
		if child is Control or child is Line2D:
			child.free()
	var book := Book.new(self)
	book.spread(12, 8, 616, 296, 391, 275)
	Style.print_type(book.text("Greyhallow", 36, 23, 180, 24, Book.WINE), 24, "Baskerville")
	var here := book.text(PlaceNames.ALL[Game.state.map], 178, 27, 196, 17, SEA)
	here.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	book.rect(36, 54, 338, 1, Book.RULE)
	var path := route(Game.state.map, selected)
	var accessible := _open_path(path)
	for id in places:
		var parent: String = PLACES[id][2]
		if parent in places:
			var active: bool = id in path and parent in path
			var line := Line2D.new()
			line.points = PackedVector2Array([PLACES[id][1], PLACES[parent][1]])
			line.width = 3 if active else 1.5
			line.default_color = (SEA if accessible else Book.WINE) if active else Color("#AD8C74")
			add_child(line)
	for id in places:
		var point: Vector2 = PLACES[id][1]
		var current: bool = id == Game.state.map
		var focus: bool = id == selected
		var fill := SEA if current else Book.BRASS if id in stops else Book.CREAM
		book.panel(point.x - 39, point.y - 12, 78, 24, fill, Book.WINE if focus else (SEA if current else Book.DUST), 6)
		var label := book.text(PLACES[id][0], point.x - 38, point.y - 11, 76, 18, Book.CREAM if current else Book.INK, true)
		Style.print_type(label, 13)
		if focus:
			book.rect(point.x - 21, point.y + 10, 42, 3, Book.WINE)
		if id in stops:
			book.image(ARROW, int(point.x) - 8, int(point.y) - 27, 16)
		if id == Game.state.map_pin:
			book.panel(point.x + 29, point.y - 16, 11, 11, Book.BRASS, Book.WINE, 6)
	var pinned := selected == Game.state.map_pin
	var title := "PINNED" if pinned else "NEXT STOP" if selected in stops else "LOCATION"
	Style.print_type(book.text(title, 408, 26, 140, 16, Book.WINE), 12, "Baskerville", 1)
	var count := book.text("%d / %d" % [places.find(selected) + 1, places.size()], 542, 26, 59, 16, Book.WINE)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	book.rect(408, 54, 193, 1, Book.RULE)
	book.words(PlaceNames.ALL[selected], 408, 62, 193, 32, 20, Book.INK)
	var status := "You're here" if path.size() == 1 else ("Walking route" if accessible else "Route closed")
	Style.print_type(book.text(status, 408, 99, 193, 16, SEA if accessible else Book.WINE), 15)
	if path.size() == 1:
		var exits := []
		for id in places:
			if PLACES[id][2] == selected or PLACES[selected][2] == id:
				exits.append(PLACES[id][0])
		if exits:
			book.words("Nearby   " + ", ".join(exits), 408, 123, 193, 57, 14, Book.INK, "Gill Sans")
	else:
		var stops := path.map(func(id): return PLACES[id][0])
		book.words("  /  ".join(stops), 408, 123, 193, 57, 14, Book.INK, "Gill Sans")
	book.dots(408, 601, 186)
	book.words(stops.get(selected, notes.get(selected, DIRECTIONS.get(selected, ""))), 408, 197, 193, 84, 14, Book.WINE, "hand")
	Controls.prompt(keys, "{left_right}   Places      {confirm}   " + ("Unpin" if pinned else "Pin") + "      {cancel}   Back")
