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
	tree.root.add_child(b)
	for i in 400:
		await tree.process_frame
		if b.done:
			break
	T.ok(b.done, "finished")
	T.eq(b.rows.size(), BenchRunner.STATIONS.size())
	T.ok(FileAccess.file_exists(b.report_path), "report written")
	DirAccess.remove_absolute(b.report_path)  # don't pile reports up on disk
	b.queue_free()
	await tree.process_frame


func test_stations_stand_on_walkable_ground():
	for id in ["harbour", "marsh", "cannery", "office"]:
		var h: Harbour = load(Game.map_path(id)).instantiate()
		h.run_dialogue = false
		(Engine.get_main_loop() as SceneTree).root.add_child(h)
		await (Engine.get_main_loop() as SceneTree).physics_frame
		var space := h.get_world_3d().direct_space_state
		for name in BenchRunner.STATIONS:
			var view: Array = BenchRunner.STATIONS[name]
			if view[0] != id:
				continue
			var p: Vector3 = view[1]
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 0.5)
			T.ok(not space.intersect_ray(q).is_empty(), "%s has ground" % name)
		h.free()
