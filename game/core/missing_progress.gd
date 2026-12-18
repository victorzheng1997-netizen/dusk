extends RefCounted
## Chapter 3, The Missing: where the story has got to, from the morning after
## Chapter 2 through the last evening at the cottage. Pure state over saved flags. No
## text, scenes or clues. Each step sets one flag, never clears one and does
## nothing the second time, so replays, reloads and repeat presses are safe.
##
## Chapter 2's flags are history. Read them, never change them.

## Chapter 2 flags this chapter reads.
const CHAPTER_TWO_DONE := "chapter_two_done"
const EARLY_FEED := "early_feed"
const FIRST_ORDER := "first_order"
const LINEN_SPACE := "linen_space"
const MUM_VISIT := "mum_visit"
const WALKED_KIT := "walked_kit"
const KIT_PRIVATE_NOTE := "kit_private_note"
const KIT_LIMIT_KEPT := "kit_limit_kept"
const SPOKE_GRACE := "spoke_grace"
const GRACE_CALLED := "grace_called"
const GRACE_PENDING := "grace_pending"
const MARSH_STAR := "marsh_star"
const STAYED_AT_STAR := "stayed_at_star"
const SHARED_LUNCH := "shared_lunch"

## Flags this chapter adds, in story order.
const STARTED := "missing_started"
const MORNING_DONE := "missing_morning_done"
const FETCHING := "missing_fetching"  # Rook offered to collect the feed.
const LETTER_READ := "missing_letter_read"
const GRACE_RANG := "missing_grace_rang"
const OFFICE_DONE := "missing_office"
const COLLAR_CHECKED := "missing_collar"
const BILL_DATED := "missing_bill"
const TRANSFERS_REQUESTED := "missing_transfers"
const PRACTICE_DONE := "missing_practice_done"
const HEM_OPEN := "missing_hem_open"
const HEM_LIT := "missing_hem_lit"  # Held up to the window, not snipped.
const IDENTIFIED := "missing_barney"
const TRUST_DONE := "missing_trust_done"
## Kit tells Rook about the pier for the first time, on the route where Rook
## agreed to wait. Chapter 2's kit_private_note stays as it was.
const PRIVATE_ACCOUNT := "missing_private_account"
const RUG_DONE := "missing_rug"
const HOMES := "missing_homes"  # Kit copied Ada's list of short notice homes.
const VISIT_DONE := "missing_visit_done"
const STITCHES := "missing_stitches"  # Grace signs for her stitching; tells Rook about Sam.
const POSTER := "missing_poster"  # The first poster from the records window.
const ALIGNED := "missing_aligned"
const ACROSS := "missing_across"
const SOLVED := "missing_solved"
const DONE := "chapter_three_done"

## The three routes still legible on the search list, each traced once:
## cannery steps to the footbridge, tide gauge to the footbridge, lane west
## to the mill. Flags are "missing_trace_" plus the id.
const ROUTES := ["steps", "gauge", "mill"]

## The old dog's kennel mark on the vet's card and in Ada's breeding book.
const BARNEY := "K03"
const HEM_METHODS := ["snip", "light"]

## The voluntary spar never gates the walk home.
const STEPS := ["morning", "letter", "ring_grace", "office", "practice", "depart", "cupboard",
	"trust", "visit", "fridge", "leave", "grace", "records", "gauge", "homeward", "done"]
## Inside the "gauge" step, in order.
const GAUGE_STAGES := ["align", "trace", "bridge", "deduce"]
## Practice tasks. Collar and bill in either order, the request after the bill.
const PRACTICE_TASKS := ["collar", "bill", "transfers"]
const _TASK_FLAGS := {"collar": COLLAR_CHECKED, "bill": BILL_DATED, "transfers": TRANSFERS_REQUESTED}


## The chapter opens once Chapter 2 has ended.
static func active(s: GameStateData) -> bool:
	return s.has_flag(CHAPTER_TWO_DONE)


## The promise Rook made Kit: "feed", "order", "shelves", or "" for a save
## from before the choice, which goes straight to the letter.
static func morning_job(s: GameStateData) -> String:
	if s.has_flag(EARLY_FEED):
		return "feed"
	if s.has_flag(FIRST_ORDER):
		return "order"
	if s.has_flag(LINEN_SPACE):
		return "shelves"
	return ""


## How last night ended: "mum" (Kit's, then the gate), "gate" or "home".
static func last_night(s: GameStateData) -> String:
	if s.has_flag(MUM_VISIT):
		return "mum"
	return "gate" if s.has_flag(WALKED_KIT) else "home"


## What Rook knows about the pier: "told" (Kit's private account), "wait"
## (Rook agreed to wait) or "far".
static func kit_trust(s: GameStateData) -> String:
	if s.has_flag(KIT_PRIVATE_NOTE):
		return "told"
	return "wait" if s.has_flag(KIT_LIMIT_KEPT) else "far"


## Grace: "called" (waiting outside at opening), "pending" (Rook owes her a
## call before leaving home) or "none" (no funeral talk). A save that heard
## her request but never reached the choice counts as pending.
static func grace_route(s: GameStateData) -> String:
	if s.has_flag(GRACE_CALLED):
		return "called"
	if s.has_flag(GRACE_PENDING) or s.has_flag(SPOKE_GRACE):
		return "pending"
	return "none"


## Only the agreed meeting puts Grace outside the practice.
static func grace_outside(s: GameStateData) -> bool:
	return grace_route(s) == "called"


## The tide gauge: "crab" (stayed with Wick), "seen" (found the star) or "new".
static func star(s: GameStateData) -> String:
	if s.has_flag(STAYED_AT_STAR):
		return "crab"
	return "seen" if s.has_flag(MARSH_STAR) else "new"


## Everything Chapter 2 hands over, in one place for scene setup.
static func history(s: GameStateData) -> Dictionary:
	return {
		"morning": morning_job(s),
		"last_night": last_night(s),
		"kit": kit_trust(s),
		"grace": grace_route(s),
		"star": star(s),
		"lunch": s.has_flag(SHARED_LUNCH),
	}


## The step waiting on the player, from STEPS, or "" outside the chapter.
static func step(s: GameStateData) -> String:
	if not active(s):
		return ""
	if morning_job(s) != "" and not s.has_flag(MORNING_DONE):
		return "morning"
	if not s.has_flag(LETTER_READ):
		return "letter"
	if grace_route(s) == "pending" and not s.has_flag(GRACE_RANG):
		return "ring_grace"
	if not s.has_flag(OFFICE_DONE):
		return "office"
	if not practice_left(s).is_empty():
		return "practice"
	if not s.has_flag(PRACTICE_DONE):
		return "depart"
	if not s.has_flag(IDENTIFIED):
		return "cupboard"
	for pair in [[TRUST_DONE, "trust"], [RUG_DONE, "visit"], [HOMES, "fridge"], [VISIT_DONE, "leave"],
			[STITCHES, "grace"], [POSTER, "records"], [SOLVED, "gauge"]]:
		if not s.has_flag(pair[0]):
			return pair[1]
	return "done" if s.has_flag(DONE) else "homeward"


## True once `name` from STEPS is behind the player.
static func passed(s: GameStateData, name: String) -> bool:
	var at := STEPS.find(step(s))
	var i := STEPS.find(name)
	return at >= 0 and i >= 0 and at > i


## Marks the chapter under way. True the first time.
static func start(s: GameStateData) -> bool:
	return _mark(s, STARTED, active(s))


## The morning job is done. On the order route, `choice` "fetch" means Rook
## will collect the feed; a repeat keeps the first answer.
static func finish_morning(s: GameStateData, choice := "") -> bool:
	if step(s) != "morning":
		return false
	if morning_job(s) == "order" and choice == "fetch":
		s.set_flag(FETCHING)
	return _mark(s, MORNING_DONE, true)


static func read_letter(s: GameStateData) -> bool:
	return _mark(s, LETTER_READ, step(s) == "letter")


## The deferred call to Grace, made before leaving home.
static func ring_grace(s: GameStateData) -> bool:
	return _mark(s, GRACE_RANG, step(s) == "ring_grace")


## Kit's message for the driver at the kennel office, then off to the practice.
static func finish_office(s: GameStateData) -> bool:
	return _mark(s, OFFICE_DONE, step(s) == "office")


## Practice tasks still to do, in PRACTICE_TASKS order. Empty when all done.
static func practice_left(s: GameStateData) -> Array:
	return PRACTICE_TASKS.filter(func(t): return not s.has_flag(_TASK_FLAGS[t]))


## Whether `task` can be done now: at the practice, not done, and for
## "transfers" only once the bill is dated.
static func can_do(s: GameStateData, task: String) -> bool:
	if step(s) != "practice" or not task in practice_left(s):
		return false
	return task != "transfers" or s.has_flag(BILL_DATED)


## Does a practice task. True the first time. Rook can leave and come back
## between tasks; done ones stay done.
static func do_task(s: GameStateData, task: String) -> bool:
	return _mark(s, _TASK_FLAGS.get(task, ""), can_do(s, task))


static func can_depart(s: GameStateData) -> bool:
	return step(s) == "depart"


## Leaves the practice for the kennels, once every task is done.
static func depart(s: GameStateData) -> bool:
	return _mark(s, PRACTICE_DONE, can_depart(s))


## Opens Ada's coat hem at the kennels, by "snip" (one long stitch) or "light"
## (held to the window). True the first time; the first method is kept.
static func open_hem(s: GameStateData, method: String) -> bool:
	if not method in HEM_METHODS or not _mark(s, HEM_OPEN, step(s) == "cupboard"):
		return false
	if method == "light":
		s.set_flag(HEM_LIT)
	return true


## "snip", "light", or "" while the hem is shut.
static func hem_method(s: GameStateData) -> String:
	if not s.has_flag(HEM_OPEN):
		return ""
	return "light" if s.has_flag(HEM_LIT) else "snip"


## Looks a kennel mark up in Ada's books once the scrap is out. Only K03 names
## Barney; any other mark, such as the Friday pup K72, changes nothing.
static func identify(s: GameStateData, code: String) -> bool:
	var ready := step(s) == "cupboard" and s.has_flag(HEM_OPEN)
	return _mark(s, IDENTIFIED, ready and code.strip_edges().to_upper() == BARNEY)


## Behind the office door. On the "wait" route Kit gives her account now and
## PRIVATE_ACCOUNT is recorded; "told" already has it and "far" keeps her limit.
static func finish_trust(s: GameStateData) -> bool:
	if not _mark(s, TRUST_DONE, step(s) == "trust"):
		return false
	if kit_trust(s) == "wait":
		s.set_flag(PRIVATE_ACCOUNT)
	return true


## Whether Rook has heard Kit's account of the pier, in Chapter 2 or here.
static func pier_known(s: GameStateData) -> bool:
	return s.has_flag(KIT_PRIVATE_NOTE) or s.has_flag(PRIVATE_ACCOUNT)


## The rug routine at Barney's new home, whether Rook asked or waited by the door.
static func finish_rug(s: GameStateData) -> bool:
	return _mark(s, RUG_DONE, step(s) == "visit")


## Kit copies the list on the carer's fridge.
static func copy_list(s: GameStateData) -> bool:
	return _mark(s, HOMES, step(s) == "fridge")


## Out of the gate and back towards the kennels.
static func finish_visit(s: GameStateData) -> bool:
	return _mark(s, VISIT_DONE, step(s) == "leave")


## Grace reads the two rows of stitches, signs her entry and tells Rook she
## asked Sam about Nell's hair.
static func finish_grace(s: GameStateData) -> bool:
	return _mark(s, STITCHES, step(s) == "grace")


## Sam hands Grace the first poster at the records window.
static func finish_records(s: GameStateData) -> bool:
	return _mark(s, POSTER, step(s) == "records")


## Where the search is at the tide gauge, from GAUGE_STAGES, or "" outside it.
static func gauge_stage(s: GameStateData) -> String:
	if step(s) != "gauge":
		return ""
	if not s.has_flag(ALIGNED):
		return "align"
	if not traces_left(s).is_empty():
		return "trace"
	return "bridge" if not s.has_flag(ACROSS) else "deduce"


## The star marks where Grace stood. A wrong answer is the scene's retry.
static func align(s: GameStateData) -> bool:
	return _mark(s, ALIGNED, gauge_stage(s) == "align")


## Routes still to trace, in ROUTES order.
static func traces_left(s: GameStateData) -> Array:
	return ROUTES.filter(func(r): return not s.has_flag("missing_trace_" + r))


## Traces one route, in any order, once the map is the right way up.
static func trace(s: GameStateData, route: String) -> bool:
	var ok := gauge_stage(s) == "trace" and route in traces_left(s)
	return _mark(s, "missing_trace_" + route, ok)


## The first teams missed the stretch past the footbridge.
static func cross_bridge(s: GameStateData) -> bool:
	return _mark(s, ACROSS, gauge_stage(s) == "bridge")


## None of the three routes took a team inside the cannery.
static func solve(s: GameStateData) -> bool:
	return _mark(s, SOLVED, gauge_stage(s) == "deduce")


static func finish(s: GameStateData) -> bool:
	return _mark(s, DONE, step(s) == "homeward")


static func _mark(s: GameStateData, flag: String, allowed: bool) -> bool:
	if not allowed or flag == "" or s.has_flag(flag):
		return false
	s.set_flag(flag)
	return true
