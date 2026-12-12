class_name Options
extends RefCounted
## Player options, saved to user://options.cfg.

const PATH := "user://options.cfg"
const SPEEDS := {"slow": 25.0, "normal": 45.0, "fast": 90.0}
const WINDOWS := ["x4", "x6", "fullscreen"]
const GRAPHICS := ["high", "balanced", "low"]
const GraphicsQuality := preload("res://world/graphics_quality.gd")

var text_speed := "normal"
var volume := 0.8
var music := 1.0
var ambience := 1.0
var effects := 1.0
var window := "x4"
var graphics := "high"


func text_cps() -> float:
	return SPEEDS.get(text_speed, SPEEDS.normal)


func save(path := PATH) -> Error:
	var c := ConfigFile.new()
	c.set_value("text", "speed", text_speed)
	c.set_value("audio", "volume", volume)
	c.set_value("audio", "music", music)
	c.set_value("audio", "ambience", ambience)
	c.set_value("audio", "effects", effects)
	c.set_value("display", "window", window)
	c.set_value("display", "graphics", graphics)
	return c.save(path)


static func load_from(path := PATH) -> Options:
	var o := Options.new()
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return o
	var s = c.get_value("text", "speed", o.text_speed)
	if s is String and SPEEDS.has(s):
		o.text_speed = s
	for key in ["volume", "music", "ambience", "effects"]:
		var v = c.get_value("audio", key, o.get(key))
		if (v is float or v is int) and is_finite(float(v)):
			o.set(key, clampf(float(v), 0.0, 1.0))
	var w = c.get_value("display", "window", o.window)
	if w is String and WINDOWS.has(w):
		o.window = w
	var g = c.get_value("display", "graphics", o.graphics)
	if g is String and GRAPHICS.has(g):
		o.graphics = g
	return o


## Call once the harbour's camera is ready and again on a live preset change.
func apply_graphics(harbour: Node) -> void:
	GraphicsQuality.apply(harbour, graphics)


## True while recording a movie (--write-movie): the capture's resolution
## stands and the window option must not shrink it. (Godot strips the flags
## it handles, so --resolution itself can't be seen from script.)
static func size_fixed_by_capture(movie_path: String) -> bool:
	return movie_path != ""


static func _gain(bus: StringName, level: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))
	AudioServer.set_bus_mute(index, level <= 0.0)


## Applies volume and window size. Window changes are skipped headless.
func apply(tree: SceneTree) -> void:
	_gain(&"Master", volume)
	_gain(&"Music", music)
	_gain(&"Ambience", ambience)
	_gain(&"Effects", effects)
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
