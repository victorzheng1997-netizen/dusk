class_name DialogueLayout
extends RefCounted
## Where each part of a conversation sits on the 640 x 360 UI grid.
## There is no box. The foot of the screen darkens, and the people talking
## rise out of the bottom corners with the words beside them.

const SHADE := Rect2(0, 180, 640, 180)
## Names and words stay below this line, unless choices push them up.
## Keep people's feet above it.
const TOP := 262.0
## Nothing is written below this line.
const FLOOR := 352.0
const COLUMN := 318.0
const SPEAKING := 204.0
const LISTENING := 156.0
const RULE := 190.0


## left: whether the speaker stands on the left. The words start beside them.
static func speech(left: bool, portraits := true) -> Dictionary:
	var x := (182.0 if left else 128.0) if portraits else 150.0
	return {"name": Rect2(x, TOP - 4, COLUMN, 18), "text": Rect2(x, TOP + 23, COLUMN, 66)}


static func narration() -> Dictionary:
	return {"name": Rect2(), "text": Rect2(150, 288, 366, 64)}


## A portrait bleeds off its corner. The speaker stands closer.
static func portrait(left: bool, speaking: bool) -> Rect2:
	var size := SPEAKING if speaking else LISTENING
	var outside := 14.0 if speaking else 22.0
	return Rect2(-outside if left else 640.0 - size + outside, 361.0 - size, size, size)


## How far the words move up so the choices fit under them.
static func lift(words_end: float, choices: float) -> float:
	return maxf(0.0, ceilf(words_end + choices - FLOOR))
