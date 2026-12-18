class_name FlickerLight
extends OmniLight3D
## Warm light that breathes: energy wanders within base_energy * (1 ± flicker).

@export var base_energy := 1.0
@export var flicker := 0.0:
	set(v):
		flicker = v
		if is_inside_tree():
			set_process(flicker > 0.0)
@export var speed := 6.0

var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.seed = randi()
	_noise.frequency = 0.5


func _ready() -> void:
	set_process(flicker > 0.0)


func sample(t: float) -> void:
	light_energy = base_energy * (1.0 + flicker * _noise.get_noise_1d(t * speed))


func _process(_delta: float) -> void:
	sample(Time.get_ticks_msec() / 1000.0)
