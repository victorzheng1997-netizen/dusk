class_name UiArt
extends RefCounted
## Dusk's painted UI pieces: nine-slice frames, the menu cursor and type icons.

const DIR := "res://art/ui/"
const MARGINS := {"dialogue_frame": 6, "menu_frame": 6, "battle_panel": 6, "paper_frame": 6, "nameplate": 5}


static func frame(name: String) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(DIR + name + ".png")
	var m: int = MARGINS[name]
	s.set_texture_margin_all(m)
	s.set_content_margin_all(m)
	return s


static func type_icon(type: String) -> Texture2D:
	var p := DIR + "type_%s.png" % type.to_lower()
	return load(p) if ResourceLoader.exists(p) else null


## Menu rows keep a 16 px gutter on the left; the selected row shows the
## painted cursor there.
static func set_cursor(label: Label, on: bool) -> void:
	if not label.has_theme_stylebox_override("normal"):
		var gutter := StyleBoxEmpty.new()
		gutter.content_margin_left = 16
		label.add_theme_stylebox_override("normal", gutter)
	var c: TextureRect = label.get_node_or_null("Cursor")
	if on and c == null:
		c = TextureRect.new()
		c.name = "Cursor"
		c.texture = load(DIR + "cursor.png")
		c.position = Vector2(0, 5)
		c.scale = Vector2(2, 2)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_child(c)
	elif not on and c != null:
		c.free()
