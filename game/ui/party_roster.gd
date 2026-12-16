class_name PartyRoster
extends Control
## The party on the left page of the journal, in the same order as the Switch
## panel. A ribbon sticks out of the cover beside the chosen friend.

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const LOW := Color("#EE9276")
const ROW := 47
const WIDTH := 224
## How far left of a row the cover's edge is.
const COVER := 32

## The row the cursor is on.
var selected := 0


## A soft wine wash behind a chosen row on paper.
static func highlight(area: Rect2) -> Control:
	var bar := ColorRect.new()
	bar.color = Color(Journal.ROSE, 0.13)
	bar.position = area.position
	bar.size = area.size
	var edge := ColorRect.new()
	edge.color = Journal.ROSE
	edge.size = Vector2(2, area.size.y)
	bar.add_child(edge)
	return bar


## A wine ribbon, 16 by 18, cut into a swallowtail on its left.
static func ribbon_tab() -> Node2D:
	var ribbon := Polygon2D.new()
	ribbon.name = "Ribbon"
	ribbon.polygon = PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(16, 18), Vector2(0, 18), Vector2(5, 9)])
	ribbon.color = Journal.ROSE
	for line in [[2, Color("#BC7279")], [15, Journal.WINE]]:
		var thread := Polygon2D.new()
		thread.polygon = PackedVector2Array([Vector2(2, line[0]), Vector2(15, line[0]), Vector2(15, line[0] + 1), Vector2(2, line[0] + 1)])
		thread.color = line[1]
		ribbon.add_child(thread)
	return ribbon


static func portrait_of(c: Creature) -> Texture2D:
	var mood := "trusting" if c.species_id == "gull" else "neutral"
	var path := "%s/%s_%s.png" % [GameData.speaker(c.species_id).get("portrait_dir", ""), c.species_id, mood]
	return load(path) if ResourceLoader.exists(path) else null


## A small "NEW" label, so a marker never has to be guessed at. The pill is
## drawn behind the word, so the word's line height never stretches it.
static func new_tag(at: Vector2, fill := Journal.WINE, ink := Journal.CREAM) -> Panel:
	var pill := Panel.new()
	pill.name = "New"
	pill.position = at
	pill.size = Vector2(28, 12)
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(2)
	s.anti_aliasing = false
	pill.add_theme_stylebox_override("panel", s)
	var word := Label.new()
	word.text = "NEW"
	Style.print_type(word, 9)
	word.add_theme_color_override("font_color", ink)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.add_child(word)
	word.size = Vector2(28, 12)
	word.position.y = roundf((12 - word.size.y) / 2) + 1
	return pill


## A painted portrait on a pale card, faded once they've fainted. The card
## sits behind the portrait, so the portrait stays the first thing in a row.
static func framed(c: Creature, at: Vector2, side: float) -> TextureRect:
	var face := TextureRect.new()
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.texture = Journal.bust(c.species_id, true)
	if not face.texture:
		face.texture = portrait_of(c)
	face.position = at + Vector2.ONE
	face.size = Vector2(side - 2, side - 2)
	face.flip_h = c.species_id == "tinclaw"
	if c.fainted():
		face.self_modulate = Color(1, 1, 1, 0.45)
	var card := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#E9D8BA")
	s.border_color = Journal.RULE
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.anti_aliasing = false
	card.add_theme_stylebox_override("panel", s)
	card.position = -Vector2.ONE
	card.size = Vector2(side, side)
	card.show_behind_parent = true
	face.add_child(card)
	return face


func refresh(party: Array, descriptions: Array[String]) -> void:
	for row in get_children():
		row.free()
	for i in mini(party.size(), DlgRunner.PARTY_MAX):
		var c: Creature = party[i]
		var row := Panel.new()
		row.position = Vector2(0, i * ROW)
		row.size = Vector2(WIDTH, ROW - 1)
		row.accessibility_name = "%s  Weak to %s. Resists %s." % [descriptions[i],
			", ".join(TypeChart.met(c, "weak", Game.state.chapter())), ", ".join(TypeChart.met(c, "resists", Game.state.chapter()))]
		var wash := StyleBoxFlat.new()
		wash.bg_color = Color(Journal.ROSE, 0.13) if i == selected else Color.TRANSPARENT
		wash.border_color = Journal.ROSE
		wash.border_width_left = 2 if i == selected else 0
		row.add_theme_stylebox_override("panel", wash)
		add_child(row)
		var face := framed(c, Vector2(6, 2), 40)
		row.add_child(face)
		if i == selected:
			# Out past the cover's edge, beside the row. It hangs off the
			# portrait so the row keeps to its own box.
			var ribbon := ribbon_tab()
			ribbon.position = Vector2(-COVER, 13) - face.position
			face.add_child(ribbon)
		var who := _text(row, c.own_name(), Rect2(56, 0, 112, 22), 18, Journal.INK, "Baskerville")
		if not c.unseen.is_empty():
			row.add_child(new_tag(Vector2(62 + who.get_minimum_size().x, 6)))
		_text(row, "Lv %d" % c.level, Rect2(168, 1, 52, 20), 13, Journal.WINE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var fraction := float(c.hp) / c.max_hp()
		_bar(row, Rect2(56, 24, 106, 4), fraction, Color("#38605C") if fraction > 0.25 else Journal.WINE, Color(Journal.DUST, 0.9))
		_bar(row, Rect2(56, 30, 106, 1), c.progress(), Color("#6F8C9A"), Color(Journal.RULE, 0.6))
		var tag := _text(row, "Weak", Rect2(56, 23, 34, 23), 11, Journal.WINE)
		row.add_child(UiArt.weak_strip(c, Vector2(60 + tag.get_minimum_size().x, 33), 11))
		_text(row, "Fainted" if c.fainted() else "%d / %d" % [c.hp, c.max_hp()], Rect2(148, 18, 72, 16), 12,
			Journal.WINE if fraction > 0.25 else Journal.ROSE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _bar(row: Control, area: Rect2, fraction: float, fill: Color, track: Color) -> void:
	var back := ColorRect.new()
	back.color = track
	back.position = area.position
	back.size = area.size
	row.add_child(back)
	if fraction > 0:
		var bar := ColorRect.new()
		bar.color = fill
		bar.size = Vector2(maxf(1, roundf(area.size.x * fraction)), area.size.y)
		back.add_child(bar)


func _text(row: Control, caption: String, box: Rect2, points: int, ink: Color, family := "Gill Sans") -> Label:
	var label := Label.new()
	label.text = caption
	label.position = box.position
	label.size = box.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Style.print_type(label, points, family)
	label.add_theme_color_override("font_color", ink)
	row.add_child(label)
	return label
