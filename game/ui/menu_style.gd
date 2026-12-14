extends RefCounted
## Shared ink, spacing and focus treatment on the 640 x 360 canvas.

const PAPER := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const MUTED := Color("#DBB795")
const INK := Color("#141725")


static func box(fill: Color, edge := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_content_margin_all(0)
	return style


static func panel(parent: Node, area: Rect2) -> Panel:
	var p := Panel.new()
	p.position = area.position
	p.size = area.size
	p.add_theme_stylebox_override("panel", box(Color(INK, 0.94), Color("#54566F"), 1))
	parent.add_child(p)
	return p


static func rule(parent: Node, area: Rect2, ink := Color("#414355")) -> ColorRect:
	var line := ColorRect.new()
	line.position = area.position
	line.size = area.size
	line.color = ink
	parent.add_child(line)
	return line


static func label(parent: Node, words: String, area: Rect2, points := 20, ink := PAPER) -> Label:
	var l := Label.new()
	l.text = words
	l.position = area.position
	l.size = area.size
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func row(l: Label, current: bool, locked: bool, extent: Vector2, points := 21) -> void:
	l.custom_minimum_size = extent
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", points)
	l.modulate = Color.WHITE
	l.add_theme_color_override("font_color", Color("#90808A") if locked else (GOLD if current else PAPER))
	var style := box(Color("#314655") if current else Color.TRANSPARENT)
	style.content_margin_left = 21
	if current:
		style.border_color = GOLD
		style.border_width_left = 2
	l.add_theme_stylebox_override("normal", style)
	UiArt.set_cursor(l, current)
	if current:
		l.get_node("Cursor").position = Vector2(5, floorf((extent.y - 10) / 2))
