class_name SysBench
extends RefCounted
## Headless CPU, loading, memory and gameplay systems benchmark suite.
## Run via tools/bench_sys.sh or directly from tests.
## Categories:
##   maps      Cold ResourceLoader.load + instantiate + node/mesh/light/memory stats
##   physics   Active Walker + Follower + CameraRig 60 Hz tick cost on outdoor maps
##   battle    BattleRules + BattlePilot throughput across Chapters 1 to 7 encounters
##   story     DlgParser throughput on all .dlg scripts and GameData JSON decoding
##   save_case SaveSystem JSON round-trip and CasePages / CaseFile rebuild cost

const STORY_DIR := "res://story"

const SUITES := ["maps", "physics", "battle", "story", "save_case"]
const PHYSICS_MAPS := ["harbour", "marsh", "cannery"]
const BATTLES := [
	"lad_quay", "wild_tinclaw", "wild_haarmoth", "marsh_gate", "pike", "ring",
	"marsh_driver", "spar_moss", "trust_lad", "cost_foreman", "cost_coyle",
]
const DATA_FILES := ["battles.json", "clues.json", "deductions.json", "moves.json", "speakers.json", "species.json"]


## Load scripts that touch autoloads dynamically so --script runners compile before autoloads exist.
static func _long_opening():
	return load("res://world/long_opening.gd")


static func _case_pages():
	return load("res://case/case_pages.gd")


static func physics_maps() -> Array[String]:
	var ids: Array[String] = []
	for id in PHYSICS_MAPS:
		ids.append(id)
	var lo = _long_opening()
	if lo and lo.installed and not ids.has(lo.CITY):
		ids.append(lo.CITY)
	return ids

## Iteration counts (can be lowered in unit/integration tests for speed).
var map_iters := 3
var physics_ticks := 240
var physics_warmup := 20
var battle_runs := 100
var story_iters := 50
var save_iters := 100
var case_iters := 200


func run(tree: SceneTree, selected: Array[String] = []) -> Dictionary:
	var suites: Array[String] = []
	if selected.is_empty():
		for s in SUITES:
			suites.append(s)
	else:
		for s in selected:
			if SUITES.has(s) and not suites.has(s):
				suites.append(s)
	var out := {
		"os": OS.get_name(),
		"cpu": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"godot": Engine.get_version_info().string,
		"build": "debug" if OS.is_debug_build() else "release",
		"suites": suites,
		"maps": [],
		"physics": [],
		"battle": [],
		"story": {},
		"save_case": {},
		"metrics": {},
	}
	if suites.has("maps"):
		out.maps = _bench_maps(tree)
		for row in out.maps:
			out.metrics["maps/%s/load_ms" % row.map] = row.load_ms
			out.metrics["maps/%s/inst_ms" % row.map] = row.inst_ms
	if suites.has("physics"):
		out.physics = await _bench_physics(tree)
		for row in out.physics:
			out.metrics["physics/%s/p95_ms" % row.map] = row.p95_ms
	if suites.has("battle"):
		out.battle = _bench_battles()
		var total_us := 0.0
		var total_turns := 0
		for row in out.battle:
			out.metrics["battle/%s/us_per_turn" % row.battle] = row.us_per_turn
			total_us += row.total_ms * 1000.0
			total_turns += int(row.turns)
		if total_turns > 0:
			out.metrics["battle/overall/us_per_turn"] = total_us / float(total_turns)
	if suites.has("story"):
		out.story = _bench_story()
		out.metrics["story/dlg_parse_ms"] = out.story.dlg_p50_ms
		out.metrics["story/json_parse_ms"] = out.story.json_p50_ms
	if suites.has("save_case"):
		out.save_case = _bench_save_case()
		out.metrics["save_case/save_ms"] = out.save_case.save_p50_ms
		out.metrics["save_case/load_ms"] = out.save_case.load_p50_ms
		out.metrics["save_case/case_pages_ms"] = out.save_case.pages_p50_ms
	return out


func _bench_maps(tree: SceneTree) -> Array:
	var game := tree.root.get_node("Game")
	var ids: Array = game.MAPS.keys()
	for id in game.VISITS:
		if not ids.has(id):
			ids.append(id)
	var lo = _long_opening()
	if lo and lo.installed:
		for id in lo.MAPS:
			if not ids.has(id):
				ids.append(id)
	ids.sort()
	var rows: Array = []
	for id in ids:
		var path: String = game.map_path(id)
		var load_samples: Array = []
		var inst_samples: Array = []
		var nodes := 0
		var meshes := 0
		var lights := 0
		var mem_kb := 0.0
		for i in maxi(map_iters, 1):
			var t0 := Time.get_ticks_usec()
			var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
			var t1 := Time.get_ticks_usec()
			load_samples.append((t1 - t0) / 1000.0)
			if packed == null:
				continue
			var mem_before := Performance.get_monitor(Performance.MEMORY_STATIC)
			var t2 := Time.get_ticks_usec()
			var inst: Node = packed.instantiate()
			inst.set("run_dialogue", false)
			tree.root.add_child(inst)
			var t3 := Time.get_ticks_usec()
			inst_samples.append((t3 - t2) / 1000.0)
			var mem_after := Performance.get_monitor(Performance.MEMORY_STATIC)
			if i == 0:
				var counts := _count_nodes(inst)
				nodes = counts.nodes
				meshes = counts.meshes
				lights = counts.lights
				mem_kb = maxf(0.0, (mem_after - mem_before) / 1024.0)
			inst.free()
		var lsum := BenchStats.summarize(load_samples)
		var isum := BenchStats.summarize(inst_samples)
		rows.append({
			"map": id,
			"load_ms": lsum.p50,
			"inst_ms": isum.p50,
			"total_ms": lsum.p50 + isum.p50,
			"nodes": nodes,
			"meshes": meshes,
			"lights": lights,
			"mem_kb": mem_kb,
		})
	return rows


func _count_nodes(root: Node) -> Dictionary:
	var nodes := 0
	var meshes := 0
	var lights := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes += 1
		if n is MeshInstance3D:
			meshes += 1
		elif n is Light3D:
			lights += 1
		for c in n.get_children():
			stack.append(c)
	return {"nodes": nodes, "meshes": meshes, "lights": lights}


func _bench_physics(tree: SceneTree) -> Array:
	var game := tree.root.get_node("Game")
	var rows: Array = []
	for id in physics_maps():
		var packed := load(game.map_path(id)) as PackedScene
		var inst: Node = packed.instantiate()
		inst.set("run_dialogue", false)
		tree.root.add_child(inst)
		var rook := inst.get_node("Rook") as Walker
		rook.player_controlled = false
		rook.running = true
		var start_x := rook.global_position.x
		var dir := 1.0
		var samples: Array = []
		var total_ticks := physics_warmup + physics_ticks
		var last_us := Time.get_ticks_usec()
		for tick in total_ticks:
			if rook.global_position.x >= start_x + 3.0:
				dir = -1.0
			elif rook.global_position.x <= start_x - 3.0:
				dir = 1.0
			rook.input_override = Vector2(dir, 0.0)
			await tree.physics_frame
			var now := Time.get_ticks_usec()
			if tick >= physics_warmup:
				samples.append((now - last_us) / 1000.0)
			last_us = now
		rook.input_override = null
		inst.free()
		await tree.process_frame
		var s := BenchStats.summarize(samples)
		rows.append({
			"map": id,
			"ticks": samples.size(),
			"p50_ms": s.p50,
			"p95_ms": s.p95,
			"max_ms": s.max,
			"headroom_60fps": BenchStats.headroom(s.p95),
		})
	return rows


func _bench_battles() -> Array:
	var rows: Array = []
	for id in BATTLES:
		var spec := GameData.battle(id)
		if spec.is_empty():
			continue
		var turns := 0
		var wins := 0
		var wick_level := 12
		if id == "cost_coyle":
			wick_level = 20
		elif id == "cost_foreman":
			wick_level = 19
		elif id == "trust_lad":
			wick_level = 17
		elif id in ["marsh_driver", "spar_moss"]:
			wick_level = 14
		var t0 := Time.get_ticks_usec()
		for r in maxi(battle_runs, 1):
			var party: Array = [Creature.create("wick", wick_level)]
			if id == "cost_coyle":
				party.append(Creature.create("gull", 19))
				party.append(Creature.create("tinclaw", 19))
				party.append(Creature.create("haarmoth", 19))
			elif id == "cost_foreman":
				party.append(Creature.create("gull", 18))
				party.append(Creature.create("tinclaw", 18))
				party.append(Creature.create("haarmoth", 18))
			elif id == "trust_lad":
				party.append(Creature.create("gull", 16))
				party.append(Creature.create("tinclaw", 16))
			elif id in ["marsh_driver", "spar_moss"]:
				party.append(Creature.create("gull", 12))
			elif id in ["marsh_gate", "pike", "ring"]:
				party.append(Creature.create("gull", 10))
			var fight := BattleRules.create(spec, party, 1000 + r)
			fight.events_on = false
			while fight.result == "" and fight.round_no < 60:
				while not fight.empty_places.is_empty():
					fight.send_in(fight.reserves()[0].id)
				for c in BattlePilot.plan(fight):
					fight.act(c[0], c[1], c[2])
				fight.end_round()
			turns += fight.round_no
			wins += int(fight.result == "won")
		var elapsed_ms := (Time.get_ticks_usec() - t0) / 1000.0
		var us_per_turn := (elapsed_ms * 1000.0) / float(maxi(turns, 1))
		var turns_per_sec := float(turns) / maxf(elapsed_ms / 1000.0, 0.000001)
		rows.append({
			"battle": id,
			"foe": ", ".join(spec.enemies.map(func(d): return "%s lv%d" % [d.species, int(d.get("level", wick_level))])),
			"runs": battle_runs,
			"turns": turns,
			"avg_turns": float(turns) / float(maxi(battle_runs, 1)),
			"win_pct": float(wins) * 100.0 / float(maxi(battle_runs, 1)),
			"total_ms": elapsed_ms,
			"us_per_turn": us_per_turn,
			"turns_per_sec": turns_per_sec,
		})
	return rows


func _bench_story() -> Dictionary:
	var dlg_texts: Array[String] = []
	var total_lines := 0
	var total_nodes := 0
	var total_cmds := 0
	var dir := DirAccess.open(STORY_DIR)
	var paths: Array[String] = []
	if dir:
		var files: Array[String] = []
		for f in dir.get_files():
			if f.ends_with(".dlg"):
				files.append(f)
		files.sort()
		for f in files:
			paths.append(STORY_DIR + "/" + f)
	var lo = _long_opening()
	if lo and FileAccess.file_exists(lo.WORDS):
		paths.append(lo.WORDS)
	for path in paths:
		var text := FileAccess.get_file_as_string(path)
		dlg_texts.append(text)
		total_lines += text.count("\n") + 1
	var dlg_samples: Array = []
	for i in maxi(story_iters, 1):
		var nodes_seen := 0
		var cmds_seen := 0
		var t0 := Time.get_ticks_usec()
		for text in dlg_texts:
			var parsed := DlgParser.parse(text)
			nodes_seen += parsed.nodes.size()
			for label in parsed.nodes:
				cmds_seen += parsed.nodes[label].size()
		var dt := (Time.get_ticks_usec() - t0) / 1000.0
		dlg_samples.append(dt)
		if i == 0:
			total_nodes = nodes_seen
			total_cmds = cmds_seen
	var json_texts: Array[String] = []
	for f in DATA_FILES:
		var path: String = "res://data/" + str(f)
		if FileAccess.file_exists(path):
			json_texts.append(FileAccess.get_file_as_string(path))
	var json_samples: Array = []
	for i in maxi(story_iters, 1):
		var t0 := Time.get_ticks_usec()
		for text in json_texts:
			var _d = JSON.parse_string(text)
		json_samples.append((Time.get_ticks_usec() - t0) / 1000.0)
	var dlg_sum := BenchStats.summarize(dlg_samples)
	var json_sum := BenchStats.summarize(json_samples)
	return {
		"dlg_files": paths.size(),
		"dlg_lines": total_lines,
		"dlg_nodes": total_nodes,
		"dlg_cmds": total_cmds,
		"dlg_p50_ms": dlg_sum.p50,
		"dlg_p95_ms": dlg_sum.p95,
		"lines_per_sec": float(total_lines) / maxf(dlg_sum.p50 / 1000.0, 0.000001),
		"json_files": json_texts.size(),
		"json_p50_ms": json_sum.p50,
		"json_p95_ms": json_sum.p95,
	}


func _bench_save_case() -> Dictionary:
	var state := _populated_state()
	var tmp_path := "user://sysbench_save_%d.json" % Time.get_ticks_usec()
	var save_samples: Array = []
	var load_samples: Array = []
	for i in maxi(save_iters, 1):
		var t0 := Time.get_ticks_usec()
		var err := SaveSystem.save(state, tmp_path)
		var t1 := Time.get_ticks_usec()
		if err == OK:
			save_samples.append((t1 - t0) / 1000.0)
		var t2 := Time.get_ticks_usec()
		var loaded := SaveSystem.load_state(tmp_path)
		var t3 := Time.get_ticks_usec()
		if loaded != null:
			load_samples.append((t3 - t2) / 1000.0)
	var file_bytes := 0
	if FileAccess.file_exists(tmp_path):
		var f := FileAccess.open(tmp_path, FileAccess.READ)
		if f:
			file_bytes = f.get_length()
			f.close()
		DirAccess.remove_absolute(tmp_path)
	var case_pages = _case_pages()
	var pages_samples: Array = []
	var people_count := 0
	var places_count := 0
	for i in maxi(case_iters, 1):
		var t0 := Time.get_ticks_usec()
		var people: Array = case_pages.people(state)
		var places: Array = case_pages.places(state)
		var t1 := Time.get_ticks_usec()
		pages_samples.append((t1 - t0) / 1000.0)
		if i == 0:
			people_count = people.size()
			places_count = places.size()
	var deduce_samples: Array = []
	var all_deds := GameData.deductions()
	var clue_ids := _all_clue_ids()
	for i in maxi(case_iters, 1):
		var cf := CaseFile.new()
		for cid in clue_ids:
			cf.add_clue(cid)
		var t0 := Time.get_ticks_usec()
		for d in all_deds:
			var pair: Array = d.get("clues", [])
			if pair.size() == 2:
				cf.try_deduce(pair[0], pair[1])
		deduce_samples.append((Time.get_ticks_usec() - t0) / 1000.0)
	var ssum := BenchStats.summarize(save_samples)
	var lsum := BenchStats.summarize(load_samples)
	var psum := BenchStats.summarize(pages_samples)
	var dsum := BenchStats.summarize(deduce_samples)
	return {
		"save_bytes": file_bytes,
		"save_p50_ms": ssum.p50,
		"save_p95_ms": ssum.p95,
		"load_p50_ms": lsum.p50,
		"load_p95_ms": lsum.p95,
		"people_entries": people_count,
		"places_entries": places_count,
		"pages_p50_ms": psum.p50,
		"pages_p95_ms": psum.p95,
		"deduce_all_p50_ms": dsum.p50,
	}


func _all_clue_ids() -> Array[String]:
	var out: Array[String] = []
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/clues.json"))
	if d is Dictionary:
		for k in d.keys():
			out.append(str(k))
		out.sort()
	return out


func _populated_state() -> GameStateData:
	var s := GameStateData.new()
	s.map = "office"
	s.position = Vector3(0.2, 0.0, 1.4)
	s.facing = Vector2(0.0, -1.0)
	s.party = [
		Creature.create("wick", 20),
		Creature.create("gull", 19),
		Creature.create("tinclaw", 18),
		Creature.create("haarmoth", 18),
	]
	for flag in [
		"prologue_done", "service_done", "spoke_harrow", "spoke_grace", "spoke_keeper",
		"intro_done", "met_keeper", "ada_key", "asked_kit", "homecoming", "photo_seen",
		"wick_bus_ride", "met_bryony", "met_lettie", "lettie_truth", "bed_claimed",
		"lad_quay_won", "lad_gone", "gull_befriended", "slice_complete", "marsh_arrived",
		"marsh_gate_won", "pike_won", "ring_won", "chapter1_complete",
		"fund_request", "paper_walk_home", "paper_slept", "records_next", "at_records",
		"counter_ready", "sam_approved", "kennels_next", "sale_recorded", "marsh_lead",
		"pen_open", "at_pen", "home_next", "chapter_two_done",
		"missing_started", "missing_morning_done", "missing_letter_read", "missing_office",
		"missing_collar", "missing_bill", "missing_transfers", "missing_practice_done",
		"missing_hem_open", "missing_barney", "missing_trust_done", "missing_rug",
		"missing_homes", "missing_visit_done", "missing_stitches", "missing_poster",
		"missing_aligned", "missing_trace_steps", "missing_trace_gauge", "missing_trace_mill",
		"missing_across", "missing_solved", "chapter_three_done",
		"chapter_four_done", "trust_lad_won", "trust_bill_done", "chapter_five_done",
		"ward_account_done", "chapter_six_done", "cost_manifest", "cost_foreman_won",
		"cost_coyle_won", "cost_caught", "chapter_seven_done",
		"light_started", "light_vote", "chapter_eight_done", "home_kit", "home_memorial",
	]:
		s.set_flag(flag)
	for cid in _all_clue_ids():
		s.case_file.add_clue(cid)
	for d in GameData.deductions():
		var pair: Array = d.get("clues", [])
		if pair.size() == 2:
			s.case_file.try_deduce(pair[0], pair[1])
	return s


static func format_report(data: Dictionary, baseline: Dictionary = {}) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("SYSBENCH %s (%d cores), %s, Godot %s %s" % [
		data.cpu, data.cores, data.os, data.godot, data.build])
	if not data.maps.is_empty():
		lines.append("SYSBENCH --- Map Load & Instantiate (all %d maps) ---" % data.maps.size())
		lines.append("SYSBENCH %-12s | %8s %8s %8s | %6s %6s %6s | %8s" % [
			"map", "load ms", "inst ms", "total ms", "nodes", "meshes", "lights", "mem KB"])
		for r in data.maps:
			lines.append("SYSBENCH %-12s | %8.2f %8.2f %8.2f | %6d %6d %6d | %8.0f" % [
				r.map, r.load_ms, r.inst_ms, r.total_ms, r.nodes, r.meshes, r.lights, r.mem_kb])
	if not data.physics.is_empty():
		lines.append("SYSBENCH --- Overworld Physics Tick (60 Hz budget: 16.67 ms) ---")
		lines.append("SYSBENCH %-12s | %6s | %8s %8s %8s | %10s" % [
			"map", "ticks", "p50 ms", "p95 ms", "max ms", "headroom"])
		for r in data.physics:
			lines.append("SYSBENCH %-12s | %6d | %8.3f %8.3f %8.3f | %9.1fx" % [
				r.map, r.ticks, r.p50_ms, r.p95_ms, r.max_ms, r.headroom_60fps])
	if not data.battle.is_empty():
		lines.append("SYSBENCH --- Battle Engine Simulation ---")
		lines.append("SYSBENCH %-14s %-14s | %6s %7s | %8s %9s | %7s" % [
			"encounter", "foe", "avg_t", "win %", "us/turn", "turns/s", "total ms"])
		for r in data.battle:
			lines.append("SYSBENCH %-14s %-14s | %6.1f %6.0f%% | %8.1f %9.0f | %7.2f" % [
				r.battle, r.foe, r.avg_turns, r.win_pct, r.us_per_turn, r.turns_per_sec, r.total_ms])
	if not data.story.is_empty():
		var st: Dictionary = data.story
		lines.append("SYSBENCH --- Story & Data Parsing ---")
		lines.append("SYSBENCH DlgParser (%d files, %d lines, %d nodes, %d cmds): p50 %.2f ms, p95 %.2f ms (%.0f lines/s)" % [
			st.dlg_files, st.dlg_lines, st.dlg_nodes, st.dlg_cmds, st.dlg_p50_ms, st.dlg_p95_ms, st.lines_per_sec])
		lines.append("SYSBENCH GameData JSON (%d files): p50 %.3f ms, p95 %.3f ms" % [
			st.json_files, st.json_p50_ms, st.json_p95_ms])
	if not data.save_case.is_empty():
		var sc: Dictionary = data.save_case
		lines.append("SYSBENCH --- Save/Load & Case File ---")
		lines.append("SYSBENCH SaveSystem (%d B): save p50 %.3f ms (p95 %.3f ms) | load p50 %.3f ms (p95 %.3f ms)" % [
			sc.save_bytes, sc.save_p50_ms, sc.save_p95_ms, sc.load_p50_ms, sc.load_p95_ms])
		lines.append("SYSBENCH CasePages (%d people, %d places): p50 %.3f ms (p95 %.3f ms) | deduce-all p50 %.3f ms" % [
			sc.people_entries, sc.places_entries, sc.pages_p50_ms, sc.pages_p95_ms, sc.deduce_all_p50_ms])
	if not baseline.is_empty():
		var slow := check_regressions(data.metrics, baseline)
		if slow.is_empty():
			lines.append("SYSBENCH baseline: all matched metrics within threshold")
		else:
			for msg in slow:
				lines.append("SYSBENCH regression: " + msg)
	return lines


## CPU/IO regression threshold: slower than baseline by >20% and >0.2 ms.
static func check_regressions(metrics: Dictionary, baseline: Dictionary) -> Array[String]:
	var slow: Array[String] = []
	for key in metrics:
		var base := float(baseline.get(key, 0.0))
		var now := float(metrics[key])
		if base > 0.0 and now > base * 1.2 and (now - base) > 0.2:
			slow.append("%s %.3f vs %.3f (%+.0f%%)" % [key, now, base, (now - base) / base * 100.0])
	return slow
