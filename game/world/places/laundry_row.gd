extends Place
## 6 Laundry Row, nine years ago. Every visit plays the whole first night,
## so a save made anywhere in it starts again at the door.

var _door := Vector3.ZERO
var _night: Node


func open() -> void:
	_door = room.rook.position


func tune(sound: HarbourSound) -> void:
	sound.indoors = true


func begin() -> void:
	room.rook.position = _door
	room.rook.face_toward(_door + Vector3.BACK)
	room.rook.reset_physics_interpolation()
	# Loaded here because exported builds leave tools out.
	_night = load("res://tools/draft/night_in_game.gd").new()
	_night.name = "Night"
	room.add_child(_night)


func arrive() -> void:
	await _night.play()
	MapPassage.cross(room, "laundry_out")
