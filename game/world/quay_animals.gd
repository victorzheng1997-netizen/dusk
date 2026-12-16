extends Node3D
## Scenery only. These birds have no connection to Gull or the boat encounter.

const CAT_START := Vector3(-10.85, 0, -2.84)
const CAT_END := Vector3(-7.15, 0, -2.84)
const PERCHES := [Vector3(-3.15, 0, 2.28), Vector3(1.5, 0, 2.28)]
const FLIGHT_TIME := 2.2
const REST_TIME := 8.0
const FLAP_OFFSETS := [3, 0, 10, 0]
const FLY := [0, 1, 2, 1, 3, 1, 2, 1]

var _cat: Sprite3D
var _birds: Array[Sprite3D] = []
var _cat_time := 0.0
var _bird_time := 0.0
var _cat_frames: Array[Texture2D] = []
var _bird_frames: Array[Texture2D] = []


func _ready() -> void:
	_cat_frames = _frames("cat", ["idle_right_0", "idle_right_1", "pose_sleep",
			"walk_right_0", "walk_right_1", "walk_right_2", "walk_right_3"])
	_bird_frames = _frames("gull_bird", ["idle_right_0", "idle_right_1", "peck_0",
			"peck_1", "fly_0", "fly_1", "fly_2", "fly_3"])
	_cat = _animal("Tabby", _cat_frames[0], CAT_START)
	for i in 2:
		_birds.append(_animal("Seagull%d" % i, _bird_frames[0], PERCHES[i]))
	_process(0.0)


func _frames(folder: String, names: Array) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for file in names:
		frames.append(load("res://art/world/chars/%s/%s.png" % [folder, file]))
	return frames


func _animal(id: String, first: Texture2D, at: Vector3) -> Sprite3D:
	var sprite := WorldScale.sprite(first)
	sprite.name = id
	sprite.position = at
	sprite.offset.y -= 8
	add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	_cat_time = fmod(_cat_time + delta, 17.0)
	_bird_time = fmod(_bird_time + delta, 2.0 * (REST_TIME + FLIGHT_TIME))
	_tabby(_cat_time)
	for i in 2:
		_gull(_birds[i], i, _bird_time + i * 3.1)
		_birds[i].position.x -= i * 0.85  # Separate landing spots even when both rest on one side.


func _tabby(t: float) -> void:
	var returning := t >= 8.0
	var start := CAT_END if returning else CAT_START
	var end := CAT_START if returning else CAT_END
	var walk := t - (13.0 if returning else 4.0)
	_cat.flip_h = returning
	_cat.position = start.lerp(end, clampf(walk / 4.0, 0.0, 1.0))
	if walk >= 0:
		_cat.texture = _cat_frames[3 + int(walk * 8.0) % 4]
	elif returning and t < 12.4:
		_cat.texture = _cat_frames[2]
	else:
		_cat.texture = _cat_frames[1 if fmod(t, 1.8) < 0.35 else 0]


func _gull(bird: Sprite3D, index: int, t: float) -> void:
	var leg := REST_TIME + FLIGHT_TIME
	var side := (index + int(t / leg)) % 2
	var phase := fmod(t, leg)
	bird.flip_h = side == 1
	bird.position = PERCHES[side]
	bird.offset.y = 24
	if phase < REST_TIME:
		# Two quick pecks, then watch the water.
		var beat := fmod(phase, 4.0)
		var frame := 1 if beat > 3.85 else 0
		if beat >= 1.0 and beat < 1.8:
			frame = 3 if absf(fmod(beat - 1.0, 0.4) - 0.2) < 0.08 else 2
		bird.texture = _bird_frames[frame]
		return
	var flight := phase - REST_TIME
	var u := flight / FLIGHT_TIME
	bird.position = PERCHES[side].lerp(PERCHES[1 - side], u)
	var arc := 4.0 * u * (1.0 - u)
	bird.position += Vector3(0, 1.6, 1.8) * arc
	var flap: int = FLY[int(flight * 12.0) % FLY.size()]
	bird.texture = _bird_frames[4 + flap]
	# Keep the breast level as the wing tips pass below it.
	bird.offset.y = 24 - (FLAP_OFFSETS[flap] if arc > 0.15 else 0)
