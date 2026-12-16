extends Control
## The friends who are resting, on the right page while trading places.
## Scrolls past ROWS.

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
const ROWS := 4
const ROW := 36

## The row the cursor is on, or -1 while it's on the party.
var selected := -1

var _friends: Array = []


func refresh(friends: Array, index := selected) -> void:
	_friends = friends
	selected = index
	for row in get_children():
		row.free()
	var first := clampi(selected - 2, 0, maxi(0, friends.size() - ROWS))
	for i in range(first, mini(first + ROWS, friends.size())):
		var c: Creature = friends[i]
		var row := Control.new()
		row.position = Vector2(0, (i - first) * ROW)
		row.size = Vector2(size.x, ROW - 2)
		add_child(row)
		if i == selected:
			row.add_child(PartyRoster.highlight(Rect2(Vector2.ZERO, row.size)))
		row.add_child(PartyRoster.framed(c, Vector2(6, 1), 34))
		for part: Array in [[c.own_name(), -1, 16, Journal.INK, "Baskerville"], ["Lv %d" % c.level, 0, 12, Journal.WINE, "Gill Sans"]]:
			var label := Label.new()
			label.text = part[0]
			label.position = Vector2(48 if part[1] < 0 else size.x - 50, part[1])
			label.size = Vector2(120 if part[1] < 0 else 46, 20)
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if part[1] >= 0:
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			Style.print_type(label, part[2], part[4])
			label.add_theme_color_override("font_color", part[3])
			row.add_child(label)
		var tag := Label.new()
		tag.text = "Weak"
		tag.position = Vector2(48, 16)
		tag.size = Vector2(34, 13)
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Style.print_type(tag, 11)
		tag.add_theme_color_override("font_color", Journal.WINE)
		row.add_child(tag)
		row.add_child(UiArt.weak_strip(c, Vector2(52 + tag.get_minimum_size().x, 23), 11))
	if friends.size() > ROWS:
		var count := Label.new()
		count.text = "%d of %d" % [maxi(selected, 0) + 1, friends.size()]
		count.position = Vector2(size.x - 60, ROWS * ROW)
		count.size = Vector2(60, 14)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Style.print_type(count, 11)
		count.add_theme_color_override("font_color", Journal.WINE)
		add_child(count)


func move(d: int) -> void:
	refresh(_friends, posmod(selected + d, _friends.size()))
