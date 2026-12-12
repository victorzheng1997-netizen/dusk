class_name CaseFile
extends RefCounted
## The detective's notebook: clues held and deductions made.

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
	for d in GameData.deductions():
		var pair: Array = d.get("clues", [])
		if pair.size() == 2 and pair.has(a) and pair.has(b):
			if deductions.has(d.id):
				return ""
			deductions.append(d.id)
			return d.id
	return ""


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
