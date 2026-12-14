extends RefCounted
## Shared ink, spacing and focus treatment on the 640 x 360 canvas.

const PAPER := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const MUTED := Color("#DBB795")
const INK := Color("#141725")


## Use installed faces without distributing system font files. Only menu
## labels opt in, so dialogue, the wordmark and key prompts keep their fonts.
static var _faces := {}


static func face(family: String, tracking := 0) -> Font:
	var key := family + str(tracking)
	if not _faces.has(key):
		var base: Font = ThemeDB.fallback_font
		if family in OS.get_system_fonts():
			var system := SystemFont.new()
			system.font_names = PackedStringArray([family])
			base = system
		elif family == "Baskerville":
			base = preload("res://ui/fonts/Literata.ttf")
		var font := FontVariation.new()
		font.base_font = base
		font.spacing_glyph = tracking
		_faces[key] = font
	return _faces[key]


static func print_type(l: Label, points: int, family := "Gill Sans", tracking := 0) -> Label:
	l.add_theme_font_override("font", face(family, tracking))
	l.add_theme_font_size_override("font_size", points)
	return l


static func pause_heading(l: Label, points: int) -> void:
	print_type(l, points, "DIN Condensed", 1)
	l.uppercase = true
	l.position.y += 3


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


static func label(parent: Node, words: String, area: Rect2, points := 15, ink := PAPER, family := "Gill Sans") -> Label:
	var l := Label.new()
	l.text = words
	l.position = area.position
	l.size = area.size
	if family != "":
		print_type(l, points, family)
	else:
		l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func row(l: Label, current: bool, locked: bool, extent: Vector2, points := 15) -> void:
	l.custom_minimum_size = extent
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	print_type(l, points)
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
