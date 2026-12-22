extends RefCounted
## Where the story goes next: {map, goal}, for the town map and the note on
## loading. Chapter 2 on asks the chapter scripts, which already drive the case
## file. Chapter 1 has its own list here.

const Notes := preload("res://case/profiles.gd")
const Three := preload("res://world/chapter_three.gd")
const Five := preload("res://world/chapter_five.gd")

## [what shows the step is behind Rook, map, what to do], in story order. The
## first list is written like "when" in profiles.json: any one rule will do. The
## extra rules let through saves that took another way round.
const FIRST := [
	[["service_done", "intro_done"], "chapel", "They're waiting for us in the chapel. The path's to the right of the bus stop."],
	[["farewell", "intro_done"], "churchyard", "Say goodbye at Ada's grave, east of the chapel. Look for the candles."],
	[["intro_done"], "harbour", "Go through the two lamps and down the hill to the quay."],
	[["lad_gone", "gate_open"], "harbour", "Talk to the lad blocking the landing steps on the quay."],
	[["gull_befriended", "gate_open"], "harbour", "Get Gull to trust us. The upturned boat's by the landing steps."],
	[["quay_steps_searched", "gate_open"], "harbour", "Follow Gull to the landing steps."],
	[["clue:new_boards", "ada_key", "homecoming", "gate_open"], "harbour", "Walk out to the end of the pier."],
	[["ded_sabotage", "ada_key", "homecoming", "gate_open"], "harbour", "Look through the case file. Two of those records go together."],
	[["ada_key", "homecoming", "gate_open"], "harbour", "Talk to Kit by the corner of Ada's cottage."],
	[["homecoming", "gate_open"], "cottage", "Go into Ada's cottage, east of the steps on the quay."],
	[["clue:ada_note", "gate_open"], "cottage", "Look through Ada's desk in the kitchen."],
	[["marsh_arrived", "gate_open"], "marsh", "Take the east road off the quay to the salt marsh."],
	[["gate_open"], "marsh", "Follow the lamps to the gate across the marsh. Somebody's on watch there."],
	[["clue:early_report"], "cannery", "Cross the boards past the tide gauge. Pike's in the cannery yard."],
	[["ring_won"], "cannery", "Get past the old seal on the office steps."],
	[["clue:ledger"], "office", "Look at the ledger on the desk in the office."],
	[["ded_payoff"], "office", "Look through the case file. The ledger goes with something we've already got."],
	[["chapter1_complete"], "office", "Go back to the ledger in the office."],
	[["fund_request"], "office", "Go back to the ledger in the office to start Chapter 2."],
]
## Chapter 5's leads, which can be followed in any order.
const LEADS := ["tug_done", "trust_nell_done", "trust_bill_done", "trust_cards_done"]


## The next stop, or nothing in the prologue and once the story is over.
static func of(s: GameStateData) -> Dictionary:
	if s.has_flag("prologue_pending"):
		return {}
	# The case file leaves Rook's open question up here, so only this list says it.
	if s.has_flag("chapter_four_done") and not s.has_flag("trust_callback"):
		return {"map": "fire_flat", "goal": "Check the notebook by the window to start Chapter 5."}
	if s.has_flag("chapter_two_done"):
		return Three.destination(s)
	if s.has_flag("fund_request"):
		return ChapterTwo.step(s)
	for row in FIRST:
		# Saves from before the funeral was added start on the quay.
		if row[1] in ["chapel", "churchyard"] and not s.has_flag("funeral_pending"):
			continue
		if not Notes.known(row[0], s):
			return {"map": row[1], "goal": row[2]}
	return {}


## Everywhere the story can go next, of(s) first. More than one in Chapter 5.
static func stops(s: GameStateData) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var next := of(s)
	if next.is_empty():
		return found
	found.append(next)
	if not s.has_flag("trust_signed") or s.has_flag("chapter_five_done"):
		return found
	for lead in LEADS:
		if s.has_flag(lead):
			continue
		# Ask again as if this were the only lead left.
		var alone := GameStateData.new()
		alone.flags = s.flags.duplicate()
		alone.map = s.map
		for other in LEADS:
			if other != lead:
				alone.set_flag(other)
		var stop := Five.destination(alone)
		if not stop.is_empty() and not found.any(func(f): return f.goal == stop.goal):
			found.append(stop)
	return found


## The last thing that happened, in Rook's words, or "".
static func last(s: GameStateData) -> String:
	var said := ""
	if not s.has_flag("prologue_pending"):
		for beat in GameData.recap():
			if Notes.known(beat.when, s):
				said = beat.text
	return said
