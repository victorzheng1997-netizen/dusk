extends Control
## Greyhallow's walking routes. Each entry connects to its parent towards
## the quay. The last two fields are the door in and the door back out.

const Book := preload("res://ui/journal.gd")
const Pages := preload("res://case/case_pages.gd")
const Style := preload("res://ui/menu_style.gd")
const NextStep := preload("res://core/next_step.gd")
# In Light order. The paintings follow the orthographic layout of the playable sets.
const TOWN := [
	preload("res://art/ui/town_day.png"), preload("res://art/ui/town_morning.png"),
	preload("res://art/ui/town_dusk.png"), preload("res://art/ui/town_night.png"),
]
# The notebook keeps its sketched geography in PLACES. Navigation follows the
# actual doors in build_town_view, in 640 x 250 menu coordinates.
const ANCHORS := {
	"chapel": Vector2(193, 46), "churchyard": Vector2(188, 86),
	"harbour": Vector2(202, 193), "west_road": Vector2(49, 184),
	"practice": Vector2(35, 147), "records": Vector2(40, 70),
	"inn": Vector2(126, 166), "inn_room": Vector2(126, 128),
	"cottage": Vector2(234, 171), "bedroom": Vector2(235, 136),
	"kit_home": Vector2(241, 102), "kennels": Vector2(301, 167),
	"marsh": Vector2(406, 185), "cannery": Vector2(552, 197),
	"office": Vector2(602, 153), "marsh_road": Vector2(421, 130),
	"marsh_pen": Vector2(502, 100), "feed_room": Vector2(565, 69),
}
const FIELD := preload("res://art/ui/field_map.png")
const LIGHT := preload("res://ui/map_light.gdshader")
const GOLD := Color("#FFCE50")
const ROSE := Color("#EE7890")
const PLACES := {
	"chapel": ["Chapel", Vector2(191, 32), "churchyard", "chapel_door", "chapel_out"],
	"churchyard": ["Churchyard", Vector2(194, 85), "harbour", "hill_road", "quay_road"],
	"harbour": ["Quay", Vector2(201, 207), "", "", ""],
	"west_road": ["West Road", Vector2(48, 137), "harbour", "west_sign", "west_quay"],
	"practice": ["Practice", Vector2(44, 83), "west_road", "practice_door", "practice_out"],
	"records": ["Records", Vector2(94, 45), "harbour", "town_road", "records_out"],
	"inn": ["Lantern", Vector2(132, 161), "harbour", "inn_door", "inn_out"],
	"inn_room": ["Room Three", Vector2(130, 110), "inn", "inn_up", "inn_down"],
	"cottage": ["Cottage", Vector2(263, 163), "harbour", "ada_door", "go_out"],
	"bedroom": ["Old room", Vector2(265, 119), "cottage", "go_up", "go_down"],
	"kit_home": ["Kit's house", Vector2(307, 76), "harbour", "kit_door", "kit_out"],
	"kennels": ["Kennels", Vector2(345, 152), "harbour", "kennel_drive", "kennels_out"],
	"marsh": ["Salt marsh", Vector2(451, 173), "harbour", "marsh_path", "marsh_out"],
	"cannery": ["Cannery", Vector2(583, 162), "marsh", "works_path", "works_out"],
	"office": ["Office", Vector2(581, 105), "cannery", "office_door", "office_out"],
	"marsh_road": ["Marsh Road", Vector2(420, 87), "marsh", "marsh_road", "road_marsh"],
	"marsh_pen": ["Holding pen", Vector2(490, 57), "marsh_road", "pen_path", "pen_out"],
	"feed_room": ["Feed room", Vector2(563, 30), "marsh_pen", "feed_door", "feed_out"],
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
var field := false
var all_names := false
var _return_place := ""


func open_field(entries: Array, start: String, prompt: Label) -> void:
	_return_place = selected
	field = true
	stops.clear()
	keys = prompt
	places.clear()
	notes.clear()
	for entry in entries:
		if entry.id in PLACES:
			places.append(entry.id)
			notes[entry.id] = entry.text
	selected = start if start in places else places[0]
	show()
	Book.rustle(self, true)
	_refresh()


func available() -> bool:
	return Game.state.map in PLACES and not Game.state.has_flag("prologue_pending")


func open(prompt: Label, resume := false) -> void:
	field = false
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
	if resume and _return_place in places:
		selected = _return_place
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
	if Input.is_action_just_pressed("run"):
		all_names = not all_names
		Controls.click("move")
		_refresh()
		return
	if Input.is_action_just_pressed("case_file"):
		if field:
			open(keys, true)
		elif has_notes():
			open_field(Pages.places(Game.state), selected, keys)
		return
	var step := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if step:
		selected = places[posmod(places.find(selected) + step, places.size())]
		Controls.click("move")
	elif not field and Input.is_action_just_pressed("confirm"):
		Game.state.map_pin = "" if selected == Game.state.map_pin else selected
		Controls.click("choose")
	else:
		return
	_refresh()


func has_notes() -> bool:
	return notes.keys().any(func(id): return id in PLACES)


enum Light { DAY, MORNING, DUSK, NIGHT }


static func phase(s: GameStateData) -> int:
	match ChapterTwo.time_of_day(s):
		"day":
			if not s.has_flag("missing_started") or (not s.has_flag("missing_morning_done") and not s.has_flag("fire_started")):
				return Light.MORNING
			return Light.DAY
		"evening":
			return Light.DUSK
		"night":
			return Light.NIGHT
	return Light.NIGHT if s.has_flag("marsh_arrived") else Light.DUSK


func _refresh() -> void:
	for child in get_children():
		if child is Control:
			child.free()
	var book := Book.new(self)
	var art := book.image(FIELD if field else TOWN[phase(Game.state)], 0, 0, 640)
	art.size.y = 298 if field else 250
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not field:
		var light := ShaderMaterial.new()
		light.shader = LIGHT
		light.set_shader_parameter("lamps", phase(Game.state) in [Light.DUSK, Light.NIGHT])
		art.material = light
	for id in places:
		if id != selected:
			_marker(book, id)
	_marker(book, selected)
	_details(book)


func _marker(book: Book, id: String) -> void:
	var point: Vector2 = PLACES[id][1] if field else ANCHORS[id]
	var x := int(point.x)
	var y := roundi(point.y * 298.0 / 318.0) if field else int(point.y)
	var focus := id == selected
	var current := not field and id == Game.state.map
	var pinned := not field and id == Game.state.map_pin
	var goal := id in stops
	var edge := Book.CREAM if field else Book.NAVY
	var ink := Book.WINE if field else Book.CREAM

	# Keep all three signals visible when Rook pins the current objective.
	if current:
		var arrow := _symbol(book, "▼", x - (8 if goal else 0), y, 15, Color.WHITE, edge)
		arrow.add_theme_color_override("font_shadow_color", Color(0.8, 0.95, 1.0, 0.65))
		arrow.add_theme_constant_override("shadow_outline_size", 3)
		arrow.add_theme_constant_override("shadow_offset_x", 0)
		arrow.add_theme_constant_override("shadow_offset_y", 0)
	if goal:
		var diamond := _symbol(book, "◆", x + (7 if current else 0), y, 16, GOLD, edge)
		diamond.pivot_offset = diamond.size / 2.0
		var pulse := diamond.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		pulse.tween_property(diamond, "scale", Vector2.ONE * 1.18, 0.85)
		pulse.tween_property(diamond, "scale", Vector2.ONE, 0.85)
		diamond.hidden.connect(pulse.kill, CONNECT_ONE_SHOT)
	if pinned:
		var px := x + (18 if current and goal else 11 if current or goal else 0)
		book.rect(px - 1, y - 1, 2, 7, Book.WINE)
		book.panel(px - 4, y - 6, 9, 9, ROSE, Book.CREAM, 5)
	elif not current and not goal:
		var radius := 5 if focus else 3
		book.panel(x - radius, y - radius, radius * 2, radius * 2, ink, edge, radius)

	if not focus and not all_names:
		return
	var label := book.text(PLACES[id][0], clampi(x - 52, 0, 536), y - 24, 104, 15, ink, true)
	label.name = "Place_" + id
	Style.print_type(label, 15 if focus else 13)
	if field:
		label.add_theme_font_override("font", Book.HAND)
	elif focus:
		label.add_theme_color_override("font_color", Book.BRASS)
	_outline(label, edge)
	if focus:
		label.modulate.a = 0.0
		label.create_tween().tween_property(label, "modulate:a", 1.0, 0.14)


func _symbol(book: Book, glyph: String, x: int, y: int, points: int, ink: Color, edge: Color) -> Label:
	var label := book.text(glyph, x - 12, y - 12, 24, 20, ink, true)
	Style.print_type(label, points, "")
	_outline(label, edge)
	return label


func _outline(label: Label, edge: Color) -> void:
	label.add_theme_color_override("font_outline_color", edge)
	label.add_theme_constant_override("outline_size", 4 if field else 5)


func _details(book: Book) -> void:
	var ink := Book.INK if field else Book.CREAM
	var accent := Book.WINE if field else Book.BRASS
	book.rect(0, 250, 640, 68, Book.CREAM if field else Book.NAVY)
	book.rect(0, 250, 640, 1, Book.RULE)
	book.rect(213, 260, 1, 48, Book.RULE)
	var count := "%d / %d" % [places.find(selected) + 1, places.size()]
	var pinned := selected == Game.state.map_pin
	var title := "FIELD NOTES" if field else "PINNED" if pinned else "NEXT STOP" if selected in stops else "GREYHALLOW"
	Style.print_type(book.text(title, 16, 254, 132, 16, accent), 12, "Baskerville", 1)
	book.text(count, 144, 254, 54, 16, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	book.words(PlaceNames.ALL[selected], 16, 276, 190, 36, 19, ink)
	var names_key := "{run}  " + ("Hide names" if all_names else "All names")
	if field:
		book.words(notes[selected], 228, 256, 398, 58, 15, Book.WINE, "hand")
		Controls.prompt(keys, "{left_right}   Notes      " + names_key + "      {cancel}   Back")
		return
	var path := route(Game.state.map, selected)
	var status := "You're here" if path.size() == 1 else "Route closed" if not _open_path(path) else ""
	var names := path.map(func(id): return PLACES[id][0])
	var directions := status if path.size() == 1 else (status + "   " if status else "") + " / ".join(names)
	var route_label := book.words(directions, 228, 254, 398, 21, 14, accent, "Gill Sans")
	if route_label.get_line_count() > 1:
		route_label.text = ("Route closed   " if status else "") + " / ".join(names.slice(1))
	book.words(stops.get(selected, notes.get(selected, DIRECTIONS.get(selected, ""))), 228, 275, 398, 40, 14, ink, "Gill Sans")
	var turn := "    {case_file}  Field notes" if has_notes() else ""
	Controls.prompt(keys, "{left_right}  Places    {confirm}  " + ("Unpin" if pinned else "Pin") + "    " + names_key + turn + "    {cancel}  Back")
