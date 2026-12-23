class_name KeyRow
extends HBoxContainer
## A prompt with each button on its own small cap: "[J] Select   [K] Back".
##
## Controls.prompt puts one inside any label whose words mention a button. The
## label keeps the plain text, for its size and for anyone who reads it, but
## draws none of it.

const TOKEN := "\\{(\\w+)\\}"
const INK := Color("#1B1E2F")
const FACE := Color("#DBB795")
## Between a cap and its word, and between one prompt and the next.
const NEAR := 5
const APART := 16
## Prompts with no typeface of their own, in the menus' bottom bar.
const POINTS := 14
const SMALLEST := 10

static var _tokens := RegEx.create_from_string(TOKEN)

var _label: Label


## A lone button already sits on a cap its owner drew.
static func wanted(template: String) -> bool:
	var found := _tokens.search(template)
	return found != null and found.get_string() != template.strip_edges()


## One button's cap. Fights and the prompt over someone's head use it too.
static func cap(action: String, points: int) -> Label:
	assert(Buttons.names(false, false).has(action), "no such button: " + action)
	var l := Label.new()
	l.add_theme_font_override("font", DialogueBox.type_face(DialogueBox.FONT, 640))
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_stylebox_override("normal", face())
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Controls.prompt(l, "{%s}" % action)
	return l


static func face() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = FACE
	box.set_corner_radius_all(3)
	box.content_margin_left = 5
	box.content_margin_right = 5
	return box


func _init(label: Label) -> void:
	_label = label
	name = "Keys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	grow_vertical = Control.GROW_DIRECTION_BOTH
	# Its owner may line it up or give it a panel after writing the words.
	label.draw.connect(_follow)


func write(template: String) -> void:
	var plain := not _label.has_theme_font_override("font")
	var points := Tv.pt(POINTS) if plain else _label.get_theme_font_size("font_size")
	_lay(template, points, APART)
	# The longest rows only just fit the bar at their usual size.
	while plain and points > SMALLEST and _label.size.x > 1.0 and get_combined_minimum_size().x > _label.size.x:
		points -= 1
		_lay(template, points, NEAR * 2)


## Another controller's button names can be longer, and so can the player's own.
func fit_again() -> void:
	write(_label.get_meta(Controls.PROMPTS))


func _lay(template: String, points: int, apart: int) -> void:
	for c in get_children():
		c.free()
	var plain := not _label.has_theme_font_override("font")
	var font := DialogueBox.type_face(DialogueBox.FONT) if plain else _label.get_theme_font("font")
	var from := 0
	var after_cap := false
	for found in _tokens.search_all(template):
		_word(template.substr(from, found.get_start() - from), after_cap, font, points, apart)
		add_child(cap(found.get_string(1), points - 1))
		after_cap = true
		from = found.get_end()
	_word(template.substr(from), after_cap, font, points, apart)
	_follow()


func _word(words: String, after_cap: bool, font: Font, points: int, apart: int) -> void:
	var said := words.strip_edges()
	if after_cap and words != "":
		_gap(NEAR)
	if said != "":
		var l := Label.new()
		l.text = said
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", points)
		# self_modulate stops at the label, so its tint is passed on here.
		l.add_theme_color_override("font_color", _label.get_theme_color("font_color") * _label.self_modulate)
		l.add_theme_color_override("font_outline_color", _label.get_theme_color("font_outline_color"))
		l.add_theme_color_override("font_shadow_color", _label.get_theme_color("font_shadow_color"))
		for constant in ["shadow_offset_x", "shadow_offset_y", "shadow_outline_size", "outline_size"]:
			l.add_theme_constant_override(constant, _label.get_theme_constant(constant))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(l)
		# "Hold [R2] to run" is one sentence. Wider spacing starts a new prompt.
		_gap(apart if words.ends_with("  ") else NEAR)


func _gap(width: int) -> void:
	var space := Control.new()
	space.custom_minimum_size.x = width
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(space)


func _follow() -> void:
	match _label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			alignment = BoxContainer.ALIGNMENT_CENTER
			grow_horizontal = Control.GROW_DIRECTION_BOTH
		HORIZONTAL_ALIGNMENT_RIGHT:
			alignment = BoxContainer.ALIGNMENT_END
			grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_:
			alignment = BoxContainer.ALIGNMENT_BEGIN
			grow_horizontal = Control.GROW_DIRECTION_END
	var panel := _label.get_theme_stylebox("normal")
	offset_left = panel.get_margin(SIDE_LEFT)
	offset_right = -panel.get_margin(SIDE_RIGHT)
