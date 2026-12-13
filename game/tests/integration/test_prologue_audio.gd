extends RefCounted
## What the prologue is playing when somebody presses Confirm. Nothing from
## a finished beat may run on under the next line.

const Sounds := preload("res://prologue/call_sounds.gd")
const SAVE := "user://test_prologue_audio.json"

var tree := Engine.get_main_loop() as SceneTree


func _night() -> Array:
	Game.save_path = SAVE
	Game.busy = false
	Game.new_game()
	LongOpening.tell()
	Game.story = Game.story.duplicate()
	Game.story.merge(DlgParser.parse(FileAccess.get_file_as_string(LongOpening.WORDS)).nodes, true)
	tree.change_scene_to_file(LongOpening.ROOM)
	await tree.scene_changed
	var h := tree.current_scene as Harbour
	var night: Node = h.place._night
	# The scene starts itself. After its first conversation it waits for Rook
	# to look round, with the cast in place for the call.
	for i in 900:
		await tree.physics_frame
		if h.dialogue.is_open():
			h.dialogue.advance()
		elif night.ended == "d4_start":
			break
	return [h, night]


func _ticks(n: int) -> void:
	for i in n:
		await tree.physics_frame


func test_calls_machines_and_confirm():
	var old := [Game.state, Game.save_path, Game.busy, Game.story]
	var made: Array = await _night()
	var h: Harbour = made[0]
	var night: Node = made[1]
	var bell := Sounds.ring().data

	# Ada's phone only rings once Rook has the receiver up.
	T.ok(h.dialogue.begin("d4_call"))
	var rang := false
	for i in 150:
		await tree.physics_frame
		if night.tune.playing:
			rang = true
			T.ok(night.props.Night.off_hook and h.rook.pose == "phone", "Rook is holding the phone")
			break
	T.ok(rang and night.tune.stream.data == bell, "it rings at Ada's end")
	T.ok(h.dialogue.in_beat())
	h.dialogue.advance()
	T.ok(not h.dialogue.in_beat() and not night.tune.playing, "Ada has picked up, so it stops")

	# Pike's pen is part of a beat too.
	night._on_pose("draft", "pen")
	T.ok(night.tune.playing)
	h.dialogue.beat_finished.emit()
	T.ok(not night.tune.playing, "the pen stops with its beat")

	# A phone nobody has answered rings through whatever else is going on.
	night._ringing = true
	night._sound("ring")
	h.dialogue.beat_finished.emit()
	T.ok(night.tune.playing, "still ringing")
	night._ringing = false
	night.tune.stop()

	night._sound("rumble")
	T.ok(night.rumble.playing)
	night._wind_down()
	await _ticks(12)
	T.ok(night.rumble.playing and night.rumble.volume_linear < 0.9, "winding down")
	await _ticks(40)
	T.ok(not night.rumble.playing, "stopped")

	tree.current_scene.free()
	for tail in ["", ".tmp"]:
		DirAccess.remove_absolute(SAVE + tail)
	Game.state = old[0]
	Game.save_path = old[1]
	Game.busy = old[2]
	Game.story = old[3]


func test_machines_loop_without_a_tick():
	var clip := Sounds.machines()
	var data := clip.data
	var n := data.size() / 2
	T.eq(clip.loop_end, n)
	var usual := 0
	for i in n - 1:
		usual = maxi(usual, absi(data.decode_s16(i * 2 + 2) - data.decode_s16(i * 2)))
	T.ok(absi(data.decode_s16(0) - data.decode_s16(n * 2 - 2)) <= usual, "the seam is no bigger than any other step")
