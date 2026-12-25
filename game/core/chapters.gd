extends RefCounted
## Chapter select. Each chapter starts from the player's own game as it was on
## reaching that chapter, or from a ready-made one if they never have.
##
## The copies are ordinary saves, kept in a folder beside the first slot. The
## ready-made ones are in data/chapters, written by tools/chapter_starts.sh.

const TITLES := ["The Funeral", "The Paper Trail", "The Missing", "The Fire", "The People We Trust",
	"What Ada Knew", "The Cost of Truth", "The Last Light", "Home"]
## What has just happened when each chapter begins.
const MARKS := ["", "chapter1_complete", "chapter_two_done", "chapter_three_done", "chapter_four_done",
	"chapter_five_done", "chapter_six_done", "chapter_seven_done", "chapter_eight_done"]
const READY := "res://data/chapters/%d.json"
## Left once a game has been finished, so replacing that game keeps the list.
const FINISHED := "finished"


## The chapter a game has reached, from 1, with Home as 9. 0 in the prologue.
static func reached(s: GameStateData) -> int:
	if s.has_flag("prologue_pending"):
		return 0
	for n in range(MARKS.size(), 1, -1):
		if s.has_flag(MARKS[n - 1]):
			return n
	return 1


## Goes with the slots, so tests and recordings have their own.
static func folder() -> String:
	return SaveSlots.paths()[0].get_basename() + "_chapters"


static func path_for(n: int) -> String:
	return folder().path_join("%d.json" % n)


static func keep(n: int, s: GameStateData) -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	var err := SaveSystem.save(s, path_for(n))
	if err != OK:
		push_warning("couldn't keep the start of chapter %d: %s" % [n, error_string(err)])


## The day the player's own copy was made, or "" if the start is ready-made.
static func kept(n: int) -> String:
	var path := path_for(n)
	if SaveSystem.load_state(path) == null:
		return ""
	return SaveSlots._when(FileAccess.get_modified_time(path)).get_slice(",", 0)


static func start(n: int) -> GameStateData:
	var own := SaveSystem.load_state(path_for(n))
	if own:
		return own
	# Whoever played it to here may have just come out of a fight.
	var ready := SaveSystem.load_state(READY % n)
	ready.heal_everyone()
	return ready


## Whether the story has been finished in any game on this Mac.
static func unlocked() -> bool:
	var note := folder().path_join(FINISHED)
	if FileAccess.file_exists(note):
		return true
	for path in SaveSlots.paths():
		var s := SaveSystem.load_state(path)
		if s and (s.has_flag("home_done") or s.has_flag("home_finished")):
			DirAccess.make_dir_recursive_absolute(folder())
			FileAccess.open(note, FileAccess.WRITE)
			return true
	return false


## Deletes every copy. For tests and the bots.
static func forget() -> void:
	if not DirAccess.dir_exists_absolute(folder()):
		return
	for file in DirAccess.get_files_at(folder()):
		DirAccess.remove_absolute(folder().path_join(file))
	DirAccess.remove_absolute(folder())
