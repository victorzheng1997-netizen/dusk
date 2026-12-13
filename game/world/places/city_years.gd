extends Place
## One map per time jump. The passage owns the fade and autosave, just
## like the first night and the funeral on either side of these scenes.

const EXITS := {"city_walk": "city_out", "city_flat": "flat_out", "last_bus": "bus_out"}
var _scene: Node


func tune(sound: HarbourSound) -> void:
	sound.indoors = room.map_id == LongOpening.FLAT
	sound.city_street = room.map_id == LongOpening.CITY
	sound.hilltop = room.map_id == LongOpening.BUS


func begin() -> void:
	_scene = load("res://prologue/years_in_game.gd").new()
	_scene.name = "Years"
	room.add_child(_scene)


func arrive() -> void:
	await _scene.play()
	MapPassage.cross(room, EXITS[room.map_id])
