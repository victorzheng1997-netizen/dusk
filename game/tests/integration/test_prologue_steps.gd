extends RefCounted
## People in the prologue walk to their marks. Nobody glides on still feet.

const Bus := preload("res://tests/integration/test_draft_bus.gd")


func test_ada_steps_back_for_the_photo_and_in_again():
	var rig := Bus.new()
	var draft: Node = await rig._start()
	await rig._until_open(draft)
	var memory: Node = draft.room.get_node("Memory")
	for beat in ["camera", "ask"]:
		var from: float = memory.ada.position.x
		memory.play(beat)
		var last := from
		var walked := 0.0
		for i in 60:
			if not memory._tween.is_running():
				break
			memory._tween.custom_step(0.02)
			var moved: float = absf(memory.ada.position.x - last)
			last = memory.ada.position.x
			T.ok(moved < 0.05, "%s has no jump" % beat)
			if memory.ada.get_meta("frame").begins_with("walk"):
				walked += moved
		memory.land()
		T.ok(walked > 0.4, "%s is walked, not slid: %.2f" % [beat, walked])
	T.eq(memory.ada.get_meta("frame"), "idle_right_0")
	rig._finish(draft)
