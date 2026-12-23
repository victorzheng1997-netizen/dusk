class_name Options
extends RefCounted
## Player options, saved to user://options.cfg.

const PATH := "user://options.cfg"
const SPEEDS := {"slow": 25.0, "normal": 45.0, "fast": 90.0}
## How fast lines move on by themselves, in letters a second. Subtitles for
## adults run at about 17.
const AUTO_PACES := {"off": 0.0, "slow": 12.0, "normal": 17.0, "fast": 24.0}
const GRID := Vector2i(640, 360)
const WINDOWS := ["windowed", "fullscreen"]
const RESOLUTIONS := {"720p": 2, "1080p": 3, "1440p": 4, "4K": 6, "Native": 0}
const SCALES := [50, 75, 100]
const FPS_LIMITS := [30, 60, 120, 0]
const IN_BATTLE := ["hold_speed", "turn_zoom", "turn_arrow", "next_move", "exp_bar"]
## How fast a round plays out. Choosing always runs at 1.
const BATTLE_SPEEDS := {"normal": 1.0, "fast": 1.5}
## Holding Run during a round.
const HOLD_SPEED := 3.0
const GRAPHICS := ["max", "high", "balanced", "low"]
const GraphicsQuality := preload("res://world/graphics_quality.gd")

var text_speed := "normal"
## Larger text, for playing on a television across the room (tv.gd).
var tv_mode := false
## Lines move on without Confirm once there's been time to read them.
var auto_advance := "off"
var battle_speed := "normal"
## Holding Run plays a round faster still.
var hold_speed := true
## The camera leans in on whoever is deciding in a fight.
var turn_zoom := true
## An arrow hangs over them too.
var turn_arrow := true
## What each enemy is about to do, over its head and in the panel.
var next_move := true
## How close each friend is to the next level, under their health. A win always
## shows it.
var exp_bar := true
## The controller shakes when hits land.
var rumble := true
## The keys and controller buttons the player has changed (buttons.gd).
var keys := {}
var pad := {}
## Mark where the story goes next, on the map and in the note on loading.
var next_stop := true
var volume := 0.8
var music := 1.0
var ambience := 1.0
var effects := 1.0
var voices := 1.0
var window := "windowed"
var resolution := "1080p"
var render_percent := 100
var fps_limit := 0
var vsync := true
## Frame rate, frame times, CPU and GPU use at the top of the screen.
var performance := false
var graphics := "high"


static func choices(key: String) -> Array:
	match key:
		"text_speed": return SPEEDS.keys()
		"auto_advance": return AUTO_PACES.keys()
		"window": return WINDOWS
		"resolution": return RESOLUTIONS.keys()
		"render_percent": return SCALES
		"fps_limit": return FPS_LIMITS
		"battle_speed": return BATTLE_SPEEDS.keys()
		"vsync", "performance", "hold_speed", "turn_zoom", "turn_arrow", "next_move", "exp_bar", "rumble", "next_stop", "tv_mode": return [true, false]
		"graphics": return GRAPHICS
	return []


## How fast a fight should play right now, with Run held or not.
func battle_scale(holding: bool) -> float:
	return HOLD_SPEED if holding and hold_speed else BATTLE_SPEEDS.get(battle_speed, 1.0)


func text_cps() -> float:
	return SPEEDS.get(text_speed, SPEEDS.normal)


## Letters a second for lines that move on by themselves, 0 when they don't.
func auto_cps() -> float:
	return AUTO_PACES.get(auto_advance, 0.0)


func save(path := PATH) -> Error:
	var c := ConfigFile.new()
	c.set_value("text", "speed", text_speed)
	c.set_value("text", "auto_advance", auto_advance)
	c.set_value("text", "tv_mode", tv_mode)
	c.set_value("battle", "battle_speed", battle_speed)
	for key in IN_BATTLE:
		c.set_value("battle", key, get(key))
	c.set_value("controls", "rumble", rumble)
	c.set_value("controls", "keys", keys)
	c.set_value("controls", "pad", pad)
	c.set_value("map", "next_stop", next_stop)
	c.set_value("audio", "volume", volume)
	c.set_value("audio", "music", music)
	c.set_value("audio", "ambience", ambience)
	c.set_value("audio", "effects", effects)
	c.set_value("audio", "voices", voices)
	for key in ["window", "resolution", "render_percent", "fps_limit", "vsync", "performance", "graphics"]:
		c.set_value("display", key, get(key))
	return c.save(path)


static func load_from(path := PATH) -> Options:
	var o := Options.new()
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return o
	var s = c.get_value("text", "speed", o.text_speed)
	if s is String and SPEEDS.has(s):
		o.text_speed = s
	var auto = c.get_value("text", "auto_advance", o.auto_advance)
	if auto is String and AUTO_PACES.has(auto):
		o.auto_advance = auto
	var tv = c.get_value("text", "tv_mode", o.tv_mode)
	if tv is bool:
		o.tv_mode = tv
	var pace = c.get_value("battle", "battle_speed", o.battle_speed)
	if pace is String and BATTLE_SPEEDS.has(pace):
		o.battle_speed = pace
	for key in IN_BATTLE:
		var on = c.get_value("battle", key, o.get(key))
		if on is bool:
			o.set(key, on)
	var shakes = c.get_value("controls", "rumble", o.rumble)
	if shakes is bool:
		o.rumble = shakes
	o.keys = Buttons.checked(c.get_value("controls", "keys", {}), false)
	o.pad = Buttons.checked(c.get_value("controls", "pad", {}), true)
	var marked = c.get_value("map", "next_stop", o.next_stop)
	if marked is bool:
		o.next_stop = marked
	for key in ["volume", "music", "ambience", "effects", "voices"]:
		var v = c.get_value("audio", key, o.get(key))
		if (v is float or v is int) and is_finite(float(v)):
			o.set(key, clampf(float(v), 0.0, 1.0))
	# Original builds combined window mode and resolution in a single key.
	match c.get_value("display", "window", ""):
		"x4": o.resolution = "720p"
		"x6": o.resolution = "1080p"
		"fullscreen":
			o.window = "fullscreen"
			o.resolution = "Native"
	for key in ["resolution", "graphics", "render_percent", "fps_limit", "vsync", "performance"]:
		var value = c.get_value("display", key, o.get(key))
		if typeof(value) == typeof(o.get(key)) and choices(key).has(value):
			o.set(key, value)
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


## Fixed sizes are whole multiples of the UI grid. Native fills the largest
## 16:9 area, even on screens between two integer steps.
static func fit_size(bounds: Vector2i, native: bool) -> Vector2i:
	if native:
		return Vector2i(16, 9) * maxi(40, mini(bounds.x / 16, bounds.y / 9))
	return GRID * maxi(1, mini(bounds.x / GRID.x, bounds.y / GRID.y))


func window_size(usable: Vector2i) -> Vector2i:
	var fit := fit_size(usable, resolution == "Native")
	var requested := GRID * int(RESOLUTIONS[resolution])
	return fit if requested.x == 0 or requested.x > fit.x else requested


## The 3D pass can supersample up to 2x on each axis. Keep the interface
## at output resolution, even when reducing the cost of the world.
func world_scale(output_width: int) -> float:
	var target := GRID.x * int(RESOLUTIONS[resolution])
	var ratio := float(target) / maxi(output_width, 1) if target else 1.0
	return clampf(ratio * render_percent / 100.0, 0.25, 2.0)


static func output_size(win: Window) -> Vector2i:
	# Read Godot's actual canvas transform after a manual resize or screen change.
	return Vector2i((Vector2(GRID) * win.get_stretch_transform().get_scale()).round())


func sync_render_size(win: Window) -> void:
	if DisplayServer.get_name() == "headless" or size_fixed_by_capture(Engine.get_write_movie_path()):
		return
	win.scaling_3d_scale = world_scale(output_size(win).x)


func apply_display(win: Window) -> void:
	win.min_size = GRID
	if DisplayServer.get_name() == "headless" or size_fixed_by_capture(Engine.get_write_movie_path()):
		return
	win.content_scale_stretch = (Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		if resolution == "Native" else Window.CONTENT_SCALE_STRETCH_INTEGER)
	if window == "fullscreen":
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		var area := DisplayServer.screen_get_usable_rect(win.current_screen)
		var trim := DisplayServer.window_get_size_with_decorations() - win.size
		win.size = window_size(area.size - trim)
		win.position = area.position + (area.size - win.size + trim) / 2
	sync_render_size(win)
	apply_pacing()


func apply_pacing() -> void:
	if DisplayServer.get_name() == "headless" or size_fixed_by_capture(Engine.get_write_movie_path()):
		return
	Engine.max_fps = fps_limit
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func apply(tree: SceneTree) -> void:
	_gain(&"Master", volume)
	_gain(&"Music", music)
	_gain(&"Ambience", ambience)
	_gain(&"Effects", effects)
	_gain(&"Voices", voices)
	if tree:
		apply_display(tree.root)
