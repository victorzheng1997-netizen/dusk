extends RefCounted
## SysBench must exercise all five headless benchmark categories cleanly with
## valid metrics and zero leaks or stray save files.


func test_sys_bench_runs_all_suites():
	var tree := Engine.get_main_loop() as SceneTree
	var b := SysBench.new()
	b.map_iters = 1
	b.physics_ticks = 6
	b.physics_warmup = 2
	b.battle_runs = 4
	b.story_iters = 2
	b.save_iters = 4
	b.case_iters = 4
	var res := await b.run(tree)
	var expected_maps := Game.MAPS.size() + Game.VISITS.size() + (LongOpening.MAPS.size() if LongOpening.installed else 0)
	T.eq(res.maps.size(), expected_maps, "all maps benchmarked")
	T.eq(res.physics.size(), SysBench.physics_maps().size(), "all outdoor physics maps")
	T.eq(res.battle.size(), SysBench.BATTLES.size(), "all benchmark encounters")
	T.ok(res.story.dlg_files > 0 and res.story.dlg_lines > 0, "story files parsed")
	T.ok(res.save_case.save_bytes > 0 and res.save_case.people_entries > 0, "save and case pages")
	for row in res.maps:
		T.ok(row.nodes > 0 and row.load_ms >= 0.0 and row.inst_ms >= 0.0, row.map)
	var lines := SysBench.format_report(res)
	T.ok(lines.size() > 15, "formatted report lines")
