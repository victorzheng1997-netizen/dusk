class_name GrowText
extends Node
## TV mode for a menu or a book. Put one inside a page and every label on it
## grows until it would touch a neighbour or leave the panel it sits on.
## Labels of one kind side by side stay the same size as each other. It looks
## at what's on the page, so a new page needs nothing done to it.

const BASE := "tv_base"      # the size its page asked for
const GIVEN := "tv_given"    # the size it has now
const AREA := "tv_area"      # its own size, before larger words stretched it
const WITH := "tv_with"      # set by a page: this label sizes with these, not with its kind
const FOOT := "tv_foot"      # set by a page: its words end above here, in its parent
const OWN := "tv_own"        # set by a page: this label has seen to its own size
const EDGE := 1.0            # inside a panel
const APART := 4.0           # between two pieces of text on a line
const LINES := 1.5           # and between one line's letters and the next
const SCREEN := Rect2(0, 0, 640, 360)

var _page: Control
var _last := 0
var _grown := false


func _init(page: Control) -> void:
	_page = page
	name = "GrowText"
	process_priority = 1000  # After the page has said what it says.
	process_mode = Node.PROCESS_MODE_ALWAYS
	page.add_child(self)


func _process(_delta: float) -> void:
	if (Tv.on() or _grown) and _page.is_visible_in_tree():
		# Containers place their rows at the end of the frame. Go after them.
		(func(): refresh.call_deferred()).call_deferred()


## Works the sizes out again if anything on the page has changed.
func refresh() -> void:
	if not Tv.on():
		if _grown:
			for l: Label in _page.find_children("*", "Label", true, false):
				if l.has_meta(GIVEN):
					_give(l, _base(l), _base(l))
			for c: ColorRect in _page.find_children("*", "ColorRect", true, false):
				if _is_dot(c):
					c.self_modulate.a = 1.0
			_grown = false
			_last = 0
		return
	var labels := _labels()
	var seen := []
	for l in labels:
		seen.append_array([l.get_instance_id(), l.text, l.global_position, _area(l), _base(l)])
	var now := hash(seen)
	if now == _last:
		return
	_last = now
	_grown = true
	_solve(labels)


func _labels() -> Array[Label]:
	var out: Array[Label] = []
	for l: Label in _page.find_children("*", "Label", true, false):
		# A button prompt sizes its own words. A lone symbol is a drawing.
		var said := l.text.strip_edges()
		if l.is_visible_in_tree() and (said.length() > 1 or said.is_valid_int()) and not l.has_meta(OWN) and not l.has_node("Keys") and l.get_parent() is not KeyRow:
			out.append(l)
	return out


static func _base(l: Label) -> int:
	var size := l.get_theme_font_size("font_size")
	return l.get_meta(BASE) if l.has_meta(GIVEN) and l.get_meta(GIVEN) == size else size


## The room its page gave it. Larger words stretch a label.
static func _area(l: Label) -> Vector2:
	if l.has_meta(AREA) and l.get_meta(GIVEN) == l.get_theme_font_size("font_size"):
		var was: Vector2 = l.get_meta(AREA)
		var most := was.max(l.get_minimum_size()) + Vector2.ONE
		if l.size.x > was.x - 0.1 and l.size.y > was.y - 0.1 and l.size.x <= most.x and l.size.y <= most.y:
			return was
	return l.size


## Where its words fall on the page at a size.
static func _words(l: Label, points: int) -> Rect2:
	var font := l.get_theme_font("font")
	var said := l.text.to_upper() if l.uppercase else l.text
	var pad := l.get_theme_stylebox("normal")
	var area := Rect2(l.global_position, _area(l)).grow_individual(-pad.get_margin(SIDE_LEFT), -pad.get_margin(SIDE_TOP),
		-pad.get_margin(SIDE_RIGHT), -pad.get_margin(SIDE_BOTTOM))
	var size: Vector2
	if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
		size = font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, points)
	else:
		size = font.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, points)
	var rows := maxi(1, roundi(size.y / font.get_height(points)))
	size.y += (rows - 1) * l.get_theme_constant("line_spacing")
	var at := area.position
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER: at.x += (area.size.x - size.x) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT: at.x += area.size.x - size.x
	var spare := maxf(0.0, area.size.y - size.y)
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER: at.y += spare / 2.0
		VERTICAL_ALIGNMENT_BOTTOM: at.y += spare
	return Rect2(at, size)


## The letters alone, without the empty space a line keeps above and below.
static func _ink(l: Label, points: int) -> Rect2:
	var line := l.get_theme_font("font").get_height(points)
	return _words(l, points).grow_individual(0, line * -0.18, 0, line * -0.14)


static func _wraps_taller(l: Label, points: int) -> bool:
	var tall := _words(l, points).size.y
	return (l.get_parent() is Container and tall > _area(l).y + 0.5) or (l.has_meta(FOOT) and l.position.y + tall > l.get_meta(FOOT))


## Everything drawn on the page that words shouldn't run into.
func _things() -> Array[Rect2]:
	var out: Array[Rect2] = [SCREEN]
	for c: Control in _page.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c is Label:
			continue
		if c is ColorRect and (c.color.a < 0.05 or _is_dot(c)):
			continue
		if c is ColorRect or c is Panel or c is TextureRect or c.has_meta("solid"):
			out.append(c.get_global_rect())
	return out


static func _is_dot(c: ColorRect) -> bool:
	return c.size.x <= 1.0 and c.size.y <= 1.0


func _solve(labels: Array[Label]) -> void:
	var things := _things()
	var base: Array[int] = []
	var kind: Array[Array] = []
	var more := {}
	for l in labels:
		var size := _base(l)
		base.append(size)
		kind.append([l.get_meta(WITH), size] if l.has_meta(WITH) else [l.get_parent().get_instance_id(), size, l.get_theme_font("font").get_instance_id()])
		more[kind[-1]] = 3 if size <= 16 else (2 if size <= 20 else 0)
	# What each could run into at its largest. The rest never matters.
	var plain: Array[Rect2] = []
	var large: Array[Rect2] = []
	for i in labels.size():
		plain.append(_ink(labels[i], base[i]))
		large.append(_ink(labels[i], base[i] + more[kind[i]]))
	var within: Array[Array] = []
	var beside: Array[Array] = []
	for i in labels.size():
		within.append([])
		beside.append([])
		for t in things:
			if t.grow(0.5).encloses(plain[i]):
				if not t.grow(-EDGE).encloses(large[i]):
					within[i].append(t.grow(-EDGE).merge(plain[i]))
			elif not t.intersects(plain[i]) and t.intersects(large[i]):
				beside[i].append(t)
	var pairs := []
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			if not _near(plain[i], plain[j]) and _near(large[i], large[j]):
				pairs.append([i, j])
	# Take a point off whatever doesn't fit until everything does.
	var going := true
	while going:
		going = false
		var words: Array[Rect2] = []
		for i in labels.size():
			words.append(_ink(labels[i], base[i] + more[kind[i]]))
		var less := {}
		for i in labels.size():
			if more[kind[i]] > 0 and (_wraps_taller(labels[i], base[i] + more[kind[i]])
					or within[i].any(func(t): return not t.encloses(words[i])) or beside[i].any(func(t): return t.intersects(words[i]))):
				less[kind[i]] = true
		for p in pairs:
			if _near(words[p[0]], words[p[1]]):
				var a: int = more[kind[p[0]]]
				var b: int = more[kind[p[1]]]
				if a > 0 and a >= b:
					less[kind[p[0]]] = true
				if b > 0 and b >= a:
					less[kind[p[1]]] = true
		for k in less:
			more[k] -= 1
			going = true
	for i in labels.size():
		_give(labels[i], base[i], base[i] + more[kind[i]])
	_clear_leaders(labels, base, kind, more)


static func _near(a: Rect2, b: Rect2) -> bool:
	return a.grow_individual(APART, LINES, 0, 0).intersects(b.grow_individual(APART, LINES, 0, 0))


static func _give(l: Label, base: int, size: int) -> void:
	var area := _area(l)
	l.set_meta(BASE, base)
	l.set_meta(GIVEN, size)
	l.set_meta(AREA, area)
	l.add_theme_font_size_override("font_size", size)
	if not l.get_parent() is Container:
		l.size = area
		# A label only learns that its words are smaller again later.
		if size == base:
			l.set_deferred("size", area)


## Dotted leaders start where the smaller words ended. Drop the dots now under them.
func _clear_leaders(labels: Array[Label], base: Array[int], kind: Array[Array], more: Dictionary) -> void:
	var words: Array[Rect2] = []
	for i in labels.size():
		words.append(_words(labels[i], base[i] + more[kind[i]]).grow_individual(4, 0, 4, 0))
	for c: ColorRect in _page.find_children("*", "ColorRect", true, false):
		if _is_dot(c) and c.is_visible_in_tree():
			var at := c.global_position
			c.self_modulate.a = 0.0 if words.any(func(w): return w.has_point(at)) else 1.0
