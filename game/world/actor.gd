class_name Actor
extends Node2D
## A character standing on the 16 px grid. Feet sit on the bottom of its
## cell. Uses 3-frame walk strips from res://art/sprites/<sprite_set>/
## (walk_down_0..2, walk_up_0..2, walk_right_0..2; left is right mirrored)
## and falls back to a coloured placeholder.

signal step_finished(cell: Vector2i)

const TILE := 16
const WALK_SPEED := 4.0
const RUN_SPEED := 8.0

@export var sprite_set := ""
@export var placeholder_color := Color(0.6, 0.5, 0.4)
@export var placeholder_size := Vector2i(10, 20)

var cell := Vector2i.ZERO:
	set(v):
		cell = v
		if not moving:
			position = cell_to_pos(v)
var facing := Vector2i.DOWN:
	set(v):
		facing = v
		_update_frame()
var moving := false

var _sprite: Sprite2D
var _frames := {}  # "down"/"up"/"right" -> Array[Texture2D]
var _idle_frames := {}  # dir -> 2 frames that alternate while standing
var _idle_t := 0.0
var _pose: Texture2D
var _icon: Sprite2D
var _step_phase := 0
var _tween: Tween


static func cell_to_pos(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE)


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	# Feet occlude lamplight, so people and creatures cast soft shadows.
	var occ := LightOccluder2D.new()
	occ.occluder = OccluderPolygon2D.new()
	occ.occluder.polygon = PackedVector2Array([Vector2(-4, -3), Vector2(4, -3), Vector2(4, 0), Vector2(-4, 0)])
	add_child(occ)
	_load_frames()
	_update_frame()
	queue_redraw()


func step_to(target: Vector2i, speed := WALK_SPEED) -> void:
	if target != cell:
		var d := target - cell
		if absi(d.x) + absi(d.y) == 1:
			facing = d
	cell = target
	_pose = null
	moving = true
	_step_phase = 1 - _step_phase
	_update_frame(1 + _step_phase)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", cell_to_pos(target), 1.0 / speed)
	_tween.tween_callback(_on_step_done)


func set_pose(pose: String) -> void:
	var path := "res://art/sprites/%s/pose_%s.png" % [sprite_set, pose]
	_pose = load(path) if ResourceLoader.exists(path) else null
	_update_frame()


func show_icon(icon: String, seconds := 1.5) -> void:
	var path := "res://art/sprites/icons/%s.png" % icon
	if not ResourceLoader.exists(path):
		return
	if _icon == null:
		_icon = Sprite2D.new()
		add_child(_icon)
	_icon.texture = load(path)
	_icon.position = Vector2(0, -_height() - 8)
	_icon.visible = true
	get_tree().create_timer(seconds).timeout.connect(func(): if is_instance_valid(_icon): _icon.visible = false)


func _process(delta: float) -> void:
	if moving or _idle_frames.is_empty() or _pose != null:
		return
	_idle_t += delta
	var key := _dir_key()
	if _idle_frames.has(key):
		var tex: Texture2D = _idle_frames[key][int(_idle_t / 0.8) % 2]
		if _sprite.texture != tex:
			_sprite.texture = tex


func _dir_key() -> String:
	if facing == Vector2i.UP:
		return "up"
	if facing.x != 0:
		return "right"
	return "down"


func _on_step_done() -> void:
	moving = false
	position = cell_to_pos(cell)
	_update_frame()
	step_finished.emit(cell)


func _load_frames() -> void:
	if sprite_set == "":
		return
	var base := "res://art/sprites/%s/" % sprite_set
	for dir in ["down", "up", "right"]:
		var list: Array[Texture2D] = []
		for i in 3:
			var path := base + "walk_%s_%d.png" % [dir, i]
			if ResourceLoader.exists(path):
				list.append(load(path))
		if list.size() == 3:
			_frames[dir] = list
			continue
		# Standing characters: idle_<dir>.png or a 2-frame idle_<dir>_0/1.
		var idle: Array[Texture2D] = []
		for path in [base + "idle_%s.png" % dir, base + "idle_%s_0.png" % dir, base + "idle_%s_1.png" % dir]:
			if ResourceLoader.exists(path):
				idle.append(load(path))
		if not idle.is_empty():
			_frames[dir] = [idle[0], idle[0], idle[0]] as Array[Texture2D]
			if idle.size() > 1:
				_idle_frames[dir] = idle
	if not _frames.has("right") and _frames.has("down"):
		_frames["right"] = _frames["down"]


func _update_frame(i := 0) -> void:
	if _sprite == null:
		return
	var tex: Texture2D = _pose
	var flip := facing == Vector2i.LEFT
	if tex == null:
		var key := _dir_key()
		if _frames.has(key):
			tex = _frames[key][i]
	_sprite.texture = tex
	_sprite.flip_h = flip
	if tex:
		_sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	queue_redraw()


func _height() -> int:
	return _sprite.texture.get_height() if _sprite and _sprite.texture else placeholder_size.y


func _draw() -> void:
	if _sprite and _sprite.texture:
		return
	var s := Vector2(placeholder_size)
	draw_rect(Rect2(Vector2(-s.x / 2, -s.y), s), placeholder_color)
	draw_rect(Rect2(Vector2(-s.x / 2, -s.y), s), Color(0.08, 0.07, 0.1), false, 1.0)
	var eye := Vector2(facing) * 3.0 + Vector2(0, -s.y + 5)
	draw_rect(Rect2(eye - Vector2(1, 1), Vector2(2, 2)), Color(0.1, 0.08, 0.1))
