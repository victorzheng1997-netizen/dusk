class_name EndingCard
extends Control
## Greyhallow above the quay. Recompose the harbour's own sky and roofs
## at two source pixels per UI unit. The skyline stays still in the wind.

const SKY := "res://art/world/backdrops/"
var _moon: TextureRect
var _clouds: TextureRect
var _light: TextureRect
var _caption: Label
var _hint: Label
var _time := 0.0
var _dark: ColorRect
var _reveal: TextureRect
var _quote: Label
var _continuation: Label
var _return_hint: Label


func _ready() -> void:
	size = Vector2(640, 360)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_layer("sky_b", -208, -37)
	_moon = _layer("moon", 57, 17, Color(1.6, 1.5, 1.4))
	_clouds = _layer("clouds", -100, 7)
	_layer("lighthouse", 18, 44, Color("#ADA6B8"))
	_light = _layer("lighthouse_glow", 18, 44)
	_layer("hill_roofs", 29, 76, Color("#938C9D"))
	_layer("hill_roofs", 128, 70, Color("#A8A1AD"))
	_layer("tree_a", 274, 34, Color("#4E5064"))
	_layer("chapel", 207, 27, Color("#B5ABBB"))
	_layer("chapel_glow", 207, 27)
	_layer("tree_b", -44, 60, Color("#57596D"))
	_layer("hill_roofs", -28, 97, Color("#686478"))
	_layer("hill_roofs", 63, 88, Color("#59576A"))
	_layer("hill_roofs", 165, 94, Color("#535164"))
	_layer("hill_roofs", 251, 88, Color("#414156"))
	# Let the near roofs fall away to ink behind the caption.
	var shade := TextureRect.new()
	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.colors = PackedColorArray([Color("#14142100"), Color("#141421")])
	wash.fill_from = Vector2(0, 0.46)
	wash.fill_to = Vector2(0, 0.63)
	wash.width = 1
	wash.height = 360
	shade.texture = wash
	shade.size = size
	add_child(shade)
	_caption = _label(124, 23, Color("#F3E5CC"))
	_hint = _label(158, 10, Color("#DBB795"))
	Controls.prompt(_hint, "{confirm}   Continue")
	_dark = ColorRect.new()
	_dark.size = size
	_dark.color = Color("#141421")
	add_child(_dark)
	hide()
	set_process(false)


func _layer(id: String, x: int, y: int, tint := Color.WHITE) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(SKY + id + ".png")
	rect.position = Vector2(x, y) * 2
	rect.scale = Vector2(0.5, 0.5)
	rect.modulate = tint
	if id.ends_with("_glow"):
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rect.material = glow
	add_child(rect)
	return rect


func _label(y: int, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.position.y = y * 2
	label.size.x = 640
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size * 2)
	label.self_modulate = tint
	add_child(label)
	return label


## The office painting covers the skyline. Load it only at the reveal.
func _build_reveal() -> void:
	_reveal = TextureRect.new()
	_reveal.texture = load("res://art/title/doorway.png")
	_reveal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reveal.size = size
	add_child(_reveal)
	_quote = _label(127, 15, Color("#F3E5CC"))
	_quote.text = "“Mind the spine, Rook. It comes away.”"
	_continuation = _label(151, 11, Color("#F8C786"))
	_return_hint = _label(166, 9, Color("#DBB795"))
	for label in [_quote, _continuation, _return_hint]:
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_outline_color", Color("#141421"))
	Controls.prompt(_return_hint, "{confirm}   Return to the ledger for Chapter 2")
	move_child(_dark, -1)


func present(text: String) -> void:
	var dawn := text.begins_with("First light")
	_moon.visible = not dawn
	_clouds.modulate = Color("#ffd6aa") if dawn else Color.WHITE
	var finale := text == "To be continued"
	if finale and not _reveal:
		_build_reveal()
	if _reveal:
		_reveal.visible = finale
		_quote.visible = finale
		_continuation.visible = finale
		_return_hint.visible = finale
		_continuation.text = text
	_caption.text = text
	_time = 0.0
	show()
	set_process(true)
	_process(0.0)


## The painted card that closes Chapter 1.
func is_last() -> bool:
	return _reveal != null and _reveal.visible


func dismiss() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_dark.modulate.a = 1.0 - smoothstep(0.0, 0.7, _time)
	if _reveal and _reveal.visible:
		_return_hint.modulate.a = smoothstep(5.0, 5.45, _time)
		_quote.modulate.a = smoothstep(0.75, 1.32, _time)
		_continuation.modulate.a = smoothstep(2.7, 3.45, _time)
		return
	_caption.modulate.a = smoothstep(0.58, 1.28, _time)
	_hint.modulate.a = smoothstep(2.5, 2.9, _time)
	_clouds.position.x = -200.0 - floor(sin(_time * 0.055) * 212.0) * 0.5
	_light.modulate.a = 0.12 + 0.88 * pow(maxf(cos((_time - 1.2) * 1.4), 0.0), 6.0)
