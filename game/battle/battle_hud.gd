class_name BattleHud
extends Control
## A fight's screen, in the open look of the conversations. What an enemy has
## and plans floats over it. Below is a large painting of whoever is acting,
## with their moves in a list. It shows the `now` of the rules' events and
## hands back what the player picks: {who, id, target}, {end}, {leave} or
## {send}.

signal picked(choice: Dictionary)
signal _held

const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const TAN := Color("#DBB795")
const MUTED := Color("#8F8A93")
## Grey, but it has to read over a fight.
const DULL := Color("#B9B4BF")
const QUIET := Color("#A39A98")
const COLD := Color("#A0CADA")
const DIM := Color("#54566F")
const RUST := Color("#EE9268")
const INK := Color("#0A0C14C0")
const TYPE_COLORS := {"Water": Color("#6FA9D6"), "Fire": Color("#EE8A58"), "Rock": Color("#DDAA5E"),
	"Wind": Color("#C2D2BC"), "Nature": Color("#A2BE58"), "Dark": Color("#B48BC9"),
	"Ice": Color("#D6CDF2"), "Electric": Color("#EFE04A")}
const KINDNESS := {"offer": ["Offer food", "Hold out something to eat."], "wait": ["Sit still", "Let it come to you."],
	"wick": ["Show Wick", "Let it meet Wick first."]}
const COMBOS := {"flare": "Flare!", "pounce": "Pounce!"}
## What the rules call a condition, where the player needs a plainer word.
const SHOWN := {"Shaken": "Weakened", "steady": "Encouraged"}
const BUST := 148.0
const COLUMN := 152.0
const NOTES := 356.0
const ROW := 19.0
const ROWS := 7
const LATER := 0.72         # how big the second of two next moves is
const TAB := 20.0           # between names
const LAST_TABS := 384.0    # End turn and Leave stand apart from them
const TABS_END := 504.0     # and stop short of the word Effort
const UNDERFOOT := 215.0    # where the owner's words end when the top is full, above the big face
const KEYS := 300.0         # the button prompts, along the bottom
const CLEAR := Vector2(6, 6) # between two plates


## A row of small lozenges: lit ones first.
class Pips extends Control:
	var lit := 0
	var of := 0
	var color := GOLD
	var reach := 3.6
	var gap := 10.0

	func show_count(a: int, b: int, c: Color) -> void:
		lit = a
		of = b
		color = c
		queue_redraw()

	func _draw() -> void:
		for i in of:
			var at := Vector2(reach + i * gap, 0)
			draw_colored_polygon(_lozenge(at, reach + 1.6), INK)
			draw_colored_polygon(_lozenge(at, reach), color if i < lit else DIM)

	func _lozenge(at: Vector2, r: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])


class Bar extends ColorRect:
	var fill := ColorRect.new()

	func _init(width: float, tall := 3.5) -> void:
		color = DIM
		size = Vector2(width, tall)
		fill.size = size
		add_child(fill)
		var rim := ReferenceRect.new()
		rim.editor_only = false
		rim.border_color = INK
		rim.border_width = 1.0
		rim.position = Vector2(-1, -1)
		rim.size = size + Vector2(2, 2)
		add_child(rim)

	func show_share(share: float) -> void:
		fill.size.x = size.x * share
		fill.color = RUST if share <= 0.3 else GOLD


## What floats over a fighter, growing upwards from its position.
class Plate extends Control:
	var who: Label
	var level: Label
	var state: Label
	var hp: Label
	var bar: Bar
	var growth: Bar
	var guard: Pips
	var coming := Control.new()          # holds the badges
	var plans: Array[PlanBadge] = []


## 1 reads at an ordinary pace, 0 doesn't wait at all.
var text_time := 1.0
var rules: BattleRules
var stage: BattleStage
var now := {}
## Where the cursor was last, for each character.
var last_row := {}

var _battle := {}
var _faces := {}            # true: friends, on the left. false: the others.
var _plates := {}
var _words := {}
var _verdicts := {}        # who: the word under the last hit they took
var _menu: Control
var _tabs: Array[Label] = []
var _rows: Array[Dictionary] = []
var _note: Label
var _type: Label
var _result: Control        # what a hit would do, line by line
var _result_tag: Label
var _result_types: Control  # what it's weak to and resists, as icons
var _result_damage: Label
var _result_extra: Label
var _result_next: Label     # what that enemy means to do
var _result_guard_word: Label
var _result_guard: Pips
var _result_left: Label
var _remark: Label
var _remark_by := ""
var _under: ColorRect
var _effort: Pips
var _effort_word: Label
var _text: Label
var _speaker: Label
var _speaker_rule: TextureRect
var _keys: HBoxContainer
var _pointer: TextureRect
var _choosing := false
var _marked := Vector2.INF   # where the arrow is
var _replacing := false
var _aiming := false        # picking who to use it on
var _who := "rook"
var _list: Array = []
var _cursor := 0
var _targets: Array = []
var _aim := 0
var _opened := 0
var _waiting := false
var _left := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	hide()


func open(fight: BattleRules, battle: Dictionary, on: BattleStage) -> void:
	rules = fight
	stage = on
	_battle = battle
	last_row.clear()
	_size_words()
	_who = "rook"
	for p: Plate in _plates.values():
		p.free()
	_plates.clear()
	for u: BattleRules.Unit in rules.units.values():
		_plates[u.id] = _plate(u)
		for l in _plates[u.id].find_children("*", "Label", true, false):
			_edge(l)
	for label in _tabs + [_note, _type, _text, _speaker, _remark]:
		label.text = ""
	refresh(rules.now())
	show()


func close() -> void:
	hide()
	stage = null


## Words on screen right now.
func words() -> String:
	return _text.text if _text.visible else ""


# Names -----------------------------------------------------------------------

## What Rook calls them.
func name_of(id: String) -> String:
	var u := rules.who_is(id)
	if not u:
		return "Rook"
	return u.c.display_name() if u.foe else u.c.own_name()


## The same in a sentence, where an enemy might share a friend's name.
func full_name(id: String) -> String:
	if not rules.units.has(id) or not rules.units[id].foe:
		return name_of(id)
	var boss := _boss()
	if boss != "":
		return "%s's %s" % [boss, name_of(id)]
	return "The " + name_of(id) if rules.wild or rules.spar else name_of(id)


func _bust(id: String) -> String:
	if id in ["", "rook", "glad"]:
		return {"rook": "rook_neutral", "glad": "wick_happy"}.get(id, "")
	if id == "boss":
		return _battle.get("bust", "")
	var species: String = rules.who_is(id).c.species_id
	if species == "gull":
		return "gull_wary" if rules.who_is(id).foe else "gull_trusting"
	return species + "_neutral"


# The numbers -----------------------------------------------------------------

func refresh(state: Dictionary) -> void:
	now = state
	_effort.show_count(now.effort, BattleRules.MAX_EFFORT, GOLD)
	for id: String in _plates:
		_show_plate(id, _plates[id], now.units[id])


func _show_plate(id: String, p: Plate, u: Dictionary) -> void:
	var foe: bool = rules.units[id].foe
	p.visible = u.hp > 0 and (foe or id in now.field)
	p.who.text = name_of(id)
	p.level.text = "Lv %d" % rules.units[id].c.level
	p.bar.show_share(u.hp / float(u.top))
	p.state.text = _state_of(id, u)
	if not foe:
		p.hp.text = "%d/%d" % [u.hp, u.top]
		return
	p.guard.show_count(u.guard, u.full, COLD)
	_show_plans(p, u)


## The types it's weak to that the player has met.
func weaknesses(id: String) -> Array:
	return _met(id, "weak")


func resists(id: String) -> Array:
	return _met(id, "resists")


func _met(id: String, list: String) -> Array:
	return TypeChart.met(rules.units[id].c, list, Game.state.chapter())


func _state_of(id: String, u: Dictionary) -> String:
	var out := PackedStringArray()
	if u.open > 0:
		out.append("Guard broken")
	if now.cover == id:
		out.append("Covering")
	if u.status != "":
		out.append(shown(u.status))
	for key in ["braced", "exposed", "steady"]:
		if u[key]:
			out.append(shown(key))
	return "  ".join(out)


static func shown(condition: String) -> String:
	return SHOWN.get(condition, condition.capitalize())


## What's coming, in one row: the first in full, anything after it smaller. One
## they've stopped is a crossed-out icon, and only while nothing else is coming.
func _show_plans(p: Plate, u: Dictionary) -> void:
	for i in p.plans.size():
		_show_plan(p.plans[i], u, i)
	var coming := p.plans.filter(func(b): return b.visible and not b.stopped)
	if coming.is_empty():
		coming = p.plans.filter(func(b): return b.visible).slice(0, 1)
	var across := 0.0
	for b: PlanBadge in p.plans:
		b.visible = b in coming
		b.scale = Vector2.ONE * (1.0 if coming.find(b) < 1 else LATER)
	for b: PlanBadge in coming:
		b.position.x = across + b.wide() * b.scale.x * 0.5
		across += b.wide() * b.scale.x + 9
	for b: PlanBadge in coming:
		b.position.x -= (across - 9) * 0.5


func _show_plan(b: PlanBadge, u: Dictionary, i: int) -> void:
	var p: Dictionary = u.plans[i] if i < u.plans.size() else {}
	b.stopped = p.get("stopped", "") != ""
	b.visible = not p.is_empty() and (b.stopped or not p.get("done", false))
	if not b.visible:
		return
	var m := GameData.move(p.move)
	var then: String = m.get("then", "")
	b.icon = UiArt.plan_icon(m)
	b.ring = 0.5 if then != "" else (1.0 if GameData.is_second_half(p.move) else 0.0)
	var threats: Array = u.threats[i] if i < u.threats.size() else []
	b.hits = threats.map(func(h): return _threat(h.target, h.amount))
	if threats.is_empty() and then == "" and m.get("self", "") == "":
		b.hits = _reaches(p).map(func(t): return _threat(t, 0))
	b.bad = threats.any(func(h): return h.amount * 5 >= now.units[h.target].top * 2 or h.amount >= now.units[h.target].hp)
	b.queue_redraw()


## Who a plan lands on, as things stand.
func _reaches(p: Dictionary) -> Array:
	if GameData.move(p.move).get("all", false):
		return now.field.filter(func(id): return now.units[id].hp > 0)
	return [now.cover if now.cover != "" else now.field[mini(maxi(int(p.place), 0), now.field.size() - 1)]]


func _threat(id: String, amount: int) -> Dictionary:
	return {"amount": amount, "who": rules.who_is(id).c.species_id}


## The same in words, for the panel: "Next: Pinch, 9 damage to Wick". Two moves
## are named and no more, so they stay on one line.
func next_words(id: String) -> String:
	var u: Dictionary = now.units[id]
	var said := PackedStringArray()
	if not Game.options.next_move:
		return ""
	for i in u.plans.size():
		var p: Dictionary = u.plans[i]
		if p.get("stopped", "") != "" or p.get("done", false):
			continue
		var m := GameData.move(p.move)
		var what: String = m.name
		if m.get("then", "") != "":
			what = "gets ready to use %s" % GameData.move(m.then).name
		elif u.plans.size() > 1:
			pass
		elif m.has("plan"):
			what += ", " + (m.plan % name_of(_reaches(p)[0]) if "%s" in m.plan else m.plan)
		elif i < u.threats.size() and not u.threats[i].is_empty():
			what += ", " + " and ".join(u.threats[i].map(func(h): return "%d damage to %s" % [h.amount, name_of(h.target)]))
		said.append(what)
	return "" if said.is_empty() else "Next: " + ", then ".join(said)


## ---- words

## `who` is a unit, "rook" or "boss", and shows beside it. `speaker` puts the
## line in somebody's mouth.
func line(t: String, who := "", speaker := "") -> void:
	_stop_waiting()
	_menu.hide()
	_pointer.hide()
	_effort.hide()
	_effort_word.hide()
	_speaker.text = speaker
	_speaker_rule.visible = speaker != ""
	_text.text = t
	_text.position.y = 264 if speaker != "" else 256
	_text.show()
	var left: bool = who in ["rook", "glad"] or (rules.who_is(who) != null and not rules.who_is(who).foe)
	_show_face(true, who if left else "")
	_show_face(false, "" if left else who)
	_text.size = Vector2(280 if _faces[false].visible else 336, 60)
	_fit_lines(_text, 15, 338 - _text.position.y)
	_show_keys([["confirm", "Next"]])


## Leaves the line up. Confirm moves on sooner.
func hold(seconds := 1.1) -> void:
	if seconds * text_time <= 0.0:
		return
	_waiting = true
	_left = seconds * text_time
	_opened = Engine.get_process_frames()
	await _held


func say(t: String, who := "", speaker := "", seconds := 1.1) -> void:
	line(t, who, speaker)
	await hold(seconds)


func _stop_waiting() -> void:
	if _waiting:
		_waiting = false
		_held.emit()


## A short line over "owner" or "rook" while the fight carries on. False if
## something is still being said.
func remark(by: String, t: String) -> bool:
	if _remark.text != "" or not stage or text_time <= 0.0:
		return false
	_remark.text = _in_two(t)
	_remark_by = by
	_remark.modulate.a = 0.0
	_follow()
	var tween := _remark.create_tween()
	tween.tween_property(_remark, "modulate:a", 1.0, 0.15)
	tween.tween_interval((1.5 + t.length() * 0.045) * text_time)
	tween.tween_property(_remark, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): _remark.text = "")
	return true


## Breaks a line that needs two into halves, so no word is left on its own.
func _in_two(t: String) -> String:
	if _remark.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Tv.pt(13)).x < _remark_wide() - 10:
		return t
	var best := -1
	var least := 999
	for i in range(1, t.length()):
		# Near the middle, and after a pause if there is one.
		var cost := absi(i * 2 - t.length()) - (10 if t[i - 1] in ".,!?" else 0)
		if t[i] == " " and cost < least:
			best = i
			least = cost
	return t if best < 0 else t.left(best) + "\n" + t.substr(best + 1)


## A number or a word that drifts up off a fighter.
func pop(who: String, t: String, color := CREAM, lower := 0.0) -> void:
	if not stage or text_time <= 0.0:
		return
	var l := _label(self, 22 if t.lstrip("+").is_valid_int() else 15, color, 640)
	l.text = t
	l.size = Vector2(160, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var at := stage.over(who)
	l.position = Vector2(at.x - 80, clampf(at.y + 20 + lower, 60, 190))
	var rise := 18.0
	# One word at a time over each of them, under whatever the hit was worth.
	if not t.lstrip("+").is_valid_int():
		if is_instance_valid(_words.get(who)):
			_words[who].free()
		_words[who] = l
		if is_instance_valid(_verdicts.get(who)):
			l.position = _verdicts[who].position + Vector2(0, 20)
			rise = 0.0
	var tween := l.create_tween()
	tween.tween_property(l, "position:y", l.position.y - rise, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(l, "modulate:a", 0.0, 0.25)
	tween.tween_callback(l.queue_free)


## What a hit took. One that found a weakness lands big and settles. One they
## shrugged off is small and grey, and sinks.
func pop_damage(who: String, amount: int, mult: float, word := "", tint := Color.TRANSPARENT) -> void:
	if not stage or text_time <= 0.0:
		return
	var size := 32 if mult > 1.0 else (16 if mult < 1.0 else 22)
	var l := _label(self, size, GOLD if mult > 1.0 else (DULL if mult < 1.0 else CREAM), 640)
	l.text = str(amount)
	l.size = Vector2(160, size + 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.pivot_offset = l.size * 0.5
	var at := stage.over(who)
	l.position = Vector2(at.x - 80, clampf(at.y + 34 - size * 0.6, 56, 190))
	var drift := 8.0 if mult < 1.0 else -18.0
	if is_instance_valid(_verdicts.get(who)):
		_verdicts[who].free()
	if word != "":
		var says := _label(self, 15, tint if tint.a > 0.0 else (GOLD if mult > 1.0 else DULL), 640)
		says.text = word
		says.size = Vector2(160, 24)
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		says.position = Vector2(l.position.x, l.position.y + size + 5)
		_verdicts[who] = says
		var fade := says.create_tween()
		fade.tween_property(says, "position:y", says.position.y + drift * 0.6, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fade.tween_property(says, "modulate:a", 0.0, 0.25)
		fade.tween_callback(says.queue_free)
	var tween := l.create_tween()
	if mult > 1.0:
		tween.tween_property(l, "scale", Vector2.ONE, 0.16).from(Vector2.ONE * 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.12)
	tween.tween_property(l, "position:y", l.position.y + drift, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(l, "modulate:a", 0.0, 0.25)
	tween.tween_callback(l.queue_free)


## What a win was worth fills the thin bar under everyone's health, round again
## for each new level. `before` holds each friend's level and progress.
func grow(party: Array, before: Array) -> void:
	if text_time <= 0.0:
		return
	for id: String in _plates:
		var i: int = party.find(rules.units[id].c)
		var p: Plate = _plates[id]
		if i < 0 or not p.visible:
			continue
		_show_growth(p)
		var from: float = before[i][1]
		var to: float = party[i].progress()
		var fill := func(share: float): p.growth.fill.size.x = p.growth.size.x * share
		fill.call(from)
		var tween := p.create_tween()
		tween.tween_interval(0.35)
		for level in range(int(before[i][0]), party[i].level):
			tween.tween_method(fill, from, 1.0, 0.25 + 0.75 * (1.0 - from))
			tween.tween_callback(_level_up.bind(id, level + 1))
			tween.tween_property(p.growth.fill, "color", CREAM, 0.06)
			tween.tween_property(p.growth.fill, "color", COLD, 0.2)
			from = 0.0
		tween.tween_method(fill, from, to, 0.25 + 0.75 * (to - from))


## Makes room for it over the level.
func _show_growth(p: Plate) -> void:
	if not p.growth.visible:
		p.growth.show()
		p.level.position.y += 4


func _level_up(id: String, level: int) -> void:
	var p: Plate = _plates[id]
	p.level.text = "Lv %d" % level
	# The level's extra health, as the line after the fight says.
	var u: BattleRules.Unit = rules.units[id]
	var top := u.c.max_hp()
	p.hp.text = "%d/%d" % [maxi(u.hp, 0) + top - u.top, top]
	p.state.text = "Level up!"
	p.state.add_theme_font_size_override("font_size", 13)
	p.state.add_theme_color_override("font_color", GOLD)
	p.state.position.y = p.who.position.y - 17
	p.state.pivot_offset = p.state.size * 0.5
	p.create_tween().tween_property(p.state, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_face(left: bool, who: String) -> void:
	var f: TextureRect = _faces[left]
	var path := "res://art/busts/%s.png" % _bust(who)
	f.visible = who != "" and ResourceLoader.exists(path)
	if f.visible:
		f.texture = load(path)
		# The one bust painted facing the other way.
		f.flip_h = left and path.contains("gull")


# Choosing --------------------------------------------------------------------

func choose() -> Dictionary:
	_open_menu()
	if not _who in ready_to_act():
		_who = (ready_to_act() + ["end"])[0]
	_enter(false)
	return await picked


## Someone has to come in for whoever just fainted.
func choose_replacement() -> Dictionary:
	_open_menu()
	_replacing = true
	_targets = rules.reserves().map(func(u): return u.id)
	_aim = 0
	_enter(true)
	return await picked


func _open_menu() -> void:
	# A line still counting down would swallow every key under the menu.
	_stop_waiting()
	_choosing = true
	_replacing = false
	_text.hide()
	_speaker.text = ""
	_speaker_rule.hide()
	_menu.show()
	_effort.show()
	_effort_word.show()


func choosing() -> bool:
	return _choosing and not _replacing


func replacing() -> bool:
	return _choosing and _replacing


## Rook with nothing useful left doesn't hold up the round.
func ready_to_act() -> Array:
	return rules.left_to_act().filter(func(w): return rules.commands(w).any(func(c): return c.ok))


## As they stand, from the left. Whoever is in front is nearest the enemy.
func _people() -> Array:
	var field := rules.field.duplicate()
	field.reverse()
	return ["rook"] + field + ["end"] + (["leave"] if rules.can_leave() else [])


func _enter(aiming: bool) -> void:
	_aiming = aiming
	_opened = Engine.get_process_frames()
	if stage:
		# Choosing who to hit takes a look at everybody.
		stage.attend("" if aiming or _replacing else _who)
	if _replacing:
		_draw_menu()
		return
	_list = rules.commands(_who) if _who == "rook" or rules.units.has(_who) else []
	if aiming:
		_targets = rules.targets(_who, _list[_cursor].id)
		_aim = clampi(_aim, 0, _targets.size() - 1)
	else:
		_cursor = clampi(int(last_row.get(_who, 0)), 0, maxi(_list.size() - 1, 0))
		_aim = 0
	_draw_menu()


## Targets that aren't standing in front of you are picked from a list.
func _listed() -> bool:
	return _aiming and _targets.any(func(t): return t in KINDNESS or rules.at_home.has(t) or (rules.units.has(t) and not rules.units[t].foe and not t in rules.field))


func _draw_menu() -> void:
	var todo := ready_to_act()
	var people := _people()
	var x := COLUMN
	_size_tabs(people)
	for i in _tabs.size():
		var who: String = people[i] if i < people.size() and not _replacing else ""
		_tabs[i].text = {"end": "End turn", "leave": _way_out(), "": ""}.get(who, name_of(who) if who != "" else "")
		if who == "end":
			var last := _tabs[i].get_minimum_size().x
			if "leave" in people:
				last += TAB + _tabs[i].get_theme_font("font").get_string_size(_way_out(), HORIZONTAL_ALIGNMENT_LEFT, -1, _tabs[i].get_theme_font_size("font_size")).x
			x = maxf(x, minf(LAST_TABS, TABS_END - _more() * 3 - last))
		_tabs[i].position.x = x
		var wide := _tabs[i].get_minimum_size().x
		x += wide + TAB
		if who == _who:
			_under.position = Vector2(_tabs[i].position.x, 249.5)
			_under.size.x = wide
		var done: bool = not who in ["end", "leave"] and not who in todo
		_tabs[i].add_theme_color_override("font_color", GOLD if who == _who else (DIM if done else QUIET))
	_show_face(true, _who if not _replacing and not _who in ["end", "leave"] else (_targets[_aim] if _replacing else ""))
	_show_face(false, "")
	var here := _replacing or _who in todo
	var listed := _listed()
	# Six have to sit a little closer, and seven closer still.
	var count := maxi(_targets.size() if listed else _list.size(), 1)
	var gap: float = {6: 16.4, 7: 14.2}.get(count, ROW)
	# Larger words need the rows further apart, as long as there are few enough.
	var points := 15
	if Tv.on():
		gap = minf(23.0, 99.0 / count)
		points = clampi(int(gap) - 3, 15, Tv.pt(15))
	for i in _rows.size():
		_rows[i].label.add_theme_font_size_override("font_size", points)
		_place_row(_rows[i], 258.5 + i * gap - (2.0 if count >= 6 else 0.0), (points - 15) * 0.5)
		if listed:
			_show_row(_rows[i], _target_row(_targets[i]) if i < _targets.size() else {}, i == _aim)
		else:
			_show_row(_rows[i], _list[i] if i < _list.size() else {}, i == _cursor and here)
	var type: String = _list[_cursor].get("type", "") if here and not _list.is_empty() and not _replacing else ""
	var hits := _hits() if _aiming and not listed and _who != "rook" and not _replacing else []
	_result.visible = hits.size() == 1
	_note.visible = not _result.visible
	_type.visible = not _result.visible
	if _result.visible:
		_show_result(hits[0])
	_type.text = type
	_type.add_theme_color_override("font_color", TYPE_COLORS.get(type, CREAM))
	_note.add_theme_color_override("font_color", CREAM if _aiming else TAN)
	_note.position = Vector2(NOTES, 276 if type != "" else 257)
	_note.size = Vector2(268, 58)
	_note.text = _describe(here)
	_fit_lines(_note, 13, 337 - _note.position.y)
	_pointer.visible = not _replacing and (not listed and (_targets.size() > 1 or Game.options.turn_arrow) if _aiming
		else Game.options.turn_arrow and not _who in ["end", "leave"])
	if stage:
		_place_arrow()
	for id: String in _plates:
		var aimed: bool = not _aiming or listed or _targets[_aim] == id or not id in _targets
		_plates[id].modulate.a = 1.0 if aimed else 0.35
	if _replacing:
		_show_keys([["up_down", "Choose"], ["confirm", "Send in"]])
	elif _aiming:
		_show_keys(([["up_down" if listed else "left_right", "Choose" if listed else "Change target"]] if _targets.size() > 1 else [])
			+ [["confirm", _verb()], ["cancel", "Back"]])
	else:
		_show_keys([["left_right", "Change character"], ["confirm", {"end": "End turn", "leave": _way_out()}.get(_who, "Choose")], ["cancel", "Back"]])


## What confirming does, by name.
func _verb() -> String:
	var d: Dictionary = _list[_cursor]
	if d.id == "whistle":
		return "Call " + name_of(_targets[_aim])
	if d.id == "switch":
		return "Send in " + name_of(_targets[_aim])
	return _title(d) if _who == "rook" else "Use " + d.name


func _target_row(t: String) -> Dictionary:
	if t in KINDNESS:
		return {"name": KINDNESS[t][0], "ok": true}
	var u := rules.who_is(t)
	if rules.at_home.has(t):
		return {"name": name_of(t), "type": u.c.types()[0], "ok": true}
	return {"name": name_of(t), "type": u.c.types()[0], "ok": true, "side": "%d/%d" % [u.hp, u.top]}


## `more` is how far larger words start above where they did.
func _place_row(row: Dictionary, y: float, more := 0.0) -> void:
	row.bar.position.y = y
	row.icon.position.y = y + 0.5
	row.label.position.y = y - 3.5 - more
	row.side.position.y = y - 1 - more
	row.pips.position.y = y + 9


func _show_row(row: Dictionary, d: Dictionary, on: bool) -> void:
	var usable: bool = d.get("ok", false)
	var type: String = d.get("type", "")
	var cost := int(d.get("cost", 0))
	row.bar.visible = on and not d.is_empty()
	row.label.text = _title(d)
	row.label.position.x = COLUMN + (30 if type != "" else 10)
	row.label.add_theme_color_override("font_color", GOLD if on and usable else (CREAM if usable else MUTED))
	# The owner is about to step in, and this is what stops them.
	var urgent: bool = d.get("id", "") == "confront" and now.helping and usable and Game.options.next_move
	row.side.text = "!" if urgent else d.get("side", "")
	row.side.add_theme_color_override("font_color", RUST if urgent else TAN)
	row.pips.show_count(cost, cost, GOLD if cost <= int(now.effort) else RUST)
	row.icon.texture = UiArt.type_icon(type) if type != "" else null
	row.icon.modulate.a = 1.0 if usable else 0.45


## A fight can give Confront or Befriend a name of its own.
func _title(d: Dictionary) -> String:
	if d.get("id", "") in ["confront", "befriend"]:
		return _battle.get(d.id, {}).get("name", d.name)
	return d.get("name", "")


func _way_out() -> String:
	return "Stop" if rules.spar else ("Withdraw" if rules.withdraw else "Leave")


func _describe(here: bool) -> String:
	if _replacing:
		return _about(_targets[_aim])
	if _who == "end":
		return "Let the enemies act now."
	if _who == "leave":
		if rules.withdraw:
			return "Call everyone back. You can try again later."
		return "Call it off. Everyone gets a rest either way." if rules.spar else "Back away and leave it be."
	if not here:
		return _idle()
	var d: Dictionary = _list[_cursor]
	if _aiming:
		return _outlook(d.id, _targets[_aim])
	if d.id == "patch":
		return "%s %d left." % [d.note, now.patches]
	if d.id == "confront":
		return (rules.helper.get("sign", "") + " " if now.helping else "") + _battle.get("confront", {}).get("note", d.note)
	return _about_move(d)


static func _about_move(d: Dictionary) -> String:
	return UiArt.about(d) + (" Builds %d effort." % d.gain if d.get("gain", 0) > 0 else "")


func _idle() -> String:
	if _who != "rook" and not rules.units[_who].up():
		return "%s can't go on." % name_of(_who)
	if _who != "rook" and rules.units[_who].status == "Asleep":
		return "%s is asleep." % name_of(_who)
	return "%s has already acted this round." % name_of(_who)


func _about(id: String) -> String:
	var c := rules.units[id].c as Creature
	return "Level %d. Knows %s." % [c.level, ", ".join(c.moves.map(func(m): return GameData.move(m).name))]


## What this choice would do to the one under the pointer.
func _outlook(id: String, target: String) -> String:
	if _who == "rook":
		match id:
			"read": return "Learn what %s is weak to. The next hit on it takes 1 more guard.\n%s" % [name_of(target), next_words(target)]
			"steady": return "%s's next attack is 50%% stronger." % name_of(target)
			"call": return "%s takes the hits meant for %s. Those hits do 35%% less." % [name_of(target), name_of(rules.partner(target))]
			"patch": return "Get %s back up." % name_of(target) if not rules.units[target].up() else "Patch %s up." % name_of(target)
			"befriend": return KINDNESS[target][1]
			"whistle":
				var m := GameData.move(BattleRules.favour(rules.who_is(target).c))
				return "%s. %s" % [m.name, m.note]
		return _battle.get("confront", {}).get("note", _list[_cursor].note)
	if id == "switch":
		return _about(target)
	if target == "self":
		return _about_move(_list[_cursor])
	return "\n".join(_hits().map(_in_words))


## What the move under the cursor would do, for each enemy it reaches.
func _hits() -> Array:
	var out := {}
	for e in rules.preview(_who, _list[_cursor].id, _targets[_aim]):
		var at: String = e.get("target", e.get("who", ""))
		if not rules.units.has(at) or not rules.units[at].foe:
			continue
		if not out.has(at):
			out[at] = {"who": at, "damage": 0, "mult": 1.0, "combo": "", "guard": rules.units[at].guard, "extra": PackedStringArray()}
		var r: Dictionary = out[at]
		match e.t:
			"cover":
				r.extra.append("Steps in front.")
			"hit":
				r.damage = e.amount
				r.mult = e.mult
				r.combo = e.combo
			"guard":
				r.guard = rules.units[at].guard - rules.hit(rules.units[_who], _list[_cursor].id, rules.units[at]).guard
			"broken":
				r.guard = 0
				r.extra.append("It loses its move." if e.stopped else "It keeps its move this time.")
			"faint":
				r.extra = PackedStringArray(["Knocks it out."])
			"wake":
				r.extra.append("Wakes it up.")
			"status" when e.status == "Asleep":
				r.extra.append("Falls asleep and loses its move." if e.stopped else "Falls asleep, but keeps its move this time.")
			"status":
				var had: String = rules.units[at].status
				var swaps: bool = had != "" and had != e.status and e.status in BattleRules.LASTS
				r.extra.append(shown(e.status) + (" instead of %s." % shown(had).to_lower() if swaps else "."))
	return out.values()


func _in_words(r: Dictionary) -> String:
	var u: BattleRules.Unit = rules.units[r.who]
	var said := PackedStringArray()
	if r.damage > 0:
		said.append("%s%d damage" % [COMBOS[r.combo] + " " if r.combo != "" else "", r.damage])
	if u.open == 0 and r.guard < u.guard:
		said.append("%d guard left" % r.guard if r.guard > 0 else "guard breaks")
	var extra := " ".join(r.extra)
	return "%s: %s%s" % [name_of(r.who), ", ".join(said) + ("." if not said.is_empty() and extra != "" else ""), (" " if not said.is_empty() else "") + extra if extra != "" else ""]


func _show_result(r: Dictionary) -> void:
	var u: BattleRules.Unit = rules.units[r.who]
	_result.get_child(0).text = name_of(r.who)
	var x: float = _result.get_child(0).get_minimum_size().x + 10
	_result_tag.position.x = NOTES + x
	_result_tag.text = "Weak" if u.known else "Weak ?"
	# What it shrugs off comes last, crossed out.
	for c in _result_types.get_children():
		c.free()
	_result_types.position = Vector2(NOTES + x + _result_tag.get_minimum_size().x + 4, 258 + _more() * 0.5)
	if u.known:
		var weak := weaknesses(r.who)
		var types := weak + resists(r.who)
		for i in types.size():
			var icon := _picture(_result_types, Rect2(i * 17 + (3 if i >= weak.size() else 0), 0, 15, 15))
			icon.texture = UiArt.type_icon(types[i])
			if i >= weak.size():
				UiArt.cross_out(icon)
	var hurts: bool = r.damage > 0
	var guarded: bool = hurts and u.open == 0
	_result_extra.text = " ".join(r.extra)
	# The badge over its head says it too, so this goes first when space is short.
	_result_next.text = next_words(r.who) if r.extra.is_empty() else ""
	Tv.fit(_result_next, 12, 268)
	Tv.fit(_result_extra, 13, 268)
	var gap := 17.0 + _more() * 0.4
	var y := 275.0 + _more() * 0.5
	for part in [_result.get_child(1), _result_damage]:
		part.visible = hurts
	if hurts:
		var how: String = COMBOS.get(r.combo, "")
		if how == "" and u.known and r.mult != 1.0:
			how = "Weakness!" if r.mult > 1.0 else "Resisted"
		_result_damage.text = "%d   %s" % [r.damage, how] if how != "" else str(r.damage)
		_result.get_child(1).position.y = y
		_result_damage.position.y = y - 3
		y += gap
	for part in [_result_guard_word, _result_guard, _result_left]:
		part.visible = guarded
	if guarded:
		_result_guard_word.position.y = y
		_result_guard.position.y = y + 9.5 + _more() * 0.5
		_result_left.position.y = y
		_result_guard.show_count(r.guard, u.full_guard, COLD)
		_result_left.position.x = NOTES + 62 + _more() * 4 + u.full_guard * _result_guard.gap + 8
		_result_left.text = "Breaks" if r.guard == 0 else ("%d left" % r.guard if r.guard < u.guard else "No change")
		y += gap
	_result_extra.position.y = y
	if _result_extra.text != "":
		y += gap
	_result_next.position.y = y + 0.5


## A press that can't work says why.
func _refuse(why: String) -> void:
	Controls.click("refuse")
	_note.text = why
	_fit_lines(_note, 13, 337 - _note.position.y)
	_note.add_theme_color_override("font_color", RUST)


func _why_not(d: Dictionary) -> String:
	if int(d.get("cost", 0)) > int(now.effort):
		return "Needs %d effort. You have %d. Plain moves build it." % [d.cost, now.effort]
	match d.id:
		"whistle": return "Everyone at Ada's has already been."
		"read": return "Rook has already studied it."
		"taps": return "Rook has already done that this fight." if rules.tapped else "Wick has to be up and fighting."
		"patch": return "Nobody needs it." if now.patches > 0 else "Rook has nothing left to patch with."
		"confront": return "Rook has already done that." if rules.confronted else str(_battle.get("confront", {}).get("nothing", ""))
		"steady": return "Everyone has either acted already or been encouraged."
		"call", "behind_me": return "Someone's already covering." if rules.cover != "" else "There's nobody to cover."
		"switch": return "%s is covering this round." % name_of(_who) if rules.cover == _who else "Nobody else can fight."
	return "Nothing to use it on."


func _turn_to(who: String) -> void:
	_who = who
	_enter(false)


## 1, 2 and 3 pick Rook and the creatures. Tab goes to the next one.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not choosing():
		return
	var key: int = event.physical_keycode
	if Buttons.action_on(key, false) != "":
		return # The player gave it another job.
	if key >= KEY_1 and key < KEY_1 + 1 + rules.field.size():
		_turn_to(_people()[key - KEY_1])
	elif key == KEY_TAB:
		_turn_to(_people()[(_people().find(_who) + 1) % _people().size()])


func _process(delta: float) -> void:
	if not visible:
		return
	_follow()
	if _waiting:
		_left -= delta
		if _left <= 0.0 or (Engine.get_process_frames() != _opened and Input.is_action_just_pressed("confirm")):
			_stop_waiting()
		return
	if not _choosing or Engine.get_process_frames() == _opened:
		return
	var step := Vector2i(int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left")),
		int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up")))
	var yes := Input.is_action_just_pressed("confirm")
	if _aiming:
		if yes:
			Controls.click("choose")
			finish({"send": _targets[_aim]} if _replacing else {"who": _who, "id": _list[_cursor].id, "target": _targets[_aim]})
		elif Input.is_action_just_pressed("cancel") and not _replacing:
			Controls.click("back")
			_enter(false)
		elif step != Vector2i.ZERO:
			Controls.click("move")
			_aim = posmod(_aim + (step.x if step.x != 0 else step.y), _targets.size())
			_draw_menu()
	elif step.x != 0:
		Controls.click("move")
		_turn_to(_people()[posmod(_people().find(_who) + step.x, _people().size())])
	elif step.y != 0 and not _list.is_empty():
		Controls.click("move")
		_cursor = posmod(_cursor + step.y, _list.size())
		last_row[_who] = _cursor
		_draw_menu()
	elif yes:
		_confirm()
	elif Input.is_action_just_pressed("cancel"):
		_back()


## Back to whoever came before. What's been chosen has already happened.
func _back() -> void:
	var at := _people().find(_who)
	if at > 0:
		Controls.click("back")
		_turn_to(_people()[at - 1])
	else:
		_refuse("This is the first one. Moves can't be taken back once they're made.")


func _confirm() -> void:
	if _who in ["end", "leave"]:
		Controls.click("choose")
		finish({_who: true})
	elif not _who in ready_to_act():
		_refuse(_idle() + " Change character, or end the turn.")
	elif not _list[_cursor].ok:
		_refuse(_why_not(_list[_cursor]))
	else:
		Controls.click("choose")
		last_row[_who] = _cursor
		_enter(true)


func finish(choice: Dictionary) -> void:
	_choosing = false
	_replacing = false
	if stage:
		stage.attend("")
	_menu.hide()
	_pointer.hide()
	for p: Plate in _plates.values():
		p.modulate.a = 1.0
	picked.emit(choice)


## Puts the cursor where a player would to make this choice, for recordings.
func show_choice(who: String, id: String, target: String) -> void:
	_turn_to(who)
	_cursor = maxi(_list.map(func(d): return d.id).find(id), 0)
	last_row[who] = _cursor
	_aim = maxi(rules.targets(who, id).find(target), 0)
	_enter(true)


## Keeps what floats over the fighters over them.
func _follow() -> void:
	if not stage:
		return
	for id: String in _plates:
		var p: Plate = _plates[id]
		# Only there to choose by. A move has the stage to itself.
		p.coming.visible = _choosing and not _replacing and Game.options.next_move
		if p.visible and stage.fighters.has(id):
			var at := stage.over(id, true)
			var room := (71.0 if rules.units[id].foe else 46.0) + _more()
			# Two on a side need room next to each other.
			if rules.units[id].foe and _plates.has("e1"):
				at.x += 12 if id == "e0" else -12
			elif now.field.size() > 1 and not rules.units[id].foe:
				at.x += 14 if id == now.field[0] else -8
			p.position = Vector2(clampf(at.x, 56, 584), maxf(at.y, room))
			# Up in the air it would share the corner with whatever its owner says.
			if rules.units[id].foe and stage.has_owner() and stage.fighters[id].height() > 0.5 and _remark.text != "" and _remark_by == "owner":
				p.position.x = minf(p.position.x, 508 - p.bar.size.x * 0.5)
	_keep_off_faces()
	if _remark.text != "":
		var head := stage.over(_remark_by)
		var tall := _remark.get_line_count() * (17.0 + _more())
		# A label keeps its size from a longer line before this one.
		_remark.size = Vector2(_remark_wide(), 0)
		var wide := _remark.size.x
		_remark.position = Vector2(clampf(head.x - wide * 0.5, 6, 634 - wide), maxf(head.y - tall - 4, 5))
		if _remark_by == "owner":
			_remark.position.y = _clear_of_plate(_remark.position, tall)
			if not _make_room(Rect2(_remark.position, Vector2(wide, tall)).grow(6)):
				_remark.position.y = UNDERFOOT - tall
		elif _plates.has(_remark_by) and not rules.units[_remark_by].foe:
			# A friend speaks from above their plate and the arrow that shows
			# their turn. With no room up there, beside the arrow instead.
			var mark := _over_head(_remark_by)
			if _pointer.visible and _marked != Vector2.INF:
				mark.y = minf(mark.y, _marked.y) # It may still be sliding down.
			var top := mark.y - _pointer.size.y - 10.0 - tall
			if top < 2.0:
				_remark.position.x = clampf(mark.x + 12.0, 6, 634 - wide)
				top = minf(_remark.position.y, _plates[_remark_by].position.y - 51.0 - tall)
			_remark.position.y = maxf(minf(_remark.position.y, top), 2.0)
	_place_arrow()


## Slides it from whoever's turn it is to whoever they're aiming at.
func _place_arrow() -> void:
	if not _pointer.visible:
		_marked = Vector2.INF
		return
	# A move for everyone or for themselves has nobody to point at.
	var to := _over_head(_targets[_aim] if _aiming and _plates.has(_targets[_aim]) else _who)
	_marked = to if _marked == Vector2.INF else _marked.lerp(to, 1.0 - exp(-20.0 * get_process_delta_time()))
	var bob := 2 * sin(Time.get_ticks_msec() * 0.006) - 2
	_pointer.position = (_marked + Vector2(-7, bob - _pointer.size.y)).max(Vector2(0, 1)).round()


## Where the arrow's tip goes: over Rook's hat, or whatever floats over a fighter.
func _over_head(id: String) -> Vector2:
	if not _plates.has(id):
		return stage.over("rook") - Vector2(0, 2)
	var p: Plate = _plates[id]
	var up: float = (57.0 if rules.units[id].foe else 37.0) + _more()
	return p.position - Vector2(0, up + (13.0 + _more() if p.state.text != "" else 0.0))


## How far a plate may stand from the middle of whoever it belongs to, in pixels.
const NUDGE := 30.0


## Nobody's health may cover Rook's face, or the face of whoever is behind the
## fight. A plate slides towards the middle and nudges its partner's along. Past
## a nudge, the higher of the two moves up out of the way instead.
func _keep_off_faces() -> void:
	for side in ["rook", "owner"]:
		var face := stage.face_of(side)
		if not face.has_area():
			continue
		face = face.grow(12.0 if side == "rook" else 6.0)
		var mine: Array = _plates.keys().filter(func(id): return _plates[id].visible and stage.fighters.has(id) and rules.units[id].foe == (side == "owner"))
		for id: String in mine:
			var p: Plate = _plates[id]
			if plate_rect(id).intersects(face):
				var half := plate_rect(id).size.x * 0.5 + 3.0
				p.position.x = face.end.x + half if side == "rook" else face.position.x - half
		if mine.size() < 2:
			continue
		var a := plate_rect(mine[0]).grow_individual(CLEAR.x, CLEAR.y, CLEAR.x, CLEAR.y)
		var b := plate_rect(mine[1])
		if a.intersects(b):
			var inward := 1.0 if side == "rook" else -1.0
			var first := a.get_center().x * inward < b.get_center().x * inward
			var inner: Plate = _plates[mine[1] if first else mine[0]]
			# How far the inner one has to go to stand clear of the other.
			var into := a.end.x - b.position.x if a.get_center().x < b.get_center().x else b.end.x - a.position.x
			if into <= NUDGE:
				inner.position.x += into * inward
				continue
			var top: String = mine[0] if a.position.y < b.position.y else mine[1]
			var low := plate_rect(mine[1] if top == mine[0] else mine[0])
			var up: Plate = _plates[top]
			var over := plate_rect(top)
			var lift := over.end.y - (low.position.y - CLEAR.y)
			if over.position.y - lift < 0.0:
				# No room above. They move apart, the outer one only as far as the edge.
				var outer: Plate = _plates[mine[0] if first else mine[1]]
				var edge := plate_rect(mine[0] if first else mine[1])
				var out := clampf(into * 0.5, 0.0, maxf(0.0, edge.position.x - 6.0 if side == "rook" else 634.0 - edge.end.x))
				outer.position.x -= out * inward
				inner.position.x += (into - out) * inward
			else:
				up.position.y -= lift


## What a plate covers: the name down to the last line under the bar, and as
## wide as its conditions when they run past it.
func plate_rect(id: String) -> Rect2:
	var p: Plate = _plates[id]
	var above := (30.0 + _more() * 2) if p.state.text != "" else 16.0 + _more()
	var bottom := 0.0 if rules.units[id].foe else p.bar.position.y + 17.0 + _more()
	var wide := maxf(p.bar.size.x, p.state.get_minimum_size().x if p.state.text != "" else 0.0)
	return Rect2(p.position.x - wide * 0.5, p.position.y + p.bar.position.y - above, wide, bottom - p.bar.position.y + above)


## How high the owner's words go, so they end above any plate beside them.
func _clear_of_plate(at: Vector2, tall: float) -> float:
	var y := at.y
	for id: String in _plates:
		if not rules.units[id].foe or not _plates[id].visible:
			continue
		var plate := plate_rect(id)
		if plate.end.x > at.x - 4 and plate.position.x < at.x + _remark.size.x + 4 and plate.position.y < at.y + tall + 4:
			y = minf(y, plate.position.y - 4 - tall)
	return maxf(y, 3.0)


## With no room above them, the plates move over for what the owner says. False
## if that would put one onto a friend's.
func _make_room(words: Rect2) -> bool:
	var foes := _plates.keys().filter(func(id): return rules.units[id].foe and _plates[id].visible)
	var over := 0.0
	for id: String in foes:
		var plate := plate_rect(id)
		if plate.intersects(words):
			over = maxf(over, plate.end.x - words.position.x)
	if over == 0.0:
		return true
	for id: String in foes:
		var moved := plate_rect(id).grow(CLEAR.x)
		moved.position.x -= over
		for friend: String in _plates:
			if not rules.units[friend].foe and _plates[friend].visible and moved.intersects(plate_rect(friend)):
				return false
	for id: String in foes:
		_plates[id].position.x -= over
	return true


# Building --------------------------------------------------------------------

## How much larger TV mode makes the words.
func _more() -> float:
	return Tv.MORE if Tv.on() else 0.0


func _remark_wide() -> float:
	return 152.0 if Tv.on() else 128.0


## The parts that are built once, sized again for each fight.
func _size_words() -> void:
	for part in [[_type, 13], [_remark, 13], [_effort_word, 12], [_speaker, 10], [_result_tag, 12], [_result_damage, 16],
			[_result_guard_word, 13], [_result_left, 13], [_result.get_child(0), 13], [_result.get_child(1), 13]]:
		part[0].add_theme_font_size_override("font_size", Tv.pt(part[1]))
	for row in _rows:
		row.side.add_theme_font_size_override("font_size", Tv.pt(12))
	var up := _more()
	_speaker.position.y = 242 - up
	_effort_word.position = Vector2(518 - up * 3, 230.5 - up * 0.7)
	_result_damage.position.x = NOTES + 60 + up * 4
	_result_guard.position.x = NOTES + 60 + up * 4


## Wrapped words, larger in TV mode as long as they end within `tall`.
func _fit_lines(l: Label, points: int, tall: float) -> void:
	var size := Tv.pt(points)
	l.add_theme_font_size_override("font_size", size)
	while size > points and l.get_line_count() * l.get_line_height() > tall:
		size -= 1
		l.add_theme_font_size_override("font_size", size)


## Everybody's names share one line with the word Effort.
func _size_tabs(people: Array) -> void:
	var words := people.map(func(who): return {"end": "End turn", "leave": _way_out()}.get(who, name_of(who) if not who in ["end", "leave"] else ""))
	var font := _tabs[0].get_theme_font("font")
	var points := Tv.pt(12)
	while points > 12 and words.reduce(func(sum, w): return sum + font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + TAB, -TAB) > TABS_END - _more() * 3 - COLUMN:
		points -= 1
	for tab in _tabs:
		tab.add_theme_font_size_override("font_size", points)
		tab.position.y = 230.5 - (points - 12) * 0.7


func _build() -> void:
	var wash := DialogueBox._fade(Color("#14172500"), Color("#141725F5"), true)
	wash.gradient.add_point(0.2, Color("#14172570"))
	wash.gradient.add_point(0.42, Color("#141725C8"))
	wash.gradient.add_point(0.66, Color("#141725EE"))
	var shade := _picture(self, Rect2(0, 196, 640, 164))
	shade.texture = wash
	for left in [true, false]:
		_faces[left] = _picture(self, Rect2(-6.0 if left else 588.0 - BUST, 364 - BUST, BUST, BUST))
	_menu = Control.new()
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)
	for i in 5:
		var tab := _label(_menu, 12, QUIET, 600)
		tab.position.y = 230.5
		_tabs.append(tab)
	_rule(_menu, Rect2(COLUMN, 250, 476, 0.67))
	_under = ColorRect.new()
	_under.color = GOLD
	_under.size = Vector2(20, 1.4)
	_menu.add_child(_under)
	for i in ROWS:
		var y := 258.5 + i * ROW
		var row := {"bar": _picture(_menu, Rect2(COLUMN, y, 186, 18)), "icon": _picture(_menu, Rect2(COLUMN + 7, y + 0.5, 17, 17)),
			"label": _label(_menu, 15, CREAM), "side": _label(_menu, 12, TAN, 560), "pips": Pips.new()}
		row.bar.texture = DialogueBox._choice_bar(true).texture
		row.label.position.y = y - 3.5
		row.side.position = Vector2(COLUMN + 126, y - 1)
		row.side.size = Vector2(52, 16)
		row.side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.pips.position = Vector2(COLUMN + 142, y + 9)
		_menu.add_child(row.pips)
		_rows.append(row)
	_type = _label(_menu, 13, CREAM, 600)
	_type.position = Vector2(NOTES, 257)
	_note = _label(_menu, 13, TAN)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_build_result()
	_remark = _label(self, 13, CREAM, 640)
	_remark.add_theme_constant_override("line_spacing", -3)
	_remark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_remark.size = Vector2(128, 18)
	_remark.modulate.a = 0.0
	_edge(_remark)
	# The same line can sit over reeds, lamplight or a dark quay.
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.045,0.049,0.09,0.84)
	backing.set_corner_radius_all(4)
	backing.expand_margin_left = 4
	backing.expand_margin_right = 4
	backing.expand_margin_top = 2
	backing.expand_margin_bottom = 2
	_remark.add_theme_stylebox_override("normal",backing)
	_effort_word = _label(self, 12, GOLD, 600)
	_effort_word.text = "Effort"
	_effort_word.position = Vector2(518, 230.5)
	_effort = Pips.new()
	_effort.reach = 4.6
	_effort.gap = 13.0
	_effort.position = Vector2(564, 240.5)
	add_child(_effort)
	_speaker = _caps(self, 10)
	_speaker.position = Vector2(COLUMN, 242)
	_speaker_rule = _rule(self, Rect2(COLUMN, 259, 190, 0.67))
	_text = _label(self, 15, CREAM)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.position = Vector2(COLUMN, 264)
	_text.size = Vector2(336, 60)
	_keys = HBoxContainer.new()
	_keys.alignment = BoxContainer.ALIGNMENT_END
	_keys.add_theme_constant_override("separation", 5)
	_keys.position = Vector2(328, 337)
	_keys.size = Vector2(KEYS, 16)
	add_child(_keys)
	_pointer = TextureRect.new()
	_pointer.texture = load(UiArt.DIR + "turn_arrow.png")
	_pointer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_pointer)
	_pointer.hide()
	_menu.hide()


func _plate(u: BattleRules.Unit) -> Plate:
	var p := Plate.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.coming.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(p.coming)
	add_child(p)
	move_child(p, 1)
	var half := 42.0
	var gap := 10.0 if u.full_guard < 5 else 7.6
	if u.foe:
		half = 50.0
	var y := -40.0 if u.foe else -20.0
	var more := _more()
	p.who = _caps(p, Tv.pt(9))
	p.who.add_theme_color_override("font_color", CREAM)
	p.level = _label(p, Tv.pt(10), TAN, 520)
	if not u.foe:
		p.hp = _label(p, Tv.pt(11), CREAM, 580)
	# A long name makes the plate wider, so it never runs into the number.
	p.who.text = name_of(u.id)
	var number := p.level if u.foe else p.hp
	number.text = "Lv %d" % u.c.level if u.foe else "%d/%d" % [u.top, u.top]
	half = maxf(half, ceilf((p.who.get_minimum_size().x + number.get_minimum_size().x + 6) * 0.5))
	p.who.position = Vector2(-half, y - 15 - more)
	p.bar = Bar.new(half * 2)
	p.bar.position = Vector2(-half, y)
	p.add_child(p.bar)
	p.state = _label(p, Tv.pt(10), COLD, 560)
	p.state.size = Vector2(160, 12)
	p.state.position = Vector2(-80, y - 29 - more * 2)
	p.state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not u.foe:
		p.level.position = Vector2(-half, y + 3)
		p.growth = Bar.new(half * 2, 2.5)
		p.growth.position = Vector2(-half, y + 5.5)
		p.growth.fill.color = COLD
		p.growth.fill.size.x = p.growth.size.x * u.c.progress()
		p.growth.hide()
		p.add_child(p.growth)
		if Game.options.exp_bar:
			_show_growth(p)
		p.hp.size = Vector2(40, 16)
		p.hp.position = Vector2(half - 40, y - 17 - more)
		p.hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return p
	p.level.size = Vector2(40, 12)
	p.level.position = Vector2(half - 40, y - 16 - more)
	p.level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.guard = Pips.new()
	p.guard.position = Vector2(-half, y + 12)
	p.guard.gap = gap
	p.guard.reach = 3.6 if u.full_guard < 5 else 3.0
	p.add_child(p.guard)
	for i in u.acts:
		var plan := PlanBadge.new()
		plan.position.y = y + 31
		p.coming.add_child(plan)
		p.plans.append(plan)
	return p


func _build_result() -> void:
	_result = Control.new()
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_result)
	_label(_result, 13, CREAM, 640).position = Vector2(NOTES, 256)
	var word := _label(_result, 13, TAN)
	word.text = "Damage"
	word.position = Vector2(NOTES, 275)
	_result_tag = _label(_result, 12, TAN, 520)
	_result_tag.position.y = 257
	_result_types = Control.new()
	_result_types.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.add_child(_result_types)
	_result_damage = _label(_result, 16, CREAM, 700)
	_result_damage.position = Vector2(NOTES + 60, 272)
	_result_guard_word = _label(_result, 13, TAN)
	_result_guard_word.text = "Guard"
	_result_guard_word.position.x = NOTES
	_result_guard = Pips.new()
	_result_guard.position.x = NOTES + 60
	_result.add_child(_result_guard)
	_result_left = _label(_result, 13, TAN)
	_result_extra = _label(_result, 13, CREAM)
	_result_extra.position.x = NOTES
	_result_next = _label(_result, 12, TAN)
	_result_next.position.x = NOTES
	_result.hide()


func _show_keys(pairs: Array) -> void:
	var points := Tv.pt(11)
	_write_keys(pairs, points)
	while points > 11 and _keys.get_combined_minimum_size().x > KEYS:
		points -= 1
		_write_keys(pairs, points)


func _write_keys(pairs: Array, points: int) -> void:
	for c in _keys.get_children():
		c.free()
	for i in pairs.size():
		_keys.add_child(KeyRow.cap(pairs[i][0], points - 1))
		_label(_keys, points, CREAM).text = pairs[i][1] + ("   " if i + 1 < pairs.size() else "")


func _picture(parent: Node, rect: Rect2) -> TextureRect:
	var p := TextureRect.new()
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = rect.position
	p.size = rect.size
	parent.add_child(p)
	return p


func _rule(parent: Node, rect: Rect2) -> TextureRect:
	var r := _picture(parent, rect)
	r.texture = DialogueBox._fade(Color(GOLD, 0.8), Color(GOLD, 0.0), false)
	return r


func _label(parent: Node, font_size: float, color: Color, weight := 430) -> Label:
	var l := Label.new()
	DialogueBox.style_body(l)
	l.add_theme_font_override("font", DialogueBox.type_face(DialogueBox.FONT, weight))
	l.add_theme_font_size_override("font_size", roundi(font_size))
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


## A dark edge, for words over the scene: lit windows sit right behind them.
func _edge(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color("#0A0C14D8"))
	l.add_theme_constant_override("outline_size", 5)


func _caps(parent: Node, font_size: int) -> Label:
	var l := _label(parent, font_size, GOLD, 640)
	l.uppercase = true
	l.add_theme_font_override("font", DialogueBox.type_face(DialogueBox.FONT, 640, 1))
	return l


## The opponent, as Rook knows them: "Ferris", or "The night watchman".
func _boss() -> String:
	var id: String = _battle.get("opponent", "")
	if GameData.speaker(id).is_empty():
		return ""
	var said := GameData.speaker_phrase(id, Game.state)
	return said.left(1).to_upper() + said.substr(1)
