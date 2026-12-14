extends Control
## A page for each species Rook has actually met. Up/down turns pages,
## left/right keeps the creature and changes the subject.

const Style := preload("res://ui/menu_style.gd")
const Guide := preload("res://core/field_guide.gd")
const TABS := ["Habitat", "Notes", "Study", "Moves"]
const ROWS := 6
const HAND := preload("res://ui/fonts/Literata-Italic.ttf")

var pages: Array[Dictionary] = []
var index := 0
var tab := 0
var part := 0
var _keys: Label
var _sprite: TextureRect
var _frames: Array[Texture2D] = []
var _clock := 0.0


func open(entries: Array[Dictionary], keys: Label) -> void:
	pages = entries
	_keys = keys
	index = maxi(0, pages.find_custom(func(e): return e.unread))
	tab = 0
	part = 0
	show()
	_draw_page()


func navigate() -> void:
	var vertical := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var horizontal := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if vertical:
		index = posmod(index + vertical, pages.size())
		part = 0
	elif horizontal:
		tab = posmod(tab + horizontal, TABS.size())
		part = 0
	elif Input.is_action_just_pressed("confirm"):
		var count := _parts(pages[index])
		if count > 1:
			part = (part + 1) % count
		else:
			tab = (tab + 1) % TABS.size()
			part = 0
	else:
		return
	_draw_page()


func _parts(e: Dictionary) -> int:
	if tab == 1:
		return e.notes.size()
	return e.moves.size() if tab == 3 else 1


func _draw_page() -> void:
	for child in get_children():
		child.free()
	var e := pages[index]
	var c: Creature = e.creature
	Game.state.guide.read[e.id] = e.stamp
	e.unread = false
	var list := Style.panel(self, Rect2(440, 16, 184, 278))
	Style.label(list, "FIELD GUIDE", Rect2(13, 4, 120, 34), 19, Style.GOLD)
	Style.label(list, "%d/%d" % [index + 1, pages.size()], Rect2(128, 4, 43, 34), 18, Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(list, Rect2(12, 38, 160, 1))
	var first := clampi(index - 2, 0, maxi(0, pages.size() - ROWS))
	for i in range(first, mini(first + ROWS, pages.size())):
		var y := 46 + (i - first) * 37
		var row := Style.label(list, pages[i].name, Rect2(10, y, 164, 34))
		Style.row(row, i == index, false, Vector2(164, 34), 21)
		if pages[i].unread:
			Style.rule(list, Rect2(160, y + 14, 5, 5), Style.GOLD)
	var panel := Style.panel(self, Rect2(16, 16, 412, 278))
	for i in TABS.size():
		var x := 12 + i * 97
		Style.label(panel, TABS[i], Rect2(x, 3, 97, 32), 20, Style.GOLD if i == tab else Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Style.rule(panel, Rect2(x, 36, 97, 2 if i == tab else 1), Style.GOLD if i == tab else Color("#414355"))
	_art(panel, e)
	Style.label(panel, e.name, Rect2(155, 43, 235, 34), 30)
	Style.label(panel, " / ".join(c.types()), Rect2(156, 76, 235, 22), 19, Style.MUTED)
	var status := "Encountered"
	if e.friend:
		status = "Befriended" if c.own_name() == e.name else "Befriended   /   " + c.own_name()
	Style.label(panel, status, Rect2(156, 99, 240, 23), 19, Style.GOLD)
	Style.rule(panel, Rect2(155, 128, 239, 1))
	var count := _parts(e)
	var more := "Next page" if count > 1 else "Next tab"
	Controls.prompt(_keys, "{up_down}   Creature     {left_right}   Tab     {confirm}   " + more + "     {cancel}   Back")
	match tab:
		0:
			var places := PackedStringArray()
			for place in e.places:
				places.append(SaveSlots.PLACES[place])
			var where := "With Rook" if places.is_empty() else "  /  ".join(places)
			_body(panel, where, Rect2(155, 133, 241, 47), 18, Style.MUTED)
			_body(panel, Guide.HABITAT.get(e.id, "No habitat notes yet."), Rect2(16, 187, 380, 83))
		1:
			_caption(panel, "Rook's notes", count)
			var text: String = e.notes[part] if count else "I haven't had a good look yet."
			var note := _body(panel, text, Rect2(16, 183, 380, 87), 13)
			note.add_theme_font_override("font", HAND)
			note.add_theme_constant_override("line_spacing", 0)
		2:
			if e.studied or e.friend:
				_body(panel, "Weak to    " + ", ".join(e.weak), Rect2(155, 131, 245, 24), 18)
				_body(panel, "Resists      " + ", ".join(e.resists), Rect2(155, 154, 245, 24), 18)
				_body(panel, Guide.TRAITS.get(e.id, ""), Rect2(16, 187, 380, 83))
			else:
				_body(panel, "Use Study with Rook in battle to learn this creature's weaknesses, resistances and habits.", Rect2(16, 187, 380, 83))
		3:
			if count:
				var move := GameData.move(e.moves[part])
				_caption(panel, move.name, count)
				Style.label(panel, move.type, Rect2(16, 181, 380, 21), 18, Style.MUTED)
				_body(panel, move.get("note", Guide.MOVE_NOTES.get(move.id, "")), Rect2(16, 205, 380, 66))
			else:
				_body(panel, "Moves appear here after you see this creature use them in battle.", Rect2(16, 187, 380, 83))


func _caption(panel: Panel, title: String, count: int) -> void:
	Style.label(panel, title, Rect2(155, 135, 192, 34), 22, Style.GOLD)
	if count > 1:
		Style.label(panel, "%d/%d" % [part + 1, count], Rect2(347, 135, 48, 34), 18, Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _body(panel: Panel, words: String, area: Rect2, points := 20, ink := Style.PAPER) -> Label:
	var l := Style.label(panel, "", area, points, ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = words
	return l


func _art(panel: Panel, e: Dictionary) -> void:
	_sprite = TextureRect.new()
	_sprite.position = Vector2(12, 42)
	_sprite.size = Vector2(135, 135)
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(_sprite)
	_frames.clear()
	if tab == 1:
		var mood := "neutral"
		if e.id == "gull":
			mood = "trusting" if e.friend else "wary"
		var path := "res://art/busts/%s_%s.png" % [e.id, mood]
		if ResourceLoader.exists(path):
			_sprite.texture_filter = TEXTURE_FILTER_LINEAR
			_sprite.texture = load(path)
			return
	_sprite.texture_filter = TEXTURE_FILTER_NEAREST
	for pose in ["idle", "breathe"]:
		var path: String = BattleFighter.ART + e.id + "/" + pose + ".png"
		if ResourceLoader.exists(path):
			_frames.append(load(path))
	_sprite.texture = _frames[0] if _frames.size() else PartyRoster.portrait_of(e.creature)


func _process(delta: float) -> void:
	if is_visible_in_tree() and _frames.size() == 2:
		_clock = fmod(_clock + delta, 1.8)
		_sprite.texture = _frames[int(_clock > 1.15)]
