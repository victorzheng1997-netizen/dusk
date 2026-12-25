extends Control
## A page for each species Rook has actually met. Up/down turns pages,
## left/right keeps the creature and changes the subject.

const Style := preload("res://ui/menu_style.gd")
const Guide := preload("res://core/field_guide.gd")
const TABS := ["Habitat", "Notes", "Study", "Moves"]
const Journal := preload("res://ui/journal.gd")
const HAND := preload("res://ui/fonts/Literata-Italic.ttf")

var pages: Array[Dictionary] = []
var index := 0
var tab := 0
var part := 0
var _keys: Label
var _portrait: TextureRect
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
	Journal.rustle(get_parent())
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
	Journal.rustle(get_parent(), vertical != 0)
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
	var panel := Control.new()
	panel.size = Vector2(640, 360)
	add_child(panel)
	var book := Journal.new(panel)
	var tabs := book.tabs(TABS, 76, 24, 68)
	Journal.select_tab(tabs, tab, 24)
	book.spread(54, 49, 532, 254, 353, 233)
	Style.print_type(book.text("FIELD GUIDE", 373, 65, 112, 19, Journal.WINE), 12, "Baskerville", 1)
	book.text("%02d / %02d" % [index + 1, pages.size()], 493, 65, 60, 17, Journal.WINE, true)
	book.rect(372, 90, 180, 1, Color("#C79E84"))
	for i in pages.size():
		if pages[i].unread:
			book.rect(548 - (pages.size() - 1 - i) * 7, 87, 4, 4, Journal.WINE)  # Ends with the rule.
	_art(book, e)
	book.rect(372, 260, 180, 1, Color("#9E8078"))
	var status := "Encountered"
	if e.friend:
		status = "Befriended" if c.own_name() == e.name else "Befriended   /   " + c.own_name()
	book.text(status, 372, 261, 180, 18, Journal.WINE, true)
	var title := book.text(e.name, 87, 69, 155, 32 if e.id == "wick" else 23, Journal.INK)
	Style.print_type(title, 34 if e.id == "wick" else 25, "Baskerville")
	var x := 88
	for kind in c.types():
		var icon := book.image(load("res://art/ui/type_%s.png" % kind.to_lower()), x, 116, 16)
		icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var label := book.text(kind, x + 21, 112, 44, 19, Journal.INK)
		x += 34 + ceili(label.get_minimum_size().x)
	book.rect(87, 145, 241, 1, Color("#9E8078"))
	var count := _parts(e)
	var more := "Next page" if count > 1 else "Next tab"
	Controls.prompt(_keys, "{up_down}   Creature     {left_right}   Tab     {confirm}   " + more + "     {cancel}   Back")
	if count > 1:
		book.text("%d/%d" % [part + 1, count], 285, 151, 44, 18, Journal.WINE, true)
	match tab:
		0:
			var places := PackedStringArray()
			for place in e.places:
				places.append(SaveSlots.PLACES[place])
			var where := "With Rook" if places.is_empty() else "  /  ".join(places)
			var location := _body(panel, where, 150, 18, Journal.WINE)
			_body(panel, Guide.HABITAT.get(e.id, "No habitat notes yet."), 155 + ceili(location.get_minimum_size().y))
		1:
			Style.print_type(book.text("Rook's notes", 87, 150, 190, 22, Journal.WINE), 18, "Baskerville")
			_body(panel, e.notes[part] if count else "I haven't had a good look yet.", 178)
		2:
			if e.studied or e.friend:
				book.text("Weak to    " + ", ".join(e.weak), 87, 148, 244, 18, Journal.WINE)
				book.text("Resists      " + ", ".join(e.resists), 87, 168, 244, 18, Journal.WINE)
				_body(panel, Guide.TRAITS.get(e.id, ""), 193)
			else:
				_body(panel, "Use Study with Rook in battle to learn this creature's weaknesses, resistances and habits.", 158)
		3:
			if count:
				var move := GameData.move(e.moves[part])
				book.text(move.name + "   /   " + move.type, 87, 151, 194, 18, Journal.WINE)
				_body(panel, UiArt.about(move, move.get("note", Guide.MOVE_NOTES.get(move.id, ""))), 178)
			else:
				_body(panel, "Moves appear here after you see this creature use them in battle.", 158)


func _body(panel: Control, words: String, y: int, points := 14, ink := Journal.INK) -> Label:
	var l := Style.label(panel, "", Rect2(87, y, 244, 1), points, ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 0)
	if points == 14:
		l.add_theme_font_override("font", HAND if tab == 1 else Style.face("Baskerville"))
	else:
		points = 14
		Style.print_type(l, points)
	l.text = words
	while points > 11 and l.get_minimum_size().y + y > 285:
		points -= 1
		l.add_theme_font_size_override("font_size", points)
	l.set_meta(GrowText.FOOT, 285)
	return l


func _art(book: Journal, e: Dictionary) -> void:
	var bust := Journal.bust(e.id, e.friend)
	if not bust:
		bust = PartyRoster.portrait_of(e.creature)
	_frames.clear()
	for pose in ["idle", "breathe"]:
		var path: String = BattleFighter.ART + e.id + "/" + pose + ".png"
		if ResourceLoader.exists(path):
			_frames.append(load(path))
	# Nobody has painted some creatures yet. Their fight picture stands in.
	_portrait = book.image(bust if bust else _frames[0], 377, 92, 168)
	_portrait.texture_filter = TEXTURE_FILTER_LINEAR if bust else TEXTURE_FILTER_NEAREST
	_portrait.flip_h = e.id == "tinclaw" or not bust
	_sprite = book.image(_frames[0] if _frames else _portrait.texture, 242, 56, 88)
	_sprite.flip_h = true


func _process(delta: float) -> void:
	if is_visible_in_tree() and _frames.size() == 2:
		_clock = fmod(_clock + delta, 1.8)
		_sprite.texture = _frames[int(_clock > 1.15)]
