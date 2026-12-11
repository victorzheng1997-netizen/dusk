class_name TypeChart
extends RefCounted
## Dusk's six-type chart. Anything not listed is x1.

const TYPES := ["Tide", "Ember", "Stone", "Gale", "Wild", "Gloom"]

const STRONG := {
	"Tide": ["Ember", "Stone"],
	"Ember": ["Wild", "Gloom"],
	"Stone": ["Ember", "Gale"],
	"Gale": ["Wild", "Gloom"],
	"Wild": ["Tide", "Stone"],
	"Gloom": ["Gloom", "Gale"],
}

const WEAK := {
	"Tide": ["Tide", "Wild"],
	"Ember": ["Tide", "Stone", "Ember"],
	"Stone": ["Wild"],
	"Gale": ["Stone"],
	"Wild": ["Ember", "Gale"],
	"Gloom": ["Ember"],
}


static func multiplier(atk: String, def: String) -> float:
	if STRONG.get(atk, []).has(def):
		return 2.0
	if WEAK.get(atk, []).has(def):
		return 0.5
	return 1.0


## Product across all of the defender's types (one or two).
static func multiplier_vs(atk: String, def_types: Array) -> float:
	var m := 1.0
	for t in def_types:
		m *= multiplier(atk, t)
	return m
