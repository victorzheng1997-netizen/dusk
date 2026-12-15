class_name StatsCard
extends Control
## The highlighted friend beside the party list: a plain sentence about what
## they're good at, then their stats. Who is resting at Ada's goes underneath.

const Style := preload("res://ui/menu_style.gd")
const ROW := 26


func _init() -> void:
	position = Vector2(440, 16)
	size = Vector2(184, 278)


func show_friend(c: Creature, resting: Array = []) -> void:
	for child in get_children():
		child.free()
	var panel := Style.panel(self, Rect2(Vector2.ZERO, size))
	Style.label(panel, c.own_name(), Rect2(12, 4, 110, 34), 21, Style.GOLD, "Baskerville")
	Style.label(panel, "Lv %d" % c.level, Rect2(110, 8, 62, 30), 15, Style.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(panel, Rect2(12, 38, 160, 1))
	_wrapped(panel, sentence(c), Rect2(12, 44, 160, 56), 14, Style.PAPER).name = "Sentence"
	Style.rule(panel, Rect2(12, 102, 160, 1))
	var y := 106.0
	for key in Creature.STAT_NAMES:
		Style.label(panel, Creature.STAT_NAMES[key], Rect2(12, y, 124, 22), 14, Style.MUTED)
		var number := Style.label(panel, str(c.stat(key)), Rect2(136, y, 36, 22), 15, Style.GOLD)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.name = key
		y += ROW
	if not resting.is_empty():
		Style.rule(panel, Rect2(12, 240, 160, 1))
		var names := ", ".join(resting.map(func(r: Creature): return r.own_name()))
		_wrapped(panel, "At Ada's: " + names, Rect2(12, 244, 160, 32), 13, Style.MUTED).name = "Resting"


## What the numbers mean, in plain words. Reads the species, so it never
## changes with level.
static func sentence(c: Creature) -> String:
	var b: Dictionary = c.data().get("base", {})
	var out := []
	var lean: int = b.foc - b.atk
	out.append("Hits harder with elemental moves." if lean >= 5 else ("Hits harder with physical moves." if lean <= -5 else "Hits as hard either way."))
	var hide: int = b.def - b.res
	if hide >= 10:
		out.append("Takes physical hits well.")
	elif hide <= -10:
		out.append("Takes elemental hits well.")
	if b.spd >= 70:
		out.append("Quick.")
	elif b.spd <= 40:
		out.append("Slow.")
	return " ".join(out)


## A label that wraps inside its box. The text goes in last, so the box
## doesn't stretch to one long line first.
func _wrapped(parent: Node, words: String, box: Rect2, points: int, ink: Color) -> Label:
	var l := Label.new()
	l.position = box.position
	l.size = box.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Style.print_type(l, points)
	l.add_theme_color_override("font_color", ink)
	parent.add_child(l)
	l.text = words
	return l
