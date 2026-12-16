extends Node
## The rehearsal. Opens the long opening on its own save. Flags after `--`:
##   --part=4        start at a part (1 to 7)
##   --auto          plays at reading speed using a temporary save
##   --through=1     with --auto, stop after a particular part
##   --fast          with --auto, advance through text and skip timed beats
##   --pick=0..2     preferred option for other choices
##   --stills=dir    saves a picture every few seconds
##   --goodbye=0..2  which answer --auto gives Ada
##   --replay        offers the skip to the funeral as if this weren't the first
##                   time. With --auto, takes it and checks the funeral save
##   --continue      restarts the saved part or resumes Chapter 1.
##                   Anything else starts the prologue again and saves over it
## Someone who has finished the prologue gets that offer anyway: Back in Part 1.


func _ready() -> void:
	var draft = load("res://tools/draft/draft.gd").new()
	draft.name = "Draft"
	for a in OS.get_cmdline_user_args():
		var value := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--part": draft.first = clampi(int(value), 1, 7)
			"--auto": draft.auto = true
			"--through": draft.through = clampi(int(value), 1, 7)
			"--fast": draft.fast = true
			"--stills": draft.stills = value
			"--goodbye": draft.goodbye = clampi(int(value), 0, 2)
			"--replay": draft.offer = true
			"--continue": draft.resume = true
			"--pick": draft.pick = int(value)
	get_tree().root.add_child.call_deferred(draft)
