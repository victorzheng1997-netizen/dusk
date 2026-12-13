extends Node
## THROWAWAY. Opens the rough prologue. Flags after `--`:
##   --part=4        start at a part (1 to 7)
##   --auto          plays at reading speed using a temporary save
##   --through=1     with --auto, stop after a particular part
##   --fast          with --auto, advance through text and skip timed beats
##   --pick=0..2     preferred option for other choices
##   --stills=dir    saves a picture every few seconds
##   --goodbye=0..2  which answer --auto gives Ada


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
			"--pick": draft.pick = int(value)
	get_tree().root.add_child.call_deferred(draft)
