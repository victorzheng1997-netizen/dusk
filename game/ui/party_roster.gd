class_name PartyRoster
extends Control
## The party, in the same order as the Switch panel.

const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const LOW := Color("#EE9276")

## The row the cursor is on.
var selected := 0


## A soft gold bar behind the chosen row, beside the portrait.
static func highlight(area: Rect2) -> Control:
	var bar := ColorRect.new()
	bar.color = Color(GOLD, 0.18)
	bar.position = area.position
	bar.size = area.size
	var edge := ColorRect.new()
	edge.color = GOLD
	edge.size = Vector2(2, area.size.y)
	bar.add_child(edge)
	return bar


static func portrait_of(c: Creature) -> Texture2D:
	var mood := "trusting" if c.species_id == "gull" else "neutral"
	var path := "%s/%s_%s.png" % [GameData.speaker(c.species_id).get("portrait_dir", ""), c.species_id, mood]
	return load(path) if ResourceLoader.exists(path) else null


func refresh(party: Array, descriptions: Array[String]) -> void:
	for row in get_children():
		row.free()
	for i in mini(party.size(), DlgRunner.PARTY_MAX):
		var c: Creature = party[i]
		var row := Control.new()
		row.position = Vector2(0, i * 56)
		row.size = Vector2(380, 54)
		row.accessibility_name = "%s  Weak to %s. Resists %s." % [descriptions[i],
			", ".join(TypeChart.met(c, "weak", Game.state.chapter())), ", ".join(TypeChart.met(c, "resists", Game.state.chapter()))]
		add_child(row)
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.size = Vector2(52, 52)
		portrait.texture = portrait_of(c)
		row.add_child(portrait)
		if i == selected:
			row.add_child(highlight(Rect2(54, 0, row.size.x - 54, 52)))
		_text(row, c.own_name(), Rect2(60, 0, 142, 24), CREAM)
		if not c.unseen.is_empty():
			var fresh := ColorRect.new()
			fresh.name = "New"
			fresh.color = GOLD
			fresh.position = Vector2(66 + row.get_child(-1).get_minimum_size().x, 9)
			fresh.size = Vector2(5, 5)
			row.add_child(fresh)
		_text(row, "Lv %d" % c.level, Rect2(204, 0, 68, 24), GOLD)
		_text(row, "HP %d/%d" % [c.hp, c.max_hp()], Rect2(268, 0, 112, 24), CREAM, true)
		var fraction := float(c.hp) / c.max_hp()
		var health := ColorRect.new()
		health.color = Color("#414459")
		health.position = Vector2(60, 24)
		health.size = Vector2(166, 6)
		row.add_child(health)
		var bar := ColorRect.new()
		bar.size = Vector2(roundf(166 * fraction), 6)
		bar.color = LOW if fraction <= 0.25 else GOLD
		health.add_child(bar)
		var growth := ColorRect.new()
		growth.color = Color("#414459")
		growth.position = Vector2(60, 31)
		growth.size = Vector2(166, 2)
		row.add_child(growth)
		var grown := ColorRect.new()
		grown.color = Color("#A0CADA")
		grown.size = Vector2(roundf(166 * c.progress()), 2)
		growth.add_child(grown)
		_text(row, "Weak", Rect2(60, 30, 44, 24), Color("#DBB795"))
		row.add_child(UiArt.weak_strip(c, Vector2(106, 35), 17))
		var condition := "Fainted" if c.fainted() else ""
		_text(row, " / ".join(c.types()) if condition.is_empty() else condition,
			Rect2(230, 29, 150, 24), CREAM if condition.is_empty() else LOW, true)


func _text(row: Control, caption: String, box: Rect2, ink: Color, right := false) -> void:
	var label := Label.new()
	label.text = caption
	label.position = box.position
	label.size = box.size
	preload("res://ui/menu_style.gd").print_type(label, 15)
	label.add_theme_color_override("font_color", ink)
	if right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
