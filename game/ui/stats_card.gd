class_name StatsCard
extends Control
## The right page of the party book: the friend under the ribbon, a plain
## sentence about what they're good at, then their stats. Who is resting at
## Ada's is named at its foot.

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
const ROW := 13
const X := Journal.SPINE + 20
const W := 216


func _init() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_friend(c: Creature, resting: Array = [], can_trade := true) -> void:
	for child in get_children():
		child.free()
	var page := Journal.new(self)
	var face := page.image(Journal.bust(c.species_id, true), X + 116, 54, 100)
	face.texture_filter = TEXTURE_FILTER_LINEAR
	face.flip_h = c.species_id == "tinclaw"
	if c.fainted():
		face.modulate = Color(1, 1, 1, 0.5)
	var who := page.text(c.own_name(), X, 62, 120, 32, Journal.INK)
	Style.print_type(who, 30, "Baskerville")
	who.name = "Name"
	var kind := c.display_name() + "    " if c.display_name() != c.own_name() else ""
	Style.print_type(page.text(kind + "Level %d" % c.level, X + 1, 96, 120, 14, Journal.WINE), 12)
	page.types(c.types(), X + 1, 114, Journal.INK)
	if not c.traits().is_empty():
		var t := page.text("Trait   " + GameData.trait_of(c.trait_id).get("name", ""), X + 1, 132, 106, 14, Journal.WINE)
		Style.print_type(t, 12)
		t.name = "Trait"
		t.set_meta(GrowText.WITH, "trait")
	page.rect(X, 155, W, 1, Color("#9E8078"))
	var said := page.words(sentence(c), X, 157, W, 34, 13, Journal.INK, "hand")
	said.name = "Sentence"
	var y := 163 + mini(int(said.get_line_count() * said.get_line_height()), 34)
	var row := ROW
	if Tv.on():
		# Room for the sentence to need a second line, down to who is resting.
		y = 198
		row = 15
	for key in Creature.STAT_NAMES:
		var l := page.text(Creature.STAT_NAMES[key], X, y, 150, ROW - 4, Journal.INK)
		Style.print_type(l, 12)
		l.set_meta(GrowText.WITH, "stats")
		page.dots(X + 4 + l.get_minimum_size().x, X + 192, y + 10)
		var number := page.text(str(c.stat(key)), X + W - 40, y, 40, ROW - 4, Journal.WINE)
		Style.print_type(number, 13)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.name = key
		number.set_meta(GrowText.WITH, "stats")
		y += row
	var names := ", ".join(resting.map(func(r: Creature): return r.own_name()))
	var foot := ("At Ada's: " if can_trade else "Rest to swap with ") + names if names != "" else ""
	var at_adas := page.words(foot, X, 272, W, 17, 12, Journal.WINE, "hand")
	at_adas.name = "Resting"
	at_adas.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	at_adas.autowrap_mode = TextServer.AUTOWRAP_OFF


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
