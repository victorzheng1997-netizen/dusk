extends Control
## Rook's page on one person, over the notebook's open spread. The left page
## is who they are and stays put. The right page turns through the notes, one
## section at a time.

const Journal := preload("res://ui/journal.gd")
const Style := preload("res://ui/menu_style.gd")
const Profiles := preload("res://case/profiles.gd")
const PROPS := "res://art/world/props/%s.png"
const LEFT := 24
## Where the left page's facts start and how far down they may go.
const FACTS := Rect2(146, 96, 146, 142)
const RIGHT := 320
const WIDTH := 260
const HEAD := 76
## The lowest a note may reach. The page number sits under it.
const FOOT := 262
const GAP := 6
## A taped card needs this much more room below a line.
const UNDER_TAPE := 5
const POINTS := 12
const FACT := 11
## Literata sets its lines wide. This pulls them back to a hand on ruled paper.
const LEADING := -4
const FADED := Color("#8A7475")
const CARD := Color("#F7EAD0")
const BACKING := Color("#C9B9A6")
## Whoever is talking over Rook's shoulder: a face, and paper for the words.
const VOICES := {"wick": "wick_happy", "kit": "kit_delighted", "ada": "ada_warm"}

var id := ""
## The right-hand page showing, counted through every section.
var spread := 0
var _page := {}
## One per right-hand page: {section, notes, sheet}.
var _pages: Array[Dictionary] = []
var _tabs: Array[Panel] = []
var _number: Label
## The size of the notes. Larger ones run over more pages.
var _points := POINTS


## Words in Rook's hand, with a line through each row once they're crossed out.
class Words extends Control:
	var struck := false
	var ink: Color
	var lines := TextParagraph.new()

	func _init(said: String, width: float, points: int, color: Color, crossed := false) -> void:
		ink = FADED if crossed else color
		struck = crossed
		lines.width = width
		lines.line_spacing = LEADING
		lines.add_string(said, Journal.HAND, points)
		size = Vector2(ceilf(lines.get_size().x), ceilf(lines.get_size().y))
		set_meta("solid", true)  # For GrowText, so labels keep off it.

	func _draw() -> void:
		lines.draw(get_canvas_item(), Vector2.ZERO, ink)
		if not struck:
			return
		var y := 0.0
		for i in lines.get_line_count():
			var line := lines.get_line_size(i)
			draw_rect(Rect2(-1, roundf(y + line.y * 0.56), lines.get_line_width(i) + 2, 1), Journal.WINE)
			y += line.y + LEADING


## Opens on the first page with something new.
func open(person: String) -> void:
	id = person
	_page = Profiles.page(id, Game.state)
	for child in get_children():
		child.free()
	var book := Journal.new(self)
	_finish_binding(book)
	_who(book)
	_points = Tv.pt(POINTS)
	while not _lay_out() and _points > POINTS:
		_points -= 1
	_section_tabs(book)
	_number = book.text("", RIGHT, 264, WIDTH + 2, 12, Journal.WINE)
	Style.print_type(_number, 12)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spread = maxi(0, _pages.find_custom(func(p): return p.notes.any(func(n): return n.fresh)))
	show()
	_show_sheet()


func spreads() -> int:
	return _pages.size()


## Turns the page. False at either end.
func turn(step: int) -> bool:
	if spread + step < 0 or spread + step >= _pages.size():
		return false
	spread += step
	_show_sheet()
	return true


## The notes on the page showing.
func notes() -> Array:
	return _pages[spread].notes


func _show_sheet() -> void:
	for i in _pages.size():
		_pages[i].sheet.visible = i == spread
	Profiles.mark_read(notes(), Game.state)
	_number.text = "%d / %d" % [spread + 1, _pages.size()] if _pages.size() > 1 else ""
	for i in _tabs.size():
		var on: bool = i == _pages[spread].section
		var paper := _box(Journal.WINE if on else Color("#E3CDAE"), Journal.WINE if on else Journal.RULE, 3)
		_tabs[i].add_theme_stylebox_override("panel", paper)
		_tabs[i].get_node("Name").add_theme_color_override("font_color", Journal.CREAM if on else Journal.WINE)
		_tabs[i].get_node("News").visible = _page.sections[i].notes.any(
				func(n): return n.fresh and not Game.state.notes_read.has(n.key))


# The left page ---------------------------------------------------------------

func _who(book: Journal) -> void:
	Style.print_type(book.text(_page.title, LEFT, 46, 268, 30, Journal.INK), 27, "Baskerville")
	Style.print_type(book.text(_page.relation, LEFT + 1, 75, 268, 14, Journal.WINE), 13)
	var photo := _paper(Vector2(108, 114), Color("#FBF3E2"), -3)
	photo.position = Vector2(LEFT + 3, 100)
	add_child(photo)
	photo.add_child(_face(_page.bust, Rect2(6, 6, 96, 96), _page.tone))
	_tape(photo, Vector2(39, -4), 4)
	_things()
	var points := Tv.pt(FACT)
	while points > FACT and _facts_height(points) > FACTS.size.y:
		points -= 1
	var y := FACTS.position.y
	for fact in _page.facts:
		if fact.label != "":
			var label := book.text(fact.label.to_upper(), int(FACTS.position.x), int(y), int(FACTS.size.x), 9, Journal.WINE)
			Style.print_type(label, points - 2, "Baskerville", 1)
			y += points + 1
		else:
			y -= 5
		var said := Words.new(fact.text, FACTS.size.x, points, Journal.INK, fact.struck)
		said.position = Vector2(FACTS.position.x, y)
		said.set_meta("fact", true)
		add_child(said)
		y += said.size.y + 4
	if _page.knows.is_empty():
		return
	Style.print_type(book.text("KNOWS", LEFT + 1, 249, 48, 9, Journal.WINE), 9, "Baskerville", 1)
	var x := 76
	for friend in _page.knows:
		add_child(_face(friend.bust, Rect2(x, 242, 24, 24), BACKING, 1.3))
		var called := book.text(friend.name, x - 6, 266, 36, 9, Journal.INK, true)
		Style.print_type(called, 9)
		x += 34


func _facts_height(points: int) -> float:
	var y := 0.0
	for fact in _page.facts:
		var said := Words.new(fact.text, FACTS.size.x, points, Journal.INK)
		y += (points + 1.0 if fact.label != "" else -5.0) + said.size.y + 4
		said.free()
	return y


## A couple of things that belong to them, at the foot of the photo.
func _things() -> void:
	var things: Array = _page.props.map(_thing)
	var wide := -8.0
	for t in things:
		wide += t.size.x + 8
	var x := roundf(LEFT + 58 - wide / 2)
	for t in things:
		t.position = Vector2(x, 238 - t.size.y)
		x += t.size.x + 8
		add_child(t)


# The right page --------------------------------------------------------------

## Every section starts a page. A group never splits across two, and a
## section's pages come out about as full as each other. False if a group is
## too tall for a page.
func _lay_out() -> bool:
	for p in _pages:
		if is_instance_valid(p.sheet):
			p.sheet.free()
	_pages.clear()
	var fits := true
	for i in _page.sections.size():
		var groups := _together(_page.sections[i].notes)
		var stacks: Array = groups.map(_pieces)
		var tall: Array = stacks.map(_height)
		var room := FOOT - HEAD
		fits = fits and tall.max() <= room
		var fewest := _breaks(tall, room).size()
		while room > tall.max() and _breaks(tall, room - 1).size() == fewest:
			room -= 1
		var breaks := _breaks(tall, room)
		var y := HEAD
		for g in groups.size():
			if g in breaks:
				var sheet := Control.new()
				add_child(sheet)
				_pages.append({"section": i, "notes": [], "sheet": sheet})
				y = HEAD
			elif stacks[g][0].has_meta("card"):
				y += UNDER_TAPE
			for piece: Control in stacks[g]:
				piece.position = Vector2(RIGHT, y)
				_pages[-1].sheet.add_child(piece)
				y += int(piece.size.y + piece.get_meta("after"))
			_pages[-1].notes.append_array(groups[g])
	return fits


func _height(stack: Array) -> int:
	var tall := 0
	for piece: Control in stack:
		tall += int(piece.size.y + piece.get_meta("after"))
	return tall + (UNDER_TAPE if stack[0].has_meta("card") else 0)


## Which groups start a new page when each page has this much room.
func _breaks(tall: Array, room: int) -> Array[int]:
	var out: Array[int] = []
	var left := -1
	for g in tall.size():
		if left < tall[g]:
			out.append(g)
			left = room
		left -= tall[g]
	return out


## An answer stays with the line it answers, and a correction with the line
## it corrects.
func _together(notes_in: Array) -> Array:
	var groups := []
	for n in notes_in:
		if not groups.is_empty() and (n.who != "rook" or groups[-1][-1].struck):
			groups[-1].append(n)
		else:
			groups.append([n])
	return groups


## A group as things to lay down the page: a line of its own, or a taped card
## for a story or a correction, then whatever was said about it.
func _pieces(group: Array) -> Array[Control]:
	var own := group.filter(func(n): return n.who == "rook")
	var out: Array[Control] = []
	out.append(_card(own) if own[0].struck or own[0].title != "" else _line(own[0]))
	for n in group:
		if n.who != "rook":
			out[-1].set_meta("after", 3)
			out.append(_remark(n))
	return out


func _line(n: Dictionary) -> Control:
	var c := Control.new()
	var said := Words.new(n.text, WIDTH - 10, _points, Journal.INK)
	said.position.x = 10
	c.add_child(said)
	c.add_child(_dot(Vector2(0, 7), Journal.ROSE if n.fresh else Journal.DUST))
	c.size = Vector2(WIDTH, said.size.y)
	c.set_meta("after", GAP)
	return c


func _card(own: Array) -> Control:
	var body: Array[Control] = []
	var y := 9.0
	var thing: Control = _thing(own[0].prop) if own[0].prop != "" else null
	var wide := WIDTH - 24.0 - (thing.size.x + 8 if thing else 0.0)
	if own[0].title != "":
		var title := Label.new()
		title.text = own[0].title
		Style.print_type(title, 15, "Baskerville")
		title.add_theme_color_override("font_color", Journal.WINE)
		title.position = Vector2(11, 6)
		body.append(title)
		y = 27
	for n in own:
		var said := Words.new(n.text, wide, _points, Journal.INK, n.struck)
		said.position = Vector2(11, y)
		body.append(said)
		y += said.size.y + 2
	if thing:
		y = maxf(y, thing.size.y + 14)
		thing.position = Vector2(WIDTH - 13 - thing.size.x, roundf((y + 7 - thing.size.y) / 2))
		body.append(thing)
	var card := _paper(Vector2(WIDTH, y + 7), CARD, 0.6 if own[0].title != "" else -0.6)
	for b in body:
		card.add_child(b)
	if own.any(func(n): return n.fresh):
		card.add_child(_dot(Vector2(WIDTH - 10, 6), Journal.ROSE))
	_tape(card, Vector2(WIDTH / 2.0 - 15, -5), -3)
	card.set_meta("after", GAP + 3)
	card.set_meta("card", true)
	return card


func _remark(n: Dictionary) -> Control:
	var c := Control.new()
	c.add_child(_face(VOICES[n.who], Rect2(10, 0, 28, 28), Color("#C9A9A0"), 1.35))
	var said := Words.new("“%s”" % n.text, WIDTH - 62, _points, Journal.ROSE)
	var bubble := Panel.new()
	bubble.size = Vector2(said.size.x + 18, maxf(24, said.size.y + 6))
	bubble.position = Vector2(43, maxf(0, (28 - bubble.size.y) / 2))
	bubble.add_theme_stylebox_override("panel", _box(Color("#F6DCCB"), Color("#BC7279"), 6))
	said.position = Vector2(9, 3)
	bubble.add_child(said)
	c.add_child(bubble)
	c.size = Vector2(43 + bubble.size.x, maxf(28, bubble.size.y))
	c.set_meta("after", GAP)
	return c


func _section_tabs(book: Journal) -> void:
	_tabs.clear()
	var x := 315
	for part in _page.sections:
		var l := book.text(part.title, 0, 0, 10, 15, Journal.WINE, true)
		Style.print_type(l, 11)
		l.name = "Name"
		var tab := book.panel(x, 48, int(l.get_minimum_size().x) + 14, 19, Journal.CREAM, Journal.RULE)
		l.reparent(tab, false)
		l.size = tab.size
		var news := _dot(Vector2(tab.size.x - 6, 3), Journal.ROSE)
		news.name = "News"
		tab.add_child(news)
		_tabs.append(tab)
		x += int(tab.size.x) + 2


# Paper, tape and pictures ----------------------------------------------------

func _box(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = false
	return s


## A piece of paper lying slightly crooked on the page.
func _paper(area: Vector2, tint: Color, turned: float) -> Panel:
	var p := Panel.new()
	p.size = area
	p.pivot_offset = area / 2
	p.rotation_degrees = turned
	var s := _box(tint, tint.darkened(0.16), 1)
	s.shadow_color = Color(Journal.INK, 0.24)
	s.shadow_size = 1
	s.shadow_offset = Vector2(1, 2)
	p.add_theme_stylebox_override("panel", s)
	return p


func _tape(on: Control, at: Vector2, turned: float) -> void:
	var t := ColorRect.new()
	t.color = Color("#E9C98F", 0.78)
	t.position = at
	t.size = Vector2(30, 10)
	t.rotation_degrees = turned
	on.add_child(t)


func _dot(at: Vector2, ink: Color) -> ColorRect:
	var d := ColorRect.new()
	d.color = ink
	d.position = at
	d.size = Vector2(4, 4)
	return d


func _face(bust: String, area: Rect2, tone: Color, zoom := 1.0) -> Panel:
	var frame := Panel.new()
	frame.position = area.position
	frame.size = area.size
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", _box(tone, tone, 2))
	var art := TextureRect.new()
	art.texture = load("res://art/busts/%s.png" % bust)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.size = area.size * zoom
	art.position = Vector2((area.size.x - art.size.x) / 2, 0)
	frame.add_child(art)
	return frame


## A prop from the world at its own size, trimmed, with a shadow under it.
func _thing(prop: String) -> Control:
	var whole: Texture2D = load(PROPS % prop)
	var cut := AtlasTexture.new()
	cut.atlas = whole
	cut.region = whole.get_image().get_used_rect()
	var c := Control.new()
	c.size = cut.region.size
	for shadow in [true, false]:
		var art := TextureRect.new()
		art.texture = cut
		art.texture_filter = TEXTURE_FILTER_NEAREST
		art.size = c.size
		if shadow:
			art.position = Vector2(2, 2)
			art.modulate = Color(0.15, 0.1, 0.12, 0.25)
		c.add_child(art)
	return c


## The notebook's binding stops above the evidence slots, which aren't here.
func _finish_binding(book: Journal) -> void:
	var ink := Journal.INK
	book.wash(285, 245, 29, 38, [Color(ink, 0), Color(ink, 0.13), Color(ink, 0.47), Color(ink, 0.19), Color(ink, 0)], [0, 0.3, 0.49, 0.65, 1])
	for y in [242, 265]:
		book.rect(295, y, 9, 3, Color(ink, 0.68))
		book.rect(296, y, 7, 1, Journal.DUST)
