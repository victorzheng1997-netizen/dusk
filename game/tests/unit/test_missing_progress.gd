extends RefCounted

const MP := preload("res://core/missing_progress.gd")


func _save(flags: Array) -> GameStateData:
	var s := GameStateData.new()
	s.set_flag("chapter_two_done")
	for f in flags:
		s.set_flag(f)
	return s


func test_closed_until_chapter_two_ends():
	var s := GameStateData.new()
	s.set_flag("early_feed")
	T.eq(MP.step(s), "")
	T.ok(not MP.start(s) and not MP.finish_morning(s))
	T.ok(not s.has_flag(MP.STARTED) and not s.has_flag(MP.MORNING_DONE))


func test_history_reads_chapter_two_routes():
	var h := MP.history(_save([]))
	T.eq(h, {"morning": "", "last_night": "home", "kit": "far", "grace": "none", "star": "new", "lunch": false})
	h = MP.history(_save(["early_feed", "mum_visit", "walked_kit", "kit_private_note",
		"kit_limit_kept", "spoke_grace", "grace_called", "marsh_star", "stayed_at_star", "shared_lunch"]))
	T.eq(h, {"morning": "feed", "last_night": "mum", "kit": "told", "grace": "called", "star": "crab", "lunch": true})
	T.eq(MP.morning_job(_save(["first_order"])), "order")
	T.eq(MP.morning_job(_save(["linen_space"])), "shelves")
	T.eq(MP.last_night(_save(["walked_kit"])), "gate")
	T.eq(MP.kit_trust(_save(["kit_limit_kept"])), "wait")
	T.eq(MP.star(_save(["marsh_star"])), "seen")


func test_grace_routes():
	T.eq(MP.grace_route(_save(["spoke_grace", "grace_pending"])), "pending")
	T.eq(MP.grace_route(_save(["spoke_grace"])), "pending", "heard her but never reached the call")
	T.eq(MP.grace_route(_save([])), "none")
	T.ok(MP.grace_outside(_save(["spoke_grace", "grace_called"])))
	T.ok(not MP.grace_outside(_save(["spoke_grace", "grace_pending"])))


func test_older_save_without_a_promise_goes_to_the_letter():
	var s := _save([])
	T.eq(MP.step(s), "letter")
	T.ok(not MP.finish_morning(s, "fetch"))
	T.ok(not s.has_flag(MP.FETCHING))


func test_rota_route_runs_in_order_to_departure():
	var s := _save(["early_feed", "spoke_grace", "grace_called"])
	T.ok(MP.start(s) and not MP.start(s))
	T.eq(MP.step(s), "morning")
	T.ok(not MP.read_letter(s), "letter waits for the feed")
	T.ok(MP.finish_morning(s))
	T.eq(MP.step(s), "letter")
	T.ok(MP.read_letter(s))
	T.eq(MP.step(s), "office", "Grace was called, no reminder")
	T.ok(not MP.ring_grace(s))
	T.ok(MP.finish_office(s))
	T.eq(MP.step(s), "practice")
	T.ok(not MP.depart(s))
	T.ok(MP.do_task(s, "collar") and MP.do_task(s, "bill") and MP.do_task(s, "transfers"))
	T.eq(MP.step(s), "depart")
	T.ok(MP.depart(s) and not MP.depart(s))
	T.eq(MP.step(s), "cupboard")
	T.ok(MP.passed(s, "practice") and not MP.passed(s, "cupboard"))


func test_deferred_call_comes_before_leaving_home():
	var s := _save(["linen_space", "spoke_grace", "grace_pending"])
	MP.finish_morning(s)
	MP.read_letter(s)
	T.eq(MP.step(s), "ring_grace")
	T.ok(not MP.finish_office(s))
	T.ok(MP.ring_grace(s) and not MP.ring_grace(s))
	T.eq(MP.step(s), "office")


func test_order_choice_keeps_the_first_answer():
	var s := _save(["first_order"])
	T.ok(MP.finish_morning(s, "fetch"))
	T.ok(not MP.finish_morning(s, "pay"))
	T.ok(s.has_flag(MP.FETCHING))
	s = _save(["first_order"])
	MP.finish_morning(s, "pay")
	T.ok(not MP.finish_morning(s, "fetch"))
	T.ok(not s.has_flag(MP.FETCHING))
	s = _save(["early_feed"])
	MP.finish_morning(s, "fetch")
	T.ok(not s.has_flag(MP.FETCHING), "only the order route can fetch")


func test_practice_tasks_any_order_request_after_bill():
	var s := _save([])
	T.ok(not MP.do_task(s, "collar"), "not at the practice yet")
	MP.read_letter(s)
	MP.finish_office(s)
	T.eq(MP.practice_left(s), ["collar", "bill", "transfers"])
	T.ok(not MP.can_do(s, "transfers") and not MP.do_task(s, "transfers"))
	T.ok(not MP.do_task(s, "lead"), "unknown task")
	T.ok(MP.do_task(s, "bill") and not MP.do_task(s, "bill"))
	T.eq(MP.practice_left(s), ["collar", "transfers"])
	T.ok(MP.do_task(s, "transfers"))
	T.ok(not MP.can_depart(s), "collar still to see")
	T.ok(MP.do_task(s, "collar"))
	T.ok(MP.can_depart(s))


func test_reload_midway_keeps_progress_and_history():
	var s := _save(["first_order", "walked_kit", "kit_limit_kept", "spoke_grace", "grace_pending", "marsh_star"])
	var before := s.flags.duplicate()
	MP.finish_morning(s, "fetch")
	MP.read_letter(s)
	MP.ring_grace(s)
	MP.finish_office(s)
	MP.do_task(s, "collar")
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.step(s), "practice")
	T.eq(MP.practice_left(s), ["bill", "transfers"])
	for f in before:
		T.ok(s.has_flag(f), "kept " + f)
	MP.do_task(s, "bill")
	MP.do_task(s, "transfers")
	MP.depart(s)
	T.eq(MP.step(s), "cupboard")
	T.eq(MP.history(s).grace, "pending", "the call honoured doesn't rewrite Chapter 2")
	T.ok(s.has_flag("chapter_two_done") and s.has_flag("grace_pending"))


func test_replaying_every_step_changes_nothing():
	var s := _save(["early_feed"])
	MP.start(s)
	MP.finish_morning(s)
	MP.read_letter(s)
	MP.finish_office(s)
	for t in MP.PRACTICE_TASKS:
		MP.do_task(s, t)
	MP.depart(s)
	MP.open_hem(s, "snip")
	MP.identify(s, "K03")
	MP.finish_trust(s)
	MP.finish_rug(s)
	MP.copy_list(s)
	MP.finish_visit(s)
	T.eq(MP.step(s), "grace")
	MP.finish_grace(s)
	MP.finish_records(s)
	MP.align(s)
	for r in MP.ROUTES:
		MP.trace(s, r)
	MP.cross_bridge(s)
	MP.solve(s)
	T.eq(MP.step(s), "homeward")
	var done := s.flags.duplicate()
	T.ok(not (MP.start(s) or MP.finish_morning(s, "fetch") or MP.read_letter(s) or MP.ring_grace(s)
		or MP.finish_office(s) or MP.do_task(s, "collar") or MP.do_task(s, "bill")
		or MP.do_task(s, "transfers") or MP.depart(s) or MP.open_hem(s, "light")
		or MP.identify(s, "K03") or MP.finish_trust(s) or MP.finish_rug(s) or MP.copy_list(s)
		or MP.finish_visit(s) or MP.finish_grace(s) or MP.finish_records(s) or MP.align(s)
		or MP.trace(s, "steps") or MP.trace(s, "mill") or MP.cross_bridge(s) or MP.solve(s)))
	T.eq(s.flags, done)


func _at_cupboard(flags := []) -> GameStateData:
	var s := _save(flags)
	MP.read_letter(s)
	MP.finish_office(s)
	for t in MP.PRACTICE_TASKS:
		MP.do_task(s, t)
	MP.depart(s)
	return s


func test_hem_waits_for_the_cupboard_and_keeps_the_first_method():
	var s := _save([])
	T.ok(not MP.open_hem(s, "snip"), "still at home")
	T.eq(MP.hem_method(s), "")
	s = _at_cupboard()
	T.ok(not MP.open_hem(s, "tear"), "unknown method")
	T.ok(not s.has_flag(MP.HEM_OPEN))
	T.ok(MP.open_hem(s, "light"))
	T.ok(not MP.open_hem(s, "snip"))
	T.eq(MP.hem_method(s), "light")
	s = _at_cupboard()
	MP.open_hem(s, "snip")
	T.ok(not MP.open_hem(s, "light"))
	T.eq(MP.hem_method(s), "snip")
	T.eq(MP.step(s), "cupboard", "the scrap alone doesn't finish the scene")


func test_only_k03_names_barney_after_the_scrap():
	var s := _at_cupboard()
	T.ok(not MP.identify(s, "K03"), "hem still shut")
	MP.open_hem(s, "snip")
	var before := s.flags.duplicate()
	for wrong in ["K72", "W42", "K3", ""]:
		T.ok(not MP.identify(s, wrong), wrong)
	T.eq(s.flags, before, "wrong marks change nothing")
	T.eq(MP.step(s), "cupboard")
	T.ok(MP.identify(s, " k03 "))
	T.ok(not MP.identify(s, "K03"))
	T.eq(MP.step(s), "trust")
	T.ok(MP.passed(s, "cupboard") and not MP.passed(s, "trust"))


func test_identify_needs_the_practice_finished():
	var s := _save([])
	MP.read_letter(s)
	MP.finish_office(s)
	T.ok(not MP.open_hem(s, "snip") and not MP.identify(s, "K03"))
	T.ok(not s.has_flag(MP.IDENTIFIED))


func test_cupboard_survives_a_reload():
	var s := _at_cupboard(["kit_limit_kept"])
	MP.open_hem(s, "light")
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.hem_method(s), "light")
	T.eq(MP.step(s), "cupboard")
	T.ok(MP.identify(s, "K03"))
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.step(s), "trust")
	T.ok(s.has_flag("kit_limit_kept") and s.has_flag("chapter_two_done"))


func _named(flags := []) -> GameStateData:
	var s := _at_cupboard(flags)
	MP.open_hem(s, "snip")
	MP.identify(s, "K03")
	return s


func test_trust_records_a_new_account_only_on_the_wait_route():
	var s := _named(["kit_limit_kept"])
	var chapter_two := s.flags.duplicate()
	T.ok(not MP.pier_known(s))
	T.ok(MP.finish_trust(s) and not MP.finish_trust(s))
	T.ok(s.has_flag(MP.PRIVATE_ACCOUNT) and MP.pier_known(s))
	T.ok(not s.has_flag("kit_private_note"), "Chapter 2 untouched")
	T.eq(MP.kit_trust(s), "wait")
	for f in chapter_two:
		T.ok(s.has_flag(f), "kept " + f)
	s = _named([])
	MP.finish_trust(s)
	T.ok(s.has_flag(MP.TRUST_DONE) and not s.has_flag(MP.PRIVATE_ACCOUNT), "far keeps her limit")
	T.ok(not MP.pier_known(s))
	s = _named(["kit_private_note", "kit_limit_kept"])
	MP.finish_trust(s)
	T.ok(not s.has_flag(MP.PRIVATE_ACCOUNT), "told already, no second account")
	T.ok(MP.pier_known(s))


func test_trust_waits_for_barney():
	var s := _at_cupboard(["kit_limit_kept"])
	MP.open_hem(s, "light")
	T.ok(not MP.finish_trust(s))
	T.ok(not s.has_flag(MP.TRUST_DONE) and not s.has_flag(MP.PRIVATE_ACCOUNT))


func test_visit_runs_rug_list_then_leave():
	var s := _named()
	T.ok(not MP.finish_rug(s), "trust first")
	MP.finish_trust(s)
	T.eq(MP.step(s), "visit")
	T.ok(not MP.copy_list(s) and not MP.finish_visit(s), "rug before the fridge")
	T.ok(MP.finish_rug(s) and not MP.finish_rug(s))
	T.eq(MP.step(s), "fridge")
	T.ok(not MP.finish_visit(s), "list before leaving")
	T.ok(MP.copy_list(s) and not MP.copy_list(s))
	T.eq(MP.step(s), "leave")
	T.ok(MP.finish_visit(s) and not MP.finish_visit(s))
	T.eq(MP.step(s), "grace")
	T.ok(MP.passed(s, "leave") and not MP.passed(s, "grace"))


func test_visit_survives_a_reload():
	var s := _named(["kit_limit_kept"])
	MP.finish_trust(s)
	MP.finish_rug(s)
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.step(s), "fridge")
	T.ok(MP.pier_known(s))
	MP.copy_list(s)
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.step(s), "leave")
	T.ok(s.has_flag(MP.HOMES) and s.has_flag("chapter_two_done"))


func _at_grace() -> GameStateData:
	var s := _named()
	MP.finish_trust(s)
	MP.finish_rug(s)
	MP.copy_list(s)
	MP.finish_visit(s)
	return s


func test_grace_then_records_then_gauge():
	var s := _at_grace()
	T.ok(not MP.finish_records(s) and not MP.align(s), "stitches first")
	T.ok(MP.finish_grace(s) and not MP.finish_grace(s))
	T.ok(s.has_flag("missing_stitches"))
	T.eq(MP.step(s), "records")
	T.eq(MP.gauge_stage(s), "")
	T.ok(not MP.align(s), "poster first")
	T.ok(MP.finish_records(s) and not MP.finish_records(s))
	T.ok(s.has_flag("missing_poster"))
	T.eq(MP.step(s), "gauge")
	T.eq(MP.gauge_stage(s), "align")


func test_gauge_runs_align_trace_bridge_deduce():
	var s := _at_grace()
	MP.finish_grace(s)
	MP.finish_records(s)
	T.ok(not MP.trace(s, "steps"), "turn the map first")
	T.ok(not MP.cross_bridge(s) and not MP.solve(s))
	T.ok(MP.align(s) and not MP.align(s))
	T.eq(MP.gauge_stage(s), "trace")
	T.ok(not MP.trace(s, "bridge") and not MP.trace(s, ""), "not a route")
	T.ok(not MP.cross_bridge(s), "all three routes first")
	T.ok(MP.trace(s, "mill") and not MP.trace(s, "mill"))
	T.ok(MP.trace(s, "steps"))
	T.eq(MP.traces_left(s), ["gauge"])
	T.ok(not MP.solve(s))
	T.ok(MP.trace(s, "gauge"))
	T.ok(s.has_flag("missing_trace_steps") and s.has_flag("missing_trace_gauge") and s.has_flag("missing_trace_mill"))
	T.eq(MP.gauge_stage(s), "bridge")
	T.ok(not MP.solve(s), "the gap first")
	T.ok(MP.cross_bridge(s) and not MP.cross_bridge(s))
	T.ok(s.has_flag("missing_across"))
	T.eq(MP.gauge_stage(s), "deduce")
	T.eq(MP.step(s), "gauge")
	T.ok(MP.solve(s) and not MP.solve(s))
	T.ok(s.has_flag("missing_solved"))
	T.eq(MP.step(s), "homeward")
	T.eq(MP.gauge_stage(s), "")
	T.ok(MP.passed(s, "gauge") and not MP.passed(s, "homeward"))


func test_gauge_survives_a_reload_mid_trace():
	var s := _at_grace()
	MP.finish_grace(s)
	MP.finish_records(s)
	MP.align(s)
	MP.trace(s, "gauge")
	s = GameStateData.from_dict(s.to_dict())
	T.eq(MP.gauge_stage(s), "trace")
	T.eq(MP.traces_left(s), ["steps", "mill"])
	T.ok(not MP.trace(s, "gauge"))
	T.ok(s.has_flag("chapter_two_done"))
