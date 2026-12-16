extends RefCounted
## Automated rehearsals save beside the player's games. Every file they make
## must go, even when a run is cut short.

const Draft := preload("res://tools/draft/draft.gd")
const TAILS := ["", ".tmp", ".prev"]


func _touch(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{}")
	f.close()


func test_a_finished_run_leaves_nothing_behind():
	var path := "user://prologue_auto_test.json"
	for tail in TAILS:
		_touch(path + tail)
	Draft.clear_run(path)
	for tail in TAILS:
		T.ok(not FileAccess.file_exists(path + tail), "no %s left" % (path + tail))


func test_a_new_run_sweeps_up_runs_that_ended_early():
	T.ok(not Draft.run_alive(999999), "the test's dead run really is dead")
	T.ok(Draft.run_alive(OS.get_process_id()), "and this one is alive")
	var dead := "user://prologue_auto_999999.json"
	var mine := "user://prologue_auto_%d.json" % OS.get_process_id()
	for tail in TAILS:
		_touch(dead + tail)
	_touch(mine)
	_touch("user://save.json.keep_test")
	Draft.sweep_stale_runs()
	for tail in TAILS:
		T.ok(not FileAccess.file_exists(dead + tail), "swept %s" % (dead + tail))
	T.ok(FileAccess.file_exists(mine), "a run still going keeps its save")
	T.ok(FileAccess.file_exists("user://save.json.keep_test"), "nothing else is touched")
	DirAccess.remove_absolute(mine)
	DirAccess.remove_absolute("user://save.json.keep_test")
