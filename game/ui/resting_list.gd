extends Control
## The friends who are resting, beside the party. Scrolls past ROWS.

const ROWS := 5
const ROW := 38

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
			row.add_child(PartyRoster.highlight(Rect2(39, 1, row.size.x - 39, 34)))
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.position = Vector2(4, 1)
		portrait.size = Vector2(34, 34)
		portrait.texture = PartyRoster.portrait_of(c)
		row.add_child(portrait)
		for part: Array in [[c.own_name(), 0, PartyRoster.CREAM], ["Lv %d" % c.level, 16, PartyRoster.GOLD]]:
			var label := Label.new()
			label.text = part[0]
			label.position = Vector2(46, part[1] - 2)
			preload("res://ui/menu_style.gd").print_type(label, 13)
			label.add_theme_color_override("font_color", part[2])
			row.add_child(label)
		row.add_child(UiArt.weak_strip(c, Vector2(96, 18), 14))


func move(d: int) -> void:
	refresh(_friends, posmod(selected + d, _friends.size()))
