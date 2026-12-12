extends RefCounted
## Befriending Gull through the real harbour conversation, with and without
## room in the party.

const HARBOUR := "res://maps/harbour.tscn"
const SAVE := "user://test_gull_party.json"
## Sit down on the quay, then let Wick go: the second option both times.
const PATIENT := 1
const JOIN_TEXT := "looks back"

var _old_save := ""
var _old_state: GameStateData
var _old_busy := false


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Wick plus `others` more creatures in the party.
func _spawn(others: int) -> Harbour:
	_old_save = Game.save_path
	_old_state = Game.state
	_old_busy = Game.busy
	Game.save_path = SAVE
	Game.new_game()
	Game.busy = false
	Game.state.set_flag("intro_done")
	Game.state.set_flag("lad_gone")
	for i in others:
		Game.state.party.append(Creature.create("tinclaw", 8))
	var h: Harbour = load(HARBOUR).instantiate()
	_tree().root.add_child(h)
	return h


func _done(h: Harbour) -> void:
	h.free()
	Game.save_path = _old_save
	Game.state = _old_state
	Game.busy = _old_busy
	for path in [SAVE, SAVE + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Talks to Gull the patient way and returns every text shown. Bounded, so a
## stuck conversation fails the test rather than hanging the suite.
func _befriend(h: Harbour) -> String:
	var gull := h.find_npc("gull")
	h.rook.global_position = gull.global_position + Vector3(-0.9, 0, 0)
	h.rook.face_toward(gull.global_position)
	h.wick.global_position = h.rook.global_position + Vector3.LEFT
	T.ok(h.interact(), "Gull answers")
	var said := PackedStringArray()
	for i in 600:
		if not h.dialogue.is_open():
			break
		if h.dialogue.choice_pending():
			h.dialogue.choose(PATIENT)
			continue
		var text: String = h.dialogue._text.text
		if said.is_empty() or said[-1] != text:
			said.append(text)
		h.dialogue.advance()
		await _tree().process_frame
	T.ok(not h.dialogue.is_open(), "conversation finished")
	return "\n".join(said)


func _gulls() -> Array:
	return Game.state.party.filter(func(c): return c.species_id == "gull")


func _check_joined(h: Harbour, said: String, size: int) -> void:
	T.eq(Game.state.party.size(), size)
	T.eq(_gulls().size(), 1, "exactly one Gull")
	if not _gulls().is_empty():
		T.eq(_gulls()[0].level, 10)
	T.ok(Game.state.has_flag("gull_befriended"), "befriended")
	T.ok(said.contains(JOIN_TEXT), "join narration")
	T.ok(not h.find_npc("gull").is_present(Game.state), "Gull leaves the boat")


func test_patience_adds_one_gull():
	var h := _spawn(0)
	var said := await _befriend(h)
	_check_joined(h, said, 2)
	_done(h)


func test_gull_takes_the_last_place():
	var h := _spawn(2)
	var said := await _befriend(h)
	_check_joined(h, said, 4)
	_done(h)


func test_full_party_leaves_gull_until_there_is_room():
	var h := _spawn(3)
	var said := await _befriend(h)
	T.eq(Game.state.party.size(), 4, "still four")
	T.eq(_gulls().size(), 0, "Gull did not join")
	T.ok(not Game.state.has_flag("gull_befriended"), "not befriended")
	T.ok(not said.contains(JOIN_TEXT), "no join narration")
	T.ok(said.contains("when there's room"), "Rook says why")
	var gull := h.find_npc("gull")
	T.ok(gull.visible and gull.is_present(Game.state), "Gull stays on the boat")
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved != null and not saved.has_flag("gull_befriended"), "autosave can retry too")

	Game.state.party.pop_back()
	said = await _befriend(h)
	_check_joined(h, said, 4)
	_done(h)


func test_approach_from_steps_finds_evidence_once():
	var h := _spawn(0)
	var gull := h.find_npc("gull")
	var steps := h.get_node("Triggers/QuaySteps") as Trigger
	h.rook.global_position = gull.global_position + Vector3(1.08, 0.04, 0.2)
	h.wick.global_position = h.rook.global_position + Vector3.RIGHT
	h.rook.face_toward(gull.global_position)
	for i in 5:
		await _tree().physics_frame
	T.ok(steps.overlaps_body(h.rook), "already on the landing")
	T.ok(not steps.is_active(Game.state))
	var requested := []
	h.dialogue_requested.connect(func(label): requested.append(label))
	T.ok(h.interact(), "face west to talk to Gull")
	for i in 90:
		if h.dialogue.choice_pending():
			h.dialogue.choose(PATIENT)
		else:
			h.dialogue.advance()
		await _tree().process_frame
		if Game.state.has_flag("quay_steps_searched"):
			break
	T.eq(requested, ["gull", "quay_steps"])
	T.ok(Game.state.case_file.has_clue("sawn_planks"))
	T.ok(h.get_node("World/Landing/PlankEnds").visible)
	T.ok(not h.get_node("GullScene/Guide").visible)
	T.ok(not steps.is_active(Game.state))
	T.ok(not h.dialogue.is_open() and not Game.busy)
	var saved := SaveSystem.load_state(SAVE)
	T.ok(saved != null and saved.has_flag("quay_steps_searched"))
	_done(h)
