class_name PerformanceStats
extends CanvasLayer
## The optional strip along the top of the screen: frame rate, frame times, CPU and GPU use.
## Godot has no GPU timer on Metal, so GPU use comes from macOS, which
## reports it for the whole Mac. CPU use is measured the same way.

## How often the numbers change, and how far back they look.
const REFRESH_USEC := 500_000
const WINDOW_USEC := 1_000_000
## Each reading's label and its widest likely number. Every number keeps that
## much room, so the strip stays still as they change. Peak is the slowest frame.
const CELLS := [["", "999 fps"], ["", "99.9 ms"], ["peak", "99.9"], ["CPU", "100%"], ["GPU", "100%"]]
const POINTS := 11
const GAP := 7.0
## Menu panels start at 16, so the strip stays above them.
const HEIGHT := 14
const Style := preload("res://ui/menu_style.gd")
## Prints "cpu gpu" in percent about once a second for as long as the game
## runs. One helper does all the asking, so the game itself never stalls.
const PROBE := """while kill -0 "$0" 2>/dev/null; do
cpu=$(/usr/sbin/iostat -n 0 -w 1 -c 2 | /usr/bin/tail -1 | /usr/bin/awk '{print 100-$3}')
gpu=$(/usr/sbin/ioreg -r -d 1 -w 0 -c IOAccelerator | /usr/bin/grep -o '"Device Utilization %"=[0-9]*' | /usr/bin/head -1 | /usr/bin/cut -d= -f2)
echo "${cpu:--1} ${gpu:--1}"
done"""

## Only macOS has the probe. Elsewhere the strip leaves out CPU and GPU.
var reads_usage := OS.get_name() == "macOS"
var _values: Array[Label] = []
## [finished at, length] of each recent frame, in microseconds.
var _frames: Array[Vector2i] = []
var _last := 0
var _drawn := 0
var _usage := Vector2i(-1, -1)
var _probe := {}


func _ready() -> void:
	layer = 120  # Above every menu, curtain and fade.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := Style.panel(self, Rect2(0, 0, 0, HEIGHT))
	panel.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.8)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := GAP
	for cell in CELLS if reads_usage else CELLS.slice(0, 3):
		if cell[0]:
			x += _cell(panel, cell[0], cell[0], x, Style.MUTED).size.x + 3
		var value := _cell(panel, "", cell[1], x, Style.PAPER)
		_values.append(value)
		x += value.size.x + GAP
	panel.size.x = x
	panel.position.x = Options.GRID.x - x
	hide()


## One piece of text, with room for the widest thing it will say.
static func _cell(panel: Panel, words: String, widest: String, x: float, ink: Color) -> Label:
	var l := Style.label(panel, words, Rect2(x, 0, 0, HEIGHT), POINTS, ink)
	# A new label starts as tall as the default font. Fit it to this one.
	l.size = Vector2(ceilf(l.get_theme_font("font").get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS).x), HEIGHT)
	return l


func _exit_tree() -> void:
	if visible:
		_stop()


func _process(_delta: float) -> void:
	# Recordings never show it, whatever the player's own setting is.
	var wanted: bool = Game.options.performance and Engine.get_write_movie_path().is_empty()
	if wanted != visible:
		if wanted:
			_start()
		else:
			_stop()
	if not visible:
		return
	# The clock, not delta: fights speed game time up.
	var now := Time.get_ticks_usec()
	if _last:
		_frames.append(Vector2i(now, now - _last))
	_last = now
	if now - _drawn >= REFRESH_USEC:
		_drawn = now
		_read_probe()
		_refresh(now)


func _start() -> void:
	show()
	_frames.clear()
	_last = 0
	_drawn = Time.get_ticks_usec()
	_usage = Vector2i(-1, -1)
	for value in _values:
		value.text = "..."
	if reads_usage and DisplayServer.get_name() != "headless":
		_probe = OS.execute_with_pipe("/bin/sh", ["-c", PROBE, str(OS.get_process_id())], false)


func _stop() -> void:
	hide()
	if _probe:
		OS.kill(_probe.pid)
		_probe = {}


func _read_probe() -> void:
	if not _probe:
		return
	var lines: PackedStringArray = _probe.stdio.get_buffer(256).get_string_from_ascii().split("\n", false)
	if lines:
		_usage = parse_usage(lines[-1], _usage)


## "12 64" as CPU and GPU percent. Anything unreadable keeps the last answer.
static func parse_usage(line: String, last: Vector2i) -> Vector2i:
	var parts := line.strip_edges().split(" ", false)
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return last
	return Vector2i(mini(int(parts[0]), 100), mini(int(parts[1]), 100))


## Average and longest length in milliseconds.
static func summary(samples: Array[Vector2i]) -> Vector2:
	if samples.is_empty():
		return Vector2.ZERO
	var total := 0
	var longest := 0
	for sample in samples:
		total += sample.y
		longest = maxi(longest, sample.y)
	return Vector2(total / float(samples.size()), longest) / 1000.0


static func _recent(samples: Array[Vector2i], now: int) -> Array[Vector2i]:
	return samples.filter(func(s: Vector2i) -> bool: return now - s.x < WINDOW_USEC)


static func _percent(value: int) -> String:
	return "%d%%" % value if value >= 0 else "n/a"


## Long hitches lose the decimal, so they still fit.
static func _ms(value: float) -> String:
	return ("%.1f" if value < 99.95 else "%.0f") % value


func _refresh(now: int) -> void:
	_frames = _recent(_frames, now)
	var frame := summary(_frames)
	if frame.x > 0.0:
		_values[0].text = "%d fps" % roundi(1000.0 / frame.x)
		_values[1].text = _ms(frame.x) + " ms"
		_values[2].text = _ms(frame.y)
	if reads_usage:
		_values[3].text = _percent(_usage.x)
		_values[4].text = _percent(_usage.y)
