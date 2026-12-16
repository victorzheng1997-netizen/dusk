extends Control
## The two Party and Moves concepts, drawn with the live journal materials.
## Loaded by party_concepts.gd once the game's autoloads exist.

const Journal := preload("res://ui/journal.gd")
const Style := preload("res://ui/menu_style.gd")
const HAND := preload("res://ui/fonts/Literata-Italic.ttf")
const CREAM := Journal.CREAM
const BRASS := Journal.BRASS
const NAVY := Journal.NAVY
const INK := Journal.INK
const WINE := Journal.WINE
const DUST := Journal.DUST
const ROSE := Color("#91465A")
const RULE := Color("#C79E84")
const TEAL := Color("#38605C")
const DEEP := Color("#1C2635")
const ROW_ON := Color("#314655")
const RUST := Color("#EE9276")
const NAMES := ["A   Open Journal", "B   Midnight Journal"]

var page: Control = self
var book: Journal
var mode := 0
var screen := "party"
var sel := 0
var leaving := 0
var bringing := -1
var note := ""
var party: Array = []
var capture := false
var switch_requested := false
var bust_node: TextureRect
var keys: Label
var controls: Node


func setup(friends: Array) -> void:
	party = friends
	controls = Controls
	size = Vector2(640, 360)
	get_window().window_input.connect(_window_input)
	Controls.changed.connect(_draw)
	_draw()


func _process(delta: float) -> void:
	_tick(delta)


func quit() -> void:
	get_tree().quit()


func create_tween_() -> Tween:
	return get_tree().create_tween()

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	for child in page.get_children():
		child.free()
	book = Journal.new(page)
	get_window().title = "Dusk   /   Party and Moves   /   %s     •     Tab switches concepts" % NAMES[mode]
	var c: Creature = party[sel]
	if mode == 0:
		book.rect(0, 0, 640, 360, Color(NAVY, 0.37))
		if screen == "party":
			_a_party(c)
		else:
			_a_moves(c)
	else:
		book.rect(0, 0, 640, 360, Color(NAVY, 0.37))
		book.wash(0, 0, 320, 360, [Color(NAVY, 0.35), Color(NAVY, 0.2), Color(NAVY, 0)], [0, 0.6, 1])
		_b_bust(c)
		if screen == "party":
			_b_party(c)
		else:
			_b_moves(c)
	_footer()


func _t(words: String, x: float, y: float, w: float, h: float, points: int, ink: Color, family := "Gill Sans", align := HORIZONTAL_ALIGNMENT_LEFT, parent: Node = null) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	if family == "hand":
		l.add_theme_font_override("font", HAND)
		l.add_theme_font_size_override("font_size", points)
	elif family == "din":
		Style.print_type(l, points, "DIN Condensed", 1)
		l.uppercase = true
		l.position.y += 3
	else:
		Style.print_type(l, points, family)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = align
	l.text = words
	(parent if parent else page).add_child(l)
	return l


func _wrap(words: String, x: float, y: float, w: float, h: float, points: int, ink: Color, family := "Baskerville") -> Label:
	var l := _t("", x, y, w, h, points, ink, family)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 0)
	l.text = words
	while points > 10 and l.get_minimum_size().y > h:
		points -= 1
		l.add_theme_font_size_override("font_size", points)
	return l


func _icon(type: String, x: float, y: float, side: float) -> TextureRect:
	var icon := book.image(UiArt.type_icon(type), int(x), int(y), int(side))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.size = Vector2(side, side)
	return icon


func _bust(c: Creature, x: float, y: float, side: float) -> TextureRect:
	var b := book.image(Journal.bust(c.species_id, true), int(x), int(y), int(side))
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	b.flip_h = c.species_id == "tinclaw"
	return b


func _bar(x: float, y: float, w: float, h: float, fraction: float, fill: Color, track: Color) -> void:
	book.rect(int(x), int(y), int(w), int(h), track)
	if fraction > 0:
		book.rect(int(x), int(y), maxi(1, roundi(w * fraction)), int(h), fill)


func _dots(x0: float, x1: float, y: float, ink: Color) -> void:
	var x := ceilf(x0 / 4.0) * 4.0
	while x < x1:
		book.rect(int(x), int(y), 1, 1, ink)
		x += 4


func _types(c: Creature, x: float, y: float, ink: Color, side := 14) -> void:
	for kind in c.types():
		_icon(kind, x, y + 2, side)
		var l := _t(kind, x + side + 4, y, 60, side + 4, 13, ink)
		x += side + 14 + ceilf(l.get_minimum_size().x)


func _weak(c: Creature, x: float, y: float, ink: Color, label := "Weak") -> void:
	var tag := _t(label, x, y, 50, 18, 12, ink)
	page.add_child(UiArt.weak_strip(c, Vector2(x + tag.get_minimum_size().x + 6, y + 2), 14))


func _effort(m: Dictionary) -> String:
	if int(m.get("cost", 0)) > 0:
		return "Costs %d" % m.cost
	return "Builds %d" % m.gain if int(m.get("gain", 0)) > 0 else "Free"


func _kind(m: Dictionary) -> String:
	return {"physical": "Physical", "focus": "Elemental"}.get(m.get("category", ""), "Support")


func _on_trait(c: Creature) -> bool:
	return bringing < 0 and leaving == c.moves.size()


func _other_trait(c: Creature) -> String:
	var all := c.traits()
	return all[(all.find(c.trait_id) + 1) % all.size()]


func _new_tag(x: float, y: float, fill: Color, ink: Color) -> void:
	var tag := _t("NEW", x, y, 28, 12, 9, ink, "Gill Sans", HORIZONTAL_ALIGNMENT_CENTER)
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(2)
	s.anti_aliasing = false
	tag.add_theme_stylebox_override("normal", s)


# ------------------------------------------------------- A: Open Journal

func _a_frame(active: int) -> void:
	var tabs := book.tabs(["Party", "Moves"], 76, 24, 68)
	Journal.select_tab(tabs, active, 24)
	book.spread(54, 49, 532, 254, 316, 233)


## A wine bookmark that sticks out of the cover beside the chosen row.
func _a_marker(y: float) -> void:
	var tag := Polygon2D.new()
	tag.polygon = PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(16, 18), Vector2(0, 18), Vector2(5, 9)])
	tag.color = ROSE
	tag.position = Vector2(42, y)
	page.add_child(tag)
	book.rect(43, int(y) + 2, 13, 1, Color("#BC7279"))
	book.rect(43, int(y) + 15, 13, 1, WINE)


func _a_heading(words: String, right: String, x: float, w: float) -> void:
	Style.print_type(book.text(words, int(x), 62, int(w), 19, WINE), 12, "Baskerville", 1)
	var r := _t(right, x, 62, w, 23, 13, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	r.name = "Count"
	book.rect(int(x), 88, int(w), 1, RULE)


func _a_party(c: Creature) -> void:
	_a_frame(0)
	_a_heading("THE PARTY", "%d of %d travelling" % [party.size(), DlgRunner.PARTY_MAX], 80, 220)
	for i in party.size():
		var f: Creature = party[i]
		var y := 94 + i * 47
		if i == sel:
			book.rect(72, y - 1, 236, 45, Color(ROSE, 0.13))
			book.rect(72, y - 1, 2, 45, ROSE)
			_a_marker(y + 12)
		book.panel(80, y + 2, 40, 40, Color("#E9D8BA"), RULE, 2)
		var face := _bust(f, 81, y + 3, 38)
		face.modulate = Color(1, 1, 1, 0.45) if f.fainted() else Color.WHITE
		var who := _t(f.own_name(), 130, y, 110, 24, 18, INK, "Baskerville")
		if not f.unseen.is_empty():
			_new_tag(136 + who.get_minimum_size().x, y + 7, WINE, CREAM)
		_t("Lv %d" % f.level, 246, y + 2, 54, 20, 13, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
		var health := float(f.hp) / f.max_hp()
		_bar(130, y + 27, 112, 4, health, TEAL if health > 0.25 else WINE, Color(DUST, 0.9))
		_bar(130, y + 34, 112, 1, f.progress(), Color("#6F8C9A"), Color(RULE, 0.6))
		_t("Fainted" if f.fainted() else "%d / %d" % [f.hp, f.max_hp()], 236, y + 21, 64, 18, 12, WINE if health > 0.25 else ROSE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	# The friend under the ribbon.
	_bust(c, 444, 56, 112)
	_t(c.own_name(), 336, 62, 120, 36, 30, INK, "Baskerville")
	var sub: String = c.display_name() + "    " if c.display_name() != c.own_name() else ""
	_t(sub + "Level %d" % c.level, 337, 96, 120, 18, 12, WINE)
	_types(c, 337, 114, INK)
	_weak(c, 337, 134, WINE)
	_t("Trait   " + GameData.trait_of(c.trait_id).name, 337, 152, 120, 18, 12, WINE)
	book.rect(336, 172, 216, 1, Color("#9E8078"))
	var said := _wrap(StatsCard.sentence(c), 336, 175, 216, 30, 13, INK, "hand")
	var y := 182 + int(said.get_minimum_size().y)
	var ledger := Creature.STAT_NAMES
	for key in ledger:
		var l := _t(ledger[key], 336, y, 150, 13, 12, INK)
		_dots(340 + l.get_minimum_size().x, 528, y + 10, Color("#9E8078"))
		_t(str(c.stat(key)), 482, y, 70, 13, 13, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
		y += 14
	_prompt("{up_down}   Friend        {confirm}   Moves        {cancel}   Back")


func _a_moves(c: Creature) -> void:
	_a_frame(1)
	var spare := c.spare()
	_a_heading(c.own_name().to_upper() + "'S MOVES", "Level %d" % c.level, 80, 220)
	_t("In fights", 80, 91, 120, 18, 12, WINE)
	for i in c.moves.size():
		_a_move_row(c.moves[i], 76, 108 + i * 27, 228, i == leaving, bringing >= 0, c)
	var trait_y := 108 + 4 * 27 + 2
	_t("Trait", 80, trait_y, 120, 18, 12, WINE)
	if _on_trait(c):
		book.rect(76, trait_y + 18, 228, 26, Color(ROSE, 0.13))
		book.rect(76, trait_y + 18, 2, 26, ROSE)
	_t(GameData.trait_of(c.trait_id).name, 86, trait_y + 19, 150, 24, 16, INK, "Baskerville")
	_t("Switch" if _on_trait(c) else "", 230, trait_y + 19, 70, 24, 12, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	var says := note if note != "" else "Four go into a fight. The rest are never forgotten."
	_wrap(says, 80, 266, 222, 18, 12, ROSE if note != "" and not " will bring " in note else INK, "hand")
	# Right page.
	if _on_trait(c):
		_a_heading("TRAIT", "Always on", 336, 216)
		_a_trait(c.trait_id, "Brings", 94, INK)
		book.rect(336, 186, 216, 1, Color("#9E8078"))
		_a_trait(_other_trait(c), "Or", 192, Color(INK, 0.75))
		_prompt("{up_down}   Choose        {confirm}   Switch trait        {cancel}   Back")
		return
	if bringing < 0:
		_a_heading("IN FIGHTS", "%d of 4" % (leaving + 1), 336, 216)
		_a_about(c.moves[leaving], 94, 98)
		book.rect(336, 212, 216, 1, Color("#9E8078"))
		_t("Also knows", 336, 216, 120, 18, 12, WINE)
		if spare.is_empty():
			_t("Nothing else yet.", 336, 236, 200, 18, 13, INK, "hand")
		for i in mini(spare.size(), 6):
			var m := GameData.move(spare[i])
			var x := 336 + (i % 2) * 110
			var y := 236 + (i / 2) * 18
			_icon(m.type, x, y + 3, 12)
			_t(m.name, x + 16, y, 92, 18, 12, INK)
		_prompt("{up_down}   Choose        {confirm}   Leave out        {left_right}   Friend        {cancel}   Back")
		return
	_a_heading("BRING IN", "for " + GameData.move(c.moves[leaving]).name, 336, 216)
	var first := clampi(bringing - 1, 0, maxi(0, spare.size() - 3))
	for i in range(first, mini(first + 3, spare.size())):
		_a_move_row(spare[i], 332, 94 + (i - first) * 27, 224, i == bringing, false, c)
	if spare.size() > 3:
		_t("%d of %d" % [bringing + 1, spare.size()], 336, 176, 216, 14, 11, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	book.rect(336, 180, 216, 1, Color("#9E8078"))
	_a_about(spare[bringing], 184, 100, true)
	_prompt("{up_down}   Choose        {confirm}   Bring in        {cancel}   Back")


func _a_move_row(id: String, x: float, y: float, w: float, current: bool, held: bool, c: Creature) -> void:
	var m := GameData.move(id)
	if current:
		book.rect(int(x), int(y), int(w), 26, Color(ROSE, 0.2 if held else 0.13))
		book.rect(int(x), int(y), 2, 26, ROSE)
	_icon(m.type, x + 9, y + 5, 16)
	var n := _t(m.name, x + 31, y, 120, 26, 16, INK, "Baskerville")
	if id in c.unseen:
		_new_tag(x + 37 + n.get_minimum_size().x, y + 8, WINE, CREAM)
	_t("Leaving" if current and held else _effort(m), x + w - 72, y, 68, 26, 12, ROSE if current and held else WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)


func _a_about(id: String, y: float, room: float, short := false) -> void:
	var m := GameData.move(id)
	_icon(m.type, 337, y + 5, 20)
	_t(m.name, 362, y, 190, 30, 22 if not short else 18, INK, "Baskerville")
	_t("%s    %s    %s" % [m.type, _kind(m), _effort(m) + ("" if _effort(m) == "Free" else " effort")], 337, y + 30, 216, 16, 12, WINE)
	_wrap(str(m.get("note", "")), 336, y + 54, 216, room - 54, 14, INK)


func _a_trait(id: String, tag: String, y: float, ink: Color) -> void:
	var t := GameData.trait_of(id)
	_t(tag, 336, y, 100, 16, 12, WINE)
	_t(t.name, 336, y + 16, 216, 28, 22, ink, "Baskerville")
	_wrap(t.note, 336, y + 46, 216, 44, 14, ink)


# --------------------------------------------------- B: Midnight Journal

## The friend stands over the world, the way speakers do in dialogue.
func _b_bust(c: Creature) -> void:
	bust_node = _bust(c, 6, 58, 262)
	if c.fainted():
		bust_node.modulate = Color(0.55, 0.55, 0.62)
	var name_label := _t(c.own_name(), 22, 14, 200, 40, 40, CREAM, "din")
	name_label.add_theme_color_override("font_outline_color", Color(NAVY, 0.7))
	name_label.add_theme_constant_override("outline_size", 4)
	var sub: String = c.display_name() + "    " if c.display_name() != c.own_name() else ""
	_t(sub + "Level %d" % c.level, 23, 54, 200, 18, 13, BRASS)
	_types(c, 23, 72, CREAM)


func _b_frame(title: String, right: String) -> Panel:
	var nav := book.panel(302, 16, 322, 280, DEEP, NAVY, 6)
	var inner := Journal.new(nav)
	inner.panel(4, 4, 314, 271, DEEP, Color("#A08057"), 4)
	Style.pause_heading(inner.text(title, 20, 10, 200, 20, BRASS), 22)
	var r := inner.text(right, 160, 11, 141, 18, DUST)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return nav


func _b_row(x: float, y: float, w: float, h: float, current: bool, held := false) -> void:
	if held:
		book.rect(int(x), int(y), int(w), int(h), Color(BRASS, 0.16))
		book.rect(int(x), int(y), 2, int(h), BRASS)
	elif current:
		book.rect(int(x), int(y), int(w), int(h), ROW_ON)
		book.rect(int(x), int(y), 2, int(h), BRASS)
		var arrow := TextureRect.new()
		arrow.texture = load("res://art/ui/cursor.png")
		arrow.scale = Vector2(2, 2)
		arrow.position = Vector2(x + 5, y + floorf((h - 10) / 2))
		page.add_child(arrow)


func _b_party(c: Creature) -> void:
	_b_frame("Party", "%d of %d travelling" % [party.size(), DlgRunner.PARTY_MAX])
	for i in party.size():
		var f: Creature = party[i]
		var y := 52 + i * 25
		_b_row(314, y, 298, 24, i == sel)
		var who := _t(f.own_name(), 334, y, 90, 24, 15, BRASS if i == sel else CREAM)
		if not f.unseen.is_empty():
			_new_tag(338 + who.get_minimum_size().x, y + 6, BRASS, NAVY)
		_t("Lv %d" % f.level, 404, y, 44, 24, 13, BRASS if i == sel else DUST)
		var health := float(f.hp) / f.max_hp()
		_bar(452, y + 10, 92, 4, health, Color("#8FB8A8") if health > 0.25 else RUST, Color("#414459"))
		_bar(452, y + 16, 92, 1, f.progress(), Color("#A0CADA"), Color("#414459"))
		_t("Fainted" if f.fainted() else "%d/%d" % [f.hp, f.max_hp()], 548, y, 58, 24, 12, CREAM if health > 0.25 else RUST, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	_b_paper()
	_wrap(StatsCard.sentence(c), 328, 170, 236, 30, 13, INK, "hand")
	book.rect(328, 202, 266, 1, RULE)
	var keys_list := Creature.STAT_NAMES.keys()
	for i in keys_list.size():
		var key: String = keys_list[i]
		var x := 328 + (i % 2) * 140
		var y := 206 + (i / 2) * 17
		var l := _t(Creature.STAT_NAMES[key], x, y, 120, 17, 12, INK)
		_dots(x + 4 + l.get_minimum_size().x, x + 112, y + 12, Color("#9E8078"))
		_t(str(c.stat(key)), x + 96, y, 30, 17, 13, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	_t("Trait", 468, 240, 60, 17, 12, INK)
	_t(GameData.trait_of(c.trait_id).name, 496, 240, 98, 17, 13, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	_weak(c, 328, 258, WINE, "Weak to")
	_prompt("{up_down}   Friend        {confirm}   Moves        {cancel}   Back")


func _b_paper(top := 160) -> void:
	book.sheet(314, top, 297, 280 - top)
	book.ribbon(590, top - 3, 32)


func _b_moves(c: Creature) -> void:
	var spare := c.spare()
	_b_frame(c.own_name() + "'s moves", "Level %d" % c.level)
	_t("In fights", 320, 50, 120, 16, 12, DUST)
	_t("Also knows", 470, 50, 120, 16, 12, DUST)
	book.rect(462, 54, 1, 104, Color("#54566F"))
	for i in c.moves.size():
		_b_move_row(c, c.moves[i], 314, 67 + i * 18, 146, i == leaving and (bringing < 0), i == leaving and bringing >= 0)
	var ty := 67 + 4 * 18 + 1
	_b_row(314, ty, 146, 18, _on_trait(c))
	_t("Trait   " + GameData.trait_of(c.trait_id).name, 334, ty, 124, 18, 13, BRASS if _on_trait(c) else DUST)
	var first := clampi(bringing - 3, 0, maxi(0, spare.size() - 5))
	if spare.is_empty():
		_t("Nothing else yet.", 470, 67, 140, 18, 13, DUST)
	for i in range(first, mini(first + 5, spare.size())):
		_b_move_row(c, spare[i], 464, 67 + (i - first) * 18, 148, i == bringing, false)
	_b_paper(166)
	if _on_trait(c):
		_b_trait(c.trait_id, "Brings", 172, INK)
		_b_trait(_other_trait(c), "Or", 224, Color(INK, 0.72))
		_prompt("{up_down}   Choose        {confirm}   Switch trait        {cancel}   Back")
		return
	var id: String = spare[bringing] if bringing >= 0 else c.moves[leaving]
	var m := GameData.move(id)
	var head: String = "Bring in   for " + GameData.move(c.moves[leaving]).name if bringing >= 0 else "In fights"
	_t(head, 328, 170, 230, 16, 12, WINE)
	_icon(m.type, 328, 189, 18)
	_t(m.name, 352, 184, 150, 28, 20, INK, "Baskerville")
	_t("%s    %s    %s" % [m.type, _kind(m), _effort(m)], 430, 188, 150, 20, 12, WINE, "Gill Sans", HORIZONTAL_ALIGNMENT_RIGHT)
	book.rect(328, 212, 262, 1, RULE)
	_wrap(str(m.get("note", "")), 328, 216, 262, 40, 14, INK)
	var says := note if note != "" else "Four go into a fight. The rest are never forgotten."
	_wrap(says, 328, 258, 262, 18, 12, ROSE if note != "" else Color(INK, 0.7), "hand")
	_prompt("{up_down}   Choose        {confirm}   Bring in        {cancel}   Back" if bringing >= 0 else "{up_down}   Choose        {confirm}   Leave out        {left_right}   Friend        {cancel}   Back")


func _b_move_row(c: Creature, id: String, x: float, y: float, w: float, current: bool, held: bool) -> void:
	var m := GameData.move(id)
	_b_row(x, y, w, 19, current, held)
	_icon(m.type, x + 20, y + 3, 13)
	var n := _t(m.name, x + 37, y, w - 40, 19, 13, BRASS if current else CREAM)
	if id in c.unseen:
		_new_tag(x + 41 + n.get_minimum_size().x, y + 4, BRASS, NAVY)


func _b_trait(id: String, tag: String, y: float, ink: Color) -> void:
	var t := GameData.trait_of(id)
	_t(tag, 328, y, 60, 18, 12, WINE)
	_t(t.name, 370, y - 3, 200, 24, 18, ink, "Baskerville")
	_wrap(t.note, 328, y + 20, 262, 32, 13, ink)


# ------------------------------------------------------------ footer + input

func _footer() -> void:
	var bar := Style.panel(page, Rect2(0, 318, 640, 42))
	keys = Style.label(bar, "", Rect2(28, 4, 584, 34), 19, Style.PAPER, "")
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _prompt(template: String) -> void:
	# The footer is drawn after the page, so wait for it.
	_set_prompt.call_deferred(template)


func _set_prompt(template: String) -> void:
	if is_instance_valid(keys):
		controls.prompt(keys, template)


func _window_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		switch_requested = true


func _tick(_delta: float) -> void:
	if capture or party.is_empty():
		return
	var c: Creature = party[sel]
	var way := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var across := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	var turned := false
	var friend_changed := false
	if switch_requested or Input.is_action_just_pressed("case_file"):
		switch_requested = false
		mode = 1 - mode
		turned = true
	elif Input.is_action_just_pressed("pause"):
		quit()
		return
	elif screen == "party":
		if way:
			sel = posmod(sel + way, party.size())
			friend_changed = true
		elif Input.is_action_just_pressed("confirm"):
			screen = "moves"
			leaving = 0
			bringing = -1
			note = ""
			turned = true
		elif Input.is_action_just_pressed("cancel"):
			quit()
			return
		else:
			return
	else:
		var traits := int(c.traits().size() > 1)
		if way:
			note = ""
			if bringing >= 0:
				bringing = posmod(bringing + way, c.spare().size())
			else:
				leaving = posmod(leaving + way, c.moves.size() + traits)
		elif _on_trait(c) and Input.is_action_just_pressed("confirm"):
			c.choose_trait(_other_trait(c))
			note = "%s will bring %s." % [c.own_name(), GameData.trait_of(c.trait_id).name]
		elif Input.is_action_just_pressed("confirm"):
			if bringing >= 0:
				note = c.swap_move(c.moves[leaving], c.spare()[bringing])
				if note == "":
					c.unseen.erase(c.moves[leaving])
					bringing = -1
			elif c.spare().is_empty():
				note = "%s doesn't know any others yet." % c.own_name()
			else:
				bringing = 0
		elif across and bringing < 0:
			sel = posmod(sel + across, party.size())
			leaving = 0
			note = ""
			friend_changed = true
		elif Input.is_action_just_pressed("cancel"):
			note = ""
			if bringing >= 0:
				bringing = -1
			else:
				screen = "party"
				turned = true
		else:
			return
	_draw()
	Journal.rustle(page, turned or (friend_changed and mode == 0))
	if friend_changed and mode == 1 and bust_node:
		var settle := create_tween_().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		settle.tween_property(bust_node, "position:x", bust_node.position.x, 0.18).from(bust_node.position.x - 14)
		settle.tween_property(bust_node, "modulate:a", 1.0, 0.18).from(0.0)
