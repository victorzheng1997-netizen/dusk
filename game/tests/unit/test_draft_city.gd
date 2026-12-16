extends RefCounted
## Wardrobe continuity on both answers at the bench. Test the exact images:
## the normal dialogue fallback would silently put the old coat back on.

const SCRIPT := "res://prologue/opening.dlg"


func test_wick_ages_between_the_city_and_the_call():
	var nodes: Dictionary = DlgParser.parse(FileAccess.get_file_as_string(SCRIPT)).nodes
	var seen := {}
	for label: String in nodes:
		if not label.begins_with("d5_") and not label.begins_with("d6_"):
			continue
		for line: Dictionary in nodes[label]:
			if line.op != "line" or line.speaker != "wick":
				continue
			var city := label.begins_with("d5_")
			T.eq(line.mood.begins_with("city_"), city, label)
			if city:
				seen[line.mood] = true
				T.ok(ResourceLoader.exists(DialogueBox.BUSTS % ["wick", line.mood]), line.mood)
	T.eq(seen.size(), 4)


func test_both_replies_and_bench_routes_reach_the_bus():
	var parsed := DlgParser.parse(FileAccess.get_file_as_string(SCRIPT))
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
						if event.speaker == "rook":
							T.eq(event.mood.begins_with("shirt_"), "coat" in poses)
						if event.speaker == "dunmore":
							T.eq(event.mood == "coat", "coat" in poses)
						var path := DialogueBox.BUSTS % [event.speaker, event.mood]
						T.ok(ResourceLoader.exists(path), path)
						if event.speaker == "rook" and "trying to leave" in event.text:
							admitted = true
			T.ok(chose)
			T.eq(admitted, left)
			T.eq(poses, ["advert_gone", "dunmore_wakes", "coat", "feet", "jean_comes",
				"shoes_on", "help_up", "first_bus", "they_go"])
			T.ok(not runner.is_active())


## Talking to Wick while Rook can walk must always get an answer. Only the
## end of the city morning, when Rook can't move, keeps the empty scene.
func test_wick_answers_wherever_rook_can_talk_to_her():
	var nodes: Dictionary = DlgParser.parse(FileAccess.get_file_as_string(SCRIPT)).nodes
	var director := FileAccess.get_file_as_string("res://prologue/director.gd")
	var found := RegEx.create_from_string('wick_chat = "(\\w+)"').search_all(director)
	T.ok(found.size() >= 9)
	for m in found:
		var label := m.get_string(1)
		if label == "d5_nothing":
			continue
		T.ok(nodes.has(label), label)
		var speaks := false
		for line: Dictionary in nodes.get(label, []):
			if line.op == "line" and line.speaker == "wick":
				speaks = true
				var path := DialogueBox.BUSTS % ["wick", line.mood]
				T.ok(ResourceLoader.exists(path), path)
		T.ok(speaks or label == "d5_low", label)
