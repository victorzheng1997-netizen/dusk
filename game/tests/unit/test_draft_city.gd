extends RefCounted
## Either answer to Mr Dunmore can follow either choice at the bench.
## Ending the admission without a jump once cut the whole bus sequence.


func test_both_replies_and_bench_routes_reach_the_bus():
	var parsed := DlgParser.parse(FileAccess.get_file_as_string("res://tools/draft/draft.dlg"))
	for left in [false, true]:
		for reply in 2:
			var state := GameStateData.new()
			state.set_flag("d_walked_away", left)
			var runner := DlgRunner.new(parsed.nodes, state)
			T.ok(runner.start("d5_found"))
			var poses := []
			var admitted := false
			var chose := false
			for step in 64:
				var event := runner.next()
				if event.t == "end":
					break
				match event.t:
					"pose":
						poses.append(event.pose)
					"choice":
						chose = true
						runner.choose(reply)
					"line":
						if event.speaker == "rook" and "trying to leave" in event.text:
							admitted = true
			T.ok(chose)
			T.eq(admitted, left)
			T.eq(poses, ["advert_gone", "dunmore_wakes", "coat", "feet", "jean_comes",
				"shoes_on", "help_up", "first_bus", "they_go"])
			T.ok(not runner.is_active())
