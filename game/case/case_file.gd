class_name CaseFile
extends RefCounted
## The detective's notebook: clues held and deductions made.

## The records a story flag shows Rook has already seen. A save from before a
## record joined the case file gets it on loading. Never a deduction: making
## the link belongs to the player.
const SEEN := [
	["missing_bill", "vet_906"], ["missing_barney", "barney_book"],
	["trust_counter", "ward_register"], ["trust_returned", "ward_register"],
	["trust_signed", "ward_register"], ["trust_signed", "kit_statement"],
	["trust_nell_page_found", "croft_daybook"],
	["knew_latch", "latch_claim"], ["knew_account", "washing_line"],
	["cost_testimony", "window_account"], ["cost_timber", "cart_318"], ["cost_timber", "ticket_318"],
	["cost_finding", "signed_finding"], ["cost_pike", "pike_statement"],
]

var clues: Array[String] = []
var deductions: Array[String] = []


func add_clue(id: String) -> bool:
	if has_clue(id) or GameData.clue(id).is_empty():
		return false
	clues.append(id)
	return true


func has_clue(id: String) -> bool:
	return clues.has(id)


## Returns the deduction id the pair unlocks, or "". Order does not matter.
## Wrong pairs, repeated clues, missing clues and finished deductions all
## return "" with no penalty and nothing recorded.
func try_deduce(a: String, b: String) -> String:
	if a == b or not has_clue(a) or not has_clue(b):
		return ""
	var id := _linked(a, b)
	return id if award(id) else ""


## True for a pair Rook has already worked out.
func connected(a: String, b: String) -> bool:
	return deductions.has(_linked(a, b))


## Records a deduction the story itself has just made. True the first time.
func award(id: String) -> bool:
	if id == "" or deductions.has(id):
		return false
	deductions.append(id)
	return true


## The deductions still to make from the clues held.
func ready() -> Array:
	return GameData.deductions().filter(func(d): return not deductions.has(d.id) \
			and pairs(d).any(func(p): return p.all(has_clue)))


## Every pair that proves a deduction. "also" lists the ones besides "clues".
static func pairs(d: Dictionary) -> Array:
	return [d.clues] + d.get("also", [])


func _linked(a: String, b: String) -> String:
	for d in GameData.deductions():
		if a != b and pairs(d).any(func(p): return p.has(a) and p.has(b)):
			return d.id
	return ""


func restore(flags: Dictionary) -> void:
	for seen in SEEN:
		if flags.has(seen[0]):
			add_clue(seen[1])


func to_dict() -> Dictionary:
	return {"clues": clues.duplicate(), "deductions": deductions.duplicate()}


static func from_dict(d: Dictionary) -> CaseFile:
	var cf := CaseFile.new()
	var held = d.get("clues")
	for c in (held if held is Array else []):
		if c is String:
			cf.add_clue(c)
	var known := GameData.deductions().map(func(x): return x.id)
	var made = d.get("deductions")
	for id in (made if made is Array else []):
		if id is String and known.has(id) and not cf.deductions.has(id):
			cf.deductions.append(id)
	return cf
