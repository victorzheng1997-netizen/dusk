extends RefCounted
## The in-game benchmark (--bench) must finish and report every viewpoint,
## even headless where GPU timings read zero.


func test_quick_run_reports_every_station():
	var tree := Engine.get_main_loop() as SceneTree
	var b := BenchRunner.new()
	b.mode = "quick"
	b.quit_when_done = false
	b.frames_per_station = 4
	b.warmup_frames = 2
	var json_file := "user://test_bench_report.json"
	b.json_path = json_file
	tree.root.add_child(b)
	for i in 400:
		await tree.process_frame
		if b.done:
			break
	T.ok(b.done, "finished")
	T.eq(b.rows.size(), BenchRunner.STATIONS.size())
	T.ok(b.rows[0].has("low_fps"), "single-view 1% low")
	T.ok(b.rows[0].has("draws") and b.rows[0].has("prims") and b.rows[0].has("vram_mb"), "telemetry fields")
	T.ok(FileAccess.file_exists(b.report_path), "report written")
	T.ok(FileAccess.file_exists(json_file), "json written")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(json_file))
	T.ok(parsed is Dictionary and parsed.rows.size() == BenchRunner.STATIONS.size(), "valid json rows")
	DirAccess.remove_absolute(b.report_path)  # don't pile reports up on disk
	DirAccess.remove_absolute(json_file)
	b.queue_free()
	await tree.process_frame


func test_stress_suite_runs_rain_walk_battle_and_title():
	var tree := Engine.get_main_loop() as SceneTree
	var b := BenchRunner.new()
	b.mode = "quick"
	b.suite = "stress"
	b.quit_when_done = false
	b.frames_per_station = 3
	b.warmup_frames = 2
	b.settle_frames = 2
	b.resize_settle_frames = 2
	tree.root.add_child(b)
	for i in 800:
		await tree.process_frame
		if b.done:
			break
	T.ok(b.done, "stress suite finished")
	T.eq(b.rows.size(), BenchRunner.STRESS_SPECS.size())
	var names := b.rows.map(func(r): return r.station)
	for expected in ["quay_rain", "pier_rain", "walk_quay", "last_light", "cost_loft", "battle_quay", "battle_ring", "lower_ward", "title"]:
		T.ok(names.has(expected), "reported " + expected)
	if FileAccess.file_exists(b.report_path):
		DirAccess.remove_absolute(b.report_path)
	b.queue_free()
	await tree.process_frame


func test_station_list_suites_and_filter():
	var prologue_count := BenchRunner.PROLOGUE_STATIONS.size() if LongOpening.installed else 0
	T.eq(BenchRunner.build_station_list("quick").size(), BenchRunner.STATIONS.size())
	T.eq(BenchRunner.build_station_list("world").size(),
		BenchRunner.STATIONS.size() + BenchRunner.EXTRA_WORLD_STATIONS.size() + prologue_count)
	T.eq(BenchRunner.build_station_list("stress").size(), BenchRunner.STRESS_SPECS.size())
	T.eq(BenchRunner.build_station_list("all").size(),
		BenchRunner.STATIONS.size() + BenchRunner.EXTRA_WORLD_STATIONS.size() + prologue_count + BenchRunner.STRESS_SPECS.size())
	var filtered := BenchRunner.build_station_list("all", "title,quay_rain")
	T.eq(filtered.size(), 2)


func test_stations_stand_on_walkable_ground():
	var by_map := {}
	for spec in BenchRunner.build_station_list("world"):
		var id: String = spec.map
		if not by_map.has(id):
			by_map[id] = []
		by_map[id].append(spec)
	for id in Game.MAPS:
		T.ok(by_map.has(id), "world suite covers map " + id)
	for id in Game.VISITS:
		T.ok(by_map.has(id), "world suite covers visit map " + id)
	if LongOpening.installed:
		for id in LongOpening.MAPS:
			T.ok(by_map.has(id), "world suite covers prologue map " + id)
	for id in by_map:
		var h: Harbour = load(Game.map_path(id)).instantiate()
		h.run_dialogue = false
		(Engine.get_main_loop() as SceneTree).root.add_child(h)
		await (Engine.get_main_loop() as SceneTree).physics_frame
		var space := h.get_world_3d().direct_space_state
		for spec in by_map[id]:
			var p: Vector3 = spec.pos
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 0.5)
			T.ok(not space.intersect_ray(q).is_empty(), "%s has ground" % spec.name)
		h.free()
