class_name LampLight
extends PointLight2D
## A warm point light with optional flicker. With mirror_with_actor, its x
## offset flips with the parent Actor's facing (Wick's tail flame).

@export var light_color := Color(1.0, 0.75, 0.4):
	set(v):
		light_color = v
		color = v
@export var base_energy := 1.0
@export var flicker := 0.0
@export var radius := 1.0
@export var mirror_with_actor := false
## Soft shadows from LightOccluder2D (props, people).
@export var cast_shadows := false

static var _tex: GradientTexture2D

var _t := 0.0
var _base_x := 0.0
var _seed := 0.0


func _ready() -> void:
	texture = _radial()
	color = light_color
	energy = base_energy
	texture_scale = radius
	shadow_enabled = cast_shadows
	if cast_shadows:
		shadow_filter = Light2D.SHADOW_FILTER_PCF13
		shadow_filter_smooth = 4.0
		shadow_color = Color(0.0, 0.0, 0.02, 0.6)
	_base_x = absf(position.x)
	_seed = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta
	if flicker > 0.0:
		var n := sin(_t * 11.0 + _seed) * 0.5 + sin(_t * 17.3 + _seed * 2.0) * 0.3 + sin(_t * 5.1) * 0.2
		energy = base_energy * (1.0 + flicker * n)
	if mirror_with_actor and get_parent() is Actor:
		if _base_x == 0.0:
			_base_x = absf(position.x)
		var f: Vector2i = get_parent().facing
		# The flame trails behind: left of the body when facing right.
		position.x = -_base_x if f.x >= 0 else _base_x


static func _radial() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.width = 64
		_tex.height = 64
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
	return _tex
