extends Control
## A read-only party view. Keep the same order as the Switch panel.

const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const LOW := Color("#EE9276")


func refresh(party: Array, descriptions: Array[String]) -> void:
	for row in get_children():
		row.free()
	for i in mini(party.size(), DlgRunner.PARTY_MAX):
		var c: Creature = party[i]
		var row := Control.new()
		row.position = Vector2(0, i * 56)
		row.size = Vector2(380, 54)
		row.accessibility_name = descriptions[i]
		add_child(row)
		var mood := "trusting" if c.species_id == "gull" else "neutral"
		var path := "%s/%s_%s.png" % [GameData.speaker(c.species_id).get("portrait_dir", ""), c.species_id, mood]
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.size = Vector2(52, 52)
		if ResourceLoader.exists(path):
			portrait.texture = load(path)
		row.add_child(portrait)
		_text(row, c.display_name(), Rect2(60, 0, 142, 24), CREAM)
		_text(row, "Lv %d" % c.level, Rect2(204, 0, 68, 24), GOLD)
		_text(row, "HP %d/%d" % [c.hp, c.max_hp()], Rect2(268, 0, 112, 24), CREAM, true)
		var fraction := float(c.hp) / c.max_hp()
		var health := ColorRect.new()
		health.color = Color("#414459")
		health.position = Vector2(60, 34)
		health.size = Vector2(166, 8)
		row.add_child(health)
		var bar := ColorRect.new()
		bar.size = Vector2(roundf(166 * fraction), 8)
		bar.color = LOW if fraction <= 0.25 else GOLD
		health.add_child(bar)
		var condition := "Fainted" if c.fainted() else c.status
		_text(row, " / ".join(c.types()) if condition.is_empty() else condition,
			Rect2(230, 26, 150, 24), CREAM if condition.is_empty() else LOW, true)


func _text(row: Control, caption: String, box: Rect2, ink: Color, right := false) -> void:
	var label := Label.new()
	label.text = caption
	label.position = box.position
	label.size = box.size
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", ink)
	if right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
