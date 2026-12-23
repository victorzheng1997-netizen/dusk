class_name ExamineCues
extends CanvasLayer
## Shows what Rook can use. A small twinkle marks a thing with something new
## to say once Rook is a few steps away. Within reach, the prompt floats over
## whatever Confirm would use. Both are drawn on the 640 x 360 UI grid.

## Where the light catches each thing, in metres.
const POINTS := {
	"fire_bakery": Vector3(13.72, 0.74, -0.55),
	"fire_record": Vector3(0.12, 1.08, -0.92),
	"fire_notebook": Vector3(-0.3, 1.12, -1.6),
	"missing_fridge": Vector3(4.12, 1.48, -1.91),
	"missing_desk": Vector3(-0.76, 0.92, -0.81),
	"missing_phone": Vector3(3.65, 1.18, -2.16),
	"ada_cups": Vector3(-4.5, 1.95, -2.94),
	"ada_note": Vector3(-1.42, 1.08, -2.45),
	"ada_coat": Vector3(0.58, 1.7, -3.32),
	"ada_chair": Vector3(2.6, 1.15, -2.48),
	"ada_tea": Vector3(-3.85, 1.25, 1.22),
	"ada_boots": Vector3(-1.2, 0.42, 3.07),
	"ada_knitting": Vector3(3.5, 0.62, -1.28),
	"ada_clock": Vector3(3.2, 2.5, -3.44),
	"rook_bed": Vector3(-3.1, 0.78, -1.5),
	"rook_photo": Vector3(1.45, 1.35, -1.88),
	"rook_chair": Vector3(-3.7, 1.15, 1.42),
	"inn_fire": Vector3(0.4, 3.4, -3.7),
	"inn_bed": Vector3(-2.1, 0.8, -1.4),
	"inn_books": Vector3(3.05, 1.25, -1.87),
	"ada_bowl": Vector3(7.1, 0.5, -3.7),
	"pier_end": Vector3(4.4, 0.1, 13.3),
	"old_skiff": Vector3(-14.2, 0.75, -1.3),
	"tide_staff": Vector3(26.6, 1.9, 1.08),
	"night_bell": Vector3(12.85, 2.0, -0.52),
	"yard_rest": Vector3(-4.2, 1.4, -2.09),
	"works_tins": Vector3(-7.3, 1.0, -1.89),
	"works_pulley": Vector3(-5.95, 2.6, -2.26),
	"ledger": Vector3(0.35, 1.55, -0.61),
	"office_files": Vector3(-0.9, 2.1, -2.71),
	"office_coat": Vector3(-4.95, 2.1, -1.78),
	"office_glass": Vector3(4.4, 2.2, -3.17),
	# Chapter 2's maps (game/tools/build_paper.gd).
	"records_notices": Vector3(-2.42, 1.28, -3.3),
	"records_courtyard": Vector3(-5.83, 1.5, -3.32),
	"kennel_books": Vector3(6.0, 0.95, -2.6),
	"kennel_washhouse": Vector3(-0.4, 1.6, -2.45),
	"kennel_kettle": Vector3(3.6, 1.2, -3.85),
	"kennel_runs": Vector3(-6.0, 1.0, -1.65),
	"pen_loading": Vector3(3.5, 1.0, 3.5),
	"feed_phone": Vector3(-1.4, 1.5, -2.35),
	"kit_pups": Vector3(3.9, 0.6, -2.6),
}
## Prompts float just above the point, except where that would hide the thing.
const PROMPTS := {"inn_fire": Vector3(0.4, 2.3, -3.7)}
## People, a sleeping seal, stairs and a grave. Nothing sparkles on a grave.
const NO_TWINKLE := ["fire_lane", "fire_door", "missing_gate", "inn_regulars", "ring_rest", "ada_grave", "go_up"]
const NEAR := 2.2
const FAR := 3.2
const CREAM := Color("#FFF8E6")
## Arm length of the star in pixels, one entry per frame.
const STAR := [0, 1, 3, 5, 3, 1, 0, 0, 0, 0, 0]
const STAR_FPS := 8.0

var plate := PanelContainer.new()
## The button that uses it.
var key := KeyRow.cap("confirm", 12)
var word := Label.new()
## Who it is, over the key, in the dialogue's gold capitals. Strangers go by a
## description until Rook learns their name.
var who := Label.new()
var stars := Control.new()

var _room: Harbour
var _fresh := {}
var _stale := true
var _target := {}
var _time := 0.0
var _tops := {}
var _had_stars := false
var _sized := 12


func _init(room: Harbour) -> void:
	_room = room
	name = "ExamineCues"
	layer = 7  # Above the grade, below the words.


func _ready() -> void:
	stars.draw.connect(_draw_stars)
	add_child(stars)
	# Only the key and its word sit on the dark plate. The name floats above,
	# outlined, so it doesn't make the plate grow.
	plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	plate.add_child(stack)
	who.uppercase = true
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.add_theme_font_override("font", DialogueBox.type_face(DialogueBox.FONT, 640, 1))
	who.add_theme_font_size_override("font_size", 10)
	who.add_theme_color_override("font_color", DialogueBox.GOLD)
	who.add_theme_color_override("font_outline_color", Color("#171625"))
	who.add_theme_constant_override("outline_size", 4)
	who.hide()
	stack.add_child(who)
	var backing := PanelContainer.new()
	backing.add_theme_stylebox_override("panel", _box(Color("#171625e6"), 4, 7, 1))
	backing.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(backing)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	backing.add_child(row)
	word.add_theme_font_override("font", DialogueBox.FONT)
	word.add_theme_font_size_override("font_size", 12)
	for l: Label in [key, word]:
		row.add_child(l)
	word.add_theme_color_override("font_color", DialogueBox.CREAM)
	plate.hide()
	add_child(plate)
	Game.busy_changed.connect(_on_busy)


func _size_words() -> void:
	_sized = Tv.pt(12)
	who.add_theme_font_size_override("font_size", Tv.pt(10))
	for l: Label in [key, word]:
		l.add_theme_font_size_override("font_size", _sized)


static func _box(color: Color, left: int, right: int, tall: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(2)
	box.content_margin_left = left
	box.content_margin_right = right
	box.content_margin_top = tall
	box.content_margin_bottom = tall
	return box


func _on_busy(busy: bool) -> void:
	_stale = true
	if busy:
		plate.hide()
		stars.hide()


func _process(delta: float) -> void:
	update(delta)


func update(delta: float) -> void:
	_time += delta
	stars.visible = not Game.busy and not Harbour.Eight.walking()
	_target = {} if Game.busy else _room._interaction_target()
	plate.visible = not _target.is_empty()
	if plate.visible:
		var next_word := _room.action_for(_target)
		var next_who := _room.name_for(_target)
		if word.text != next_word or who.text != next_who or _sized != Tv.pt(12):
			_size_words()
			word.text = next_word
			who.text = next_who
			who.visible = next_who != ""
			plate.reset_size()
		plate.position = _place(_anchor())
	if _stale and not Game.busy:
		recheck()
	var has_fresh := not Game.busy and not _fresh.is_empty()
	if has_fresh or _had_stars:
		stars.queue_redraw()
		_had_stars = has_fresh


func showing_for(spot: Trigger) -> bool:
	return plate.visible and _target.get("spot") == spot


## Props placed at runtime supply their own position on the map.
static func _point(spot: Trigger) -> Vector3:
	return POINTS.get(spot.trigger_id, spot.prompt_point)


## After a look: remember what it would say if asked again.
func looked_at(label: String) -> void:
	for spot: Trigger in _room.triggers():
		if spot.dlg_label == label and _point(spot).is_finite():
			Game.state.looked[label] = _words(label).hash()
	_stale = true


## Read every thing's words again. Only needed when the story has moved.
func recheck() -> void:
	_stale = false
	_fresh = {}
	for spot: Trigger in _room.triggers():
		if not _point(spot).is_finite() or not spot.is_active(Game.state):
			continue
		var words := _words(spot.dlg_label)
		if words != "" and Game.state.looked.get(spot.dlg_label) != words.hash():
			_fresh[spot] = true


static func _words(label: String) -> String:
	return DlgRunner.preview(Game.story, Game.state, label)


## How brightly a thing twinkles: 0 when far away or with nothing new.
func strength(spot: Trigger) -> float:
	if _stale:
		recheck()
	if not _fresh.has(spot):
		return 0.0
	return 1.0 - smoothstep(NEAR, FAR, spot.distance_to_point(_room.rook.global_position))


func _draw_stars() -> void:
	if Game.busy:
		return
	var i := 0
	for spot: Trigger in _room.triggers():
		i += 1
		var glow := strength(spot)
		# The prompt takes over within reach.
		if glow < 0.05 or _target.get("spot") == spot:
			continue
		# Neighbours take turns.
		var arm: int = STAR[int(_time * STAR_FPS + i * 4) % STAR.size()]
		if arm == 0:
			continue
		var at := _screen(_point(spot)).round()
		var tint := Color(CREAM, glow)
		stars.draw_rect(Rect2(at - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), tint)
		stars.draw_rect(Rect2(at - Vector2(0, arm), Vector2(1, arm * 2 + 1)), tint)
		if arm > 2:
			stars.draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3)), tint)


## A point in the world on the UI grid. Worked out by hand because
## unproject_position lags a frame behind a camera that has just cut.
func _screen(at: Vector3) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	var local := cam.get_global_transform_interpolated().affine_inverse() * at
	var grid := Vector2(Options.GRID)
	var scale := grid.y * 0.5 / (tan(deg_to_rad(cam.fov) * 0.5) * maxf(-local.z, 0.1))
	return grid * 0.5 + Vector2(local.x, -local.y) * scale


## Where the last frame showed someone, between two physics ticks.
func _drawn(who: Walker) -> Vector3:
	return who.get_global_transform_interpolated().origin


func _anchor() -> Vector3:
	if _target.actor:
		return _drawn(_target.actor) + Vector3.UP * _height(_target.actor)
	var spot: Trigger = _target.spot
	if spot.prompt_point.is_finite():
		return spot.prompt_point + Vector3.UP * 0.12
	if PROMPTS.has(spot.trigger_id):
		return PROMPTS[spot.trigger_id]
	return POINTS.get(spot.trigger_id, spot.global_position + Vector3.UP * 0.9) + Vector3.UP * 0.12


## Feet to the top painted row, so prompts sit as close to Wick as to Kit.
func _height(who: Walker) -> float:
	var tex := who._sprite.texture
	if not _tops.has(tex):
		_tops[tex] = tex.get_height() - tex.get_image().get_used_rect().position.y
	return who._sprite.position.y + WorldScale.px(_tops[tex]) + 0.08


## Where Rook stands on screen.
func rook_rect() -> Rect2:
	var at := _drawn(_room.rook)
	var feet := _screen(at)
	var head := _screen(at + Vector3.UP * _height(_room.rook))
	var half := (feet.y - head.y) * 0.2
	return Rect2(feet.x - half, head.y, half * 2.0, feet.y - head.y).abs()


func _place(at: Vector3) -> Vector2:
	var p := _screen(at) - Vector2(plate.size.x * 0.5, plate.size.y)
	p = p.clamp(Vector2(6, 6), Vector2(Options.GRID) - plate.size - Vector2(6, 6)).round()
	# Doors behind the camera side would cover Rook. Float over them instead.
	var body := rook_rect()
	if Rect2(p, plate.size).intersects(body):
		p.y = floorf(body.position.y - plate.size.y - 2.0)
		if p.y < 6.0:
			p = Vector2(minf(ceilf(body.end.x + 4.0), Options.GRID.x - 6.0 - plate.size.x), 6.0)
	return p
