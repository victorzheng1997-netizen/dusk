extends RefCounted


func _cmds(text: String, label := "a") -> Array:
	var r := DlgParser.parse(text)
	T.eq(r.errors, [], "unexpected errors")
	return r.nodes.get(label, [])


func test_line_with_mood():
	var c := _cmds("=== a\nkeeper(wary): Hello.")
	T.eq(c, [{"op": "line", "speaker": "keeper", "mood": "wary", "text": "Hello."}])


func test_default_mood():
	var c := _cmds("=== a\nrook: Evening. Again: evening.")
	T.eq(c[0].mood, "neutral")
	T.eq(c[0].text, "Evening. Again: evening.")


func test_narration():
	var c := _cmds("# a comment\n\n=== a\n> The fog thickens.")
	T.eq(c, [{"op": "narr", "text": "The fog thickens."}])


func test_choice_group():
	var c := _cmds("=== a\n* Ask about the lamp -> b\n* Leave -> c\n=== b\n=== c")
	T.eq(c.size(), 1)
	T.eq(c[0].op, "choice")
	T.eq(c[0].options, [{"text": "Ask about the lamp", "label": "b"}, {"text": "Leave", "label": "c"}])


func test_choice_groups_split_by_other_lines():
	var c := _cmds("=== a\n* One -> a\n> pause\n* Two -> a")
	T.eq(c.size(), 3)
	T.eq(c[0].options.size(), 1)


func test_commands():
	var c := _cmds("=== a\n@set f1\n@clear f2\n@clue keepers_lamp\n@goto b\n@if f1 -> b\n@ifnot f2 -> b\n@battle lad_quay\n@befriend gull 8\n@pose wick growl\n@icon wick alert\n@end\n=== b")
	T.eq(c[0], {"op": "set", "arg": "f1"})
	T.eq(c[1], {"op": "clear", "arg": "f2"})
	T.eq(c[2], {"op": "clue", "arg": "keepers_lamp"})
	T.eq(c[3], {"op": "goto", "arg": "b"})
	T.eq(c[4], {"op": "if", "arg": "f1", "label": "b"})
	T.eq(c[5], {"op": "ifnot", "arg": "f2", "label": "b"})
	T.eq(c[6], {"op": "battle", "arg": "lad_quay"})
	T.eq(c[7], {"op": "befriend", "arg": "gull", "level": 8})
	T.eq(c[8], {"op": "pose", "arg": "wick", "value": "growl"})
	T.eq(c[9], {"op": "icon", "arg": "wick", "value": "alert"})
	T.eq(c[10], {"op": "end"})


func test_unknown_command_error():
	var r := DlgParser.parse("=== a\n> ok\n@dance wildly")
	T.eq(r.errors.size(), 1)
	T.ok(r.errors[0].begins_with("line 3:"), r.errors[0])


func test_goto_unknown_label_error():
	var r := DlgParser.parse("=== a\n@goto nowhere\n@if f -> gone\n@ifnot f -> lost\n* Go -> missing")
	T.eq(r.errors.size(), 4, str(r.errors))
	T.ok(r.errors[0].contains("nowhere"), str(r.errors))


func test_line_outside_node_error():
	var r := DlgParser.parse("rook: Hello.\n=== a")
	T.eq(r.errors.size(), 1)
	T.ok(r.errors[0].begins_with("line 1:"), str(r.errors))


func test_missing_args_error():
	var r := DlgParser.parse("=== a\n@set\n@befriend gull\n@pose wick")
	T.eq(r.errors.size(), 3, str(r.errors))


func test_duplicate_node_error():
	var r := DlgParser.parse("=== a\n=== a")
	T.eq(r.errors.size(), 1)


func test_ending_card_requires_copy():
	T.eq(_cmds("=== a\n@card To be continued."), [{"op": "card", "text": "To be continued."}])
	T.eq(DlgParser.parse("=== a\n@card").errors.size(), 1)


func test_beat_duration():
	T.eq(_cmds("=== a\n@beat 800"), [{"op": "beat", "ms": 800}])
	for value in ["", "0", "-1", "10001", "0.5", "500 ms"]:
		T.ok(not DlgParser.parse("=== a\n@beat " + value).errors.is_empty(), value)
