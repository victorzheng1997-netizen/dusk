class_name DialogueLayout
extends RefCounted
## Where each part of a conversation sits on the 640 x 360 UI grid.
## There is no box. The foot of the screen darkens behind the words.

const SHADE := Rect2(0, 224, 640, 136)
## Names and words stay below this line. Keep people's feet above it.
const TOP := 262.0
## Menus end here, clear of the portraits and the name.
const MENU_BOTTOM := 242.0
const PORTRAIT := Vector2(104, 104)


## portraits: whether this line shows any, which narrows the words.
static func speech(portraits: bool) -> Dictionary:
	var words := Rect2(126, 284, 388, 72) if portraits else Rect2(70, 284, 500, 72)
	return {"text": words, "name": Rect2(words.position.x, TOP, words.size.x, 22),
		"marker": Vector2(words.end.x + 8, 341)}


static func narration() -> Dictionary:
	return {"text": Rect2(70, 296, 500, 50), "name": Rect2(), "marker": Vector2(578, 341)}


static func portrait(left: bool) -> Rect2:
	return Rect2(Vector2(8 if left else 528, 248), PORTRAIT)


## Put the menu on whichever side hides less of the people in the scene.
static func menu(size: Vector2, people: Array) -> Vector2:
	var right := Rect2(Vector2(632 - size.x, MENU_BOTTOM - size.y), size)
	var left := Rect2(Vector2(8, right.position.y), size)
	var hidden := func(area: Rect2) -> float:
		var sum := 0.0
		for who: Rect2 in people:
			sum += area.intersection(who).get_area()
		return sum
	return left.position if hidden.call(left) < hidden.call(right) else right.position
