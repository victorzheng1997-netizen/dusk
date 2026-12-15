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


## What a move does, in words. A hit says first whether it's physical or
## elemental, which decides the stats it uses (and some traits).
const KINDS := {"physical": "Physical. ", "focus": "Elemental. "}


static func about(m: Dictionary, note := "") -> String:
	return (KINDS.get(m.get("category", ""), "") + (note if note != "" else str(m.get("note", "")))).strip_edges()


## What an enemy's next move looks like: its type if it's a hit, or what it does.
static func plan_icon(m: Dictionary) -> Texture2D:
	if m.get("then", "") != "":
		return type_icon(GameData.move(m.then).type)
	var does: String = {"Braced": "guard", "Asleep": "sleep", "Shaken": "weaken"}.get(m.get("self", m.get("gives", "")), "") if m.category == "status" else ""
	var p := DIR + "plan_%s.png" % does
	return load(p) if does != "" and ResourceLoader.exists(p) else type_icon(m.type)


## Faded, with a line through it: a type that does little.
static func cross_out(icon: Control) -> void:
	icon.self_modulate = Color(1, 1, 1, 0.5)
	var slash := Line2D.new()
	slash.points = [Vector2(1, icon.size.y - 1), Vector2(icon.size.x - 1, 1)]
	slash.width = 1.5
	slash.default_color = Color("#F3E5CC")
	icon.add_child(slash)


## What a friend is weak to, then what it resists, crossed out.
static func weak_strip(c: Creature, at: Vector2, icon_size: float) -> Control:
	var strip := Control.new()
	strip.name = "Weak"
	strip.position = at
	var x := 0.0
	for list in ["weak", "resists"]:
		for type: String in TypeChart.met(c, list, Game.state.chapter()):
			var icon := TextureRect.new()
			icon.name = type
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			icon.texture = type_icon(type)
			icon.size = Vector2.ONE * icon_size
			icon.position.x = x + (3 if list == "resists" else 0)
			strip.add_child(icon)
			strip.size = Vector2(icon.position.x + icon_size, icon_size)
			if list == "resists":
				cross_out(icon)
			x += icon_size + 2
	return strip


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
