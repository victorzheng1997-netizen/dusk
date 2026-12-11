class_name Options
extends RefCounted
## Player options, saved to user://options.cfg.

const PATH := "user://options.cfg"
const SPEEDS := {"slow": 25.0, "normal": 45.0, "fast": 90.0}
const WINDOWS := ["x4", "x6", "fullscreen"]

var text_speed := "normal"
var volume := 0.8
var window := "x4"


func text_cps() -> float:
	return SPEEDS.get(text_speed, SPEEDS.normal)


func save(path := PATH) -> Error:
	var c := ConfigFile.new()
	c.set_value("text", "speed", text_speed)
	c.set_value("audio", "volume", volume)
	c.set_value("display", "window", window)
	return c.save(path)


static func load_from(path := PATH) -> Options:
	var o := Options.new()
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return o
	var s = c.get_value("text", "speed", o.text_speed)
	if s is String and SPEEDS.has(s):
		o.text_speed = s
	var v = c.get_value("audio", "volume", o.volume)
	if v is float or v is int:
		o.volume = clampf(float(v), 0.0, 1.0)
	var w = c.get_value("display", "window", o.window)
	if w is String and WINDOWS.has(w):
		o.window = w
	return o


## True while recording a movie (--write-movie): the capture's resolution
## stands and the window option must not shrink it. (Godot strips the flags
## it handles, so --resolution itself can't be seen from script.)
static func size_fixed_by_capture(movie_path: String) -> bool:
	return movie_path != ""


## Applies volume and window size. Window changes are skipped headless.
func apply(tree: SceneTree) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if tree == null:
		return
	tree.root.min_size = Vector2i(320, 180)
	if DisplayServer.get_name() == "headless":
		return
	var win := tree.root.get_window()
	if size_fixed_by_capture(Engine.get_write_movie_path()):
		return
	if window == "fullscreen":
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		var k := 6 if window == "x6" else 4
		win.size = Vector2i(320 * k, 180 * k)
		win.move_to_center()
