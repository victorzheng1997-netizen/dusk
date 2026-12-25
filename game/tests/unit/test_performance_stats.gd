extends RefCounted

const T := preload("res://tests/t.gd")
const OPTS := "user://test_performance.cfg"


func test_setting_is_off_by_default_and_saved():
	var o := Options.new()
	T.ok(not o.performance)
	o.performance = true
	T.eq(o.save(OPTS), OK)
	T.ok(Options.load_from(OPTS).performance)
	DirAccess.remove_absolute(OPTS)


func test_readout_follows_the_setting():
	var old := Game.options
	Game.options = Options.new()
	var tree := Engine.get_main_loop() as SceneTree
	var stats := PerformanceStats.new()
	tree.root.add_child(stats)
	await tree.process_frame
	T.ok(not stats.visible)
	for i in 2:
		Game.options.performance = true
		await tree.process_frame
		await tree.process_frame
		T.ok(stats.visible)
		Game.options.performance = false
		await tree.process_frame
		await tree.process_frame
		T.ok(not stats.visible)
	stats.free()
	Game.options = old


func test_frame_times_drop_old_frames():
	var stats := PerformanceStats.new()
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(stats)
	stats._frames = [Vector2i(100_000, 90_000), Vector2i(1_500_000, 8_000), Vector2i(1_512_000, 12_000)]
	stats._refresh(1_600_000)
	T.eq(stats._values[0].text, "100 fps")
	T.eq(stats._values[1].text, "10.0 ms")
	T.eq(stats._values[2].text, "12.0")
	T.eq(stats._values[4].text, "n/a")
	T.eq(PerformanceStats._ms(115.3), "115")
	stats._usage = Vector2i(23, 100)
	stats._refresh(1_600_000)
	T.eq(stats._values[3].text, "23%")
	T.eq(stats._values[4].text, "100%")
	for i in stats._values.size():
		var value := stats._values[i]
		var room := value.size
		value.text = PerformanceStats.CELLS[i][1]
		T.eq(value.size, room)
		T.ok(Rect2(Vector2.ZERO, value.get_parent().size).encloses(value.get_rect()), value.text)
	stats.free()


func test_usage_lines():
	var last := Vector2i(5, 6)
	T.eq(PerformanceStats.parse_usage("12 64", last), Vector2i(12, 64))
	T.eq(PerformanceStats.parse_usage("12 -1", last), Vector2i(12, -1))
	T.eq(PerformanceStats.parse_usage("12 ", last), last)
	T.eq(PerformanceStats.parse_usage("", last), last)


## Only macOS tells the game how busy the whole computer is.
func test_no_empty_readings_away_from_a_mac():
	var stats := PerformanceStats.new()
	stats.reads_usage = false
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(stats)
	stats._refresh(1_600_000)
	T.eq(stats._values.size(), 3)
	T.ok(stats.find_children("*", "Label", true, false).all(func(l): return l.text not in ["CPU", "GPU", "n/a"]))
	T.ok(not PauseMenu.HELP.any(func(words): return "CPU" in words), "one help line for every computer")
	stats.free()
