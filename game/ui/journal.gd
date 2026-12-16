extends RefCounted
## Shared notebook materials and controls on the 640 x 360 canvas.

const Style := preload("res://ui/menu_style.gd")
const CREAM := Color("#F3E5CC")
const BRASS := Color("#F8C786")
const NAVY := Color("#141725")
const INK := Color("#312933")
const WINE := Color("#592D41")
const DUST := Color("#DBB795")
const ROSE := Color("#91465A")
const RULE := Color("#C79E84")
const HAND := preload("res://ui/fonts/Literata-Italic.ttf")
## The party book's pages: the left from x 63, the right from the spine.
const SPINE := 316

static var paper: ShaderMaterial
var page: Control


func _init(parent: Control) -> void:
	page = parent
	if paper:
		return
	paper = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = floor(FRAGCOORD.xy / 2.0);
	float fibre = fract(52.982 * fract(dot(p, vec2(0.06711, 0.00584))));
	float shade = 0.035 * fibre + 0.046 * UV.y + 0.022 * UV.x;
	COLOR.rgb *= vec3(1.0, 0.995, 0.97) - shade * vec3(0.55, 0.85, 1.1);
}
"""
	paper.shader = shader


static func bust(id: String, friend: bool) -> Texture2D:
	var mood := "neutral"
	if id == "gull":
		mood = "trusting" if friend else "wary"
	var path := "res://art/busts/%s_%s.png" % [id, mood]
	return load(path) if ResourceLoader.exists(path) else null


static func rustle(parent: Node, turn := false) -> void:
	var player := parent.get_node_or_null("PaperSound") as AudioStreamPlayer
	if not player:
		player = AudioStreamPlayer.new()
		player.name = "PaperSound"
		player.bus = "Effects"
		player.volume_db = -11
		parent.add_child(player)
	player.stream = preload("res://audio/foley/page.wav") if turn else preload("res://audio/foley/paper.wav")
	player.play()


func rect(x: int, y: int, w: int, h: int, color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = Vector2(x, y)
	bar.size = Vector2(w, h)
	page.add_child(bar)
	return bar


func text(words: String, x: int, y: int, width: int, points: int, ink: Color, center := false) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(width, points + 4)
	Style.print_type(l, 14)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = words
	page.add_child(l)
	return l


func image(texture: Texture2D, x: int, y: int, side: int) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.position = Vector2(x, y)
	sprite.size = Vector2(side, side)
	page.add_child(sprite)
	return sprite


func panel(x: int, y: int, w: int, h: int, fill: Color, edge: Color, radius := 3) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = false
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	page.add_child(p)
	return p


func wash(x: int, y: int, w: int, h: int, colors: Array, stops: Array) -> void:
	var t := TextureRect.new()
	var texture := GradientTexture1D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array(stops)
	texture.gradient.colors = PackedColorArray(colors)
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2(x, y)
	t.size = Vector2(w, h)
	page.add_child(t)


func sheet(x: int, y: int, w: int, h: int) -> void:
	panel(x + 1, y + 4, w, h, DUST, Color("#866D6B"))
	panel(x, y + 2, w, h, CREAM, Color("#C79E84"))
	panel(x, y, w, h, CREAM, DUST)
	var grain := rect(x + 1, y + 1, w - 2, h - 2, CREAM)
	grain.material = paper


func ribbon(x: int, y: int, length: int) -> void:
	var tag := Polygon2D.new()
	tag.polygon = PackedVector2Array([Vector2(0,0),Vector2(15,0),Vector2(15,length),Vector2(8,length-5),Vector2(0,length)])
	tag.color = Color("#91465A")
	var holder := rect(x, y, 15, length, Color.TRANSPARENT)
	holder.add_child(tag)
	rect(x + 2, y, 1, length - 4, Color("#BC7279"))
	rect(x + 12, y, 1, length - 4, WINE)


func binding(x: int, y: int, h: int) -> void:
	wash(x - 14, y, 29, h, [Color(INK, 0), Color(INK, 0.13), Color(INK, 0.47), Color(INK, 0.19), Color(INK, 0)], [0, 0.3, 0.49, 0.65, 1])
	for i in range(y + 15, y + h - 9, 23):
		rect(x - 4, i, 9, 3, Color(INK, 0.68))
		rect(x - 3, i, 7, 1, DUST)



func tabs(labels: Array, x: int, y: int, step: int) -> Array[Label]:
	var result: Array[Label] = []
	for i in labels.size():
		var l := text(labels[i], x + step * i, y, step - 3, 19, CREAM, true)
		Style.print_type(l, 15)
		l.size.y = 28
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.set_border_width_all(1)
		style.anti_aliasing = false
		l.add_theme_stylebox_override("normal", style)
		result.append(l)
	return result


static func select_tab(labels: Array[Label], index: int, baseline: int) -> void:
	for i in labels.size():
		var active := i == index
		var l := labels[i]
		l.position.y = baseline - (5 if active else 0)
		l.add_theme_color_override("font_color", CREAM if active else DUST)
		var style := l.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Color("#91465A") if active else Color("#222F41")
		style.border_color = Color("#BC7279") if active else Color("#54566F")
		style.expand_margin_bottom = 9


func spread(x: int, y: int, w: int, h: int, spine: int, binding_height: int) -> void:
	panel(x + 5, y + 8, w - 2, h - 1, Color(NAVY, 0.66), Color(NAVY, 0.35), 9)
	panel(x, y, w, h, WINE, INK, 7)
	panel(x + 3, y + 3, w - 6, h - 7, WINE, Color("#BC7279"), 5)
	sheet(x + 9, y + 8, spine - x - 9, h - 20)
	sheet(spine, y + 8, x + w - spine - 10, h - 20)
	binding(spine - 1, y + 9, binding_height)
	ribbon(spine - 17, y + h - 17, 29)


## The party book: Party and Moves tabs over a spread with a central spine.
func party_book(active: int) -> void:
	select_tab(tabs(["Party", "Moves"], 76, 24, 68), active, 24)
	spread(54, 49, 532, 254, SPINE, 233)


## A small heading in tracked capitals with a rule under it, and a note on the
## right of the same line.
func heading(words: String, right: String, x: int, w: int) -> Label:
	Style.print_type(text(words, x, 62, w, 19, WINE), 12, "Baskerville", 1)
	var r := text(right, x, 62, w, 19, WINE)
	Style.print_type(r, 13)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rect(x, 88, w, 1, RULE)
	return r


## Wrapped words that shrink until they fit `h`.
func words(said: String, x: int, y: int, w: int, h: int, points: int, ink: Color, family := "Baskerville") -> Label:
	var l := text("", x, y, w, h - 4, ink)
	l.size.y = h
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 0)
	if family == "hand":
		l.add_theme_font_override("font", HAND)
	else:
		l.add_theme_font_override("font", Style.face(family))
	l.add_theme_font_size_override("font_size", points)
	l.text = said
	while points > 10 and l.get_line_count() * l.get_line_height() > h:
		points -= 1
		l.add_theme_font_size_override("font_size", points)
	return l


## A dotted leader from x0 to x1, for ledgers.
func dots(x0: float, x1: float, y: int, ink := Color("#9E8078")) -> void:
	var x := int(ceilf(x0 / 4.0) * 4.0)
	while x < x1:
		rect(x, y, 1, 1, ink)
		x += 4


## Type icons with their names, from x. Returns where they end.
func types(kinds: Array, x: int, y: int, ink: Color, side := 14) -> int:
	for kind: String in kinds:
		var icon := image(UiArt.type_icon(kind), x, y + 2, side)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var l := text(kind, x + side + 4, y, 60, side, ink)
		Style.print_type(l, 13)
		l.size.x = ceilf(l.get_minimum_size().x) + 1
		x += side + 14 + int(l.size.x)
	return x
