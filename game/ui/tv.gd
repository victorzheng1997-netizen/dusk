class_name Tv
extends RefCounted
## TV mode (Options, Gameplay): larger text, for playing across a room. What's
## on screen during play asks here for its sizes. Menus and books are packed
## tighter, so GrowText enlarges those only as far as each page has room.

const MORE := 3


static func on() -> bool:
	return Game.options.tv_mode


## A size in points, larger in TV mode.
static func pt(points: int) -> int:
	return points + MORE if on() else points


## Sets a one-line label's size, larger in TV mode if the words still fit.
static func fit(label: Label, points: int, width: float) -> void:
	var size := pt(points)
	label.add_theme_font_size_override("font_size", size)
	while size > points and label.get_minimum_size().x > width:
		size -= 1
		label.add_theme_font_size_override("font_size", size)
