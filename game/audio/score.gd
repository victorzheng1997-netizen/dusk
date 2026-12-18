extends Node
## Two musical layers. A map can keep its place under a battle or a short
## story cue. A scene change frees both players along with the ambience.
const TITLE := preload("res://audio/music/dusk.ogg")
const ADA := preload("res://audio/music/ada.ogg")
const WICK := preload("res://audio/music/wick.ogg")
const FAREWELL := preload("res://audio/music/farewell.ogg")
const CITY := preload("res://audio/music/city.ogg")
const HARBOUR := preload("res://audio/music/harbour.ogg")
const INQUIRY := preload("res://audio/music/inquiry.ogg")
const BATTLE := preload("res://audio/music/battle.ogg")
## Played once when a fight is settled.
const ENDINGS := {"win": preload("res://audio/music/win.ogg"), "win_big": preload("res://audio/music/win_big.ogg"),
	"friend": preload("res://audio/music/friend.ogg")}
# Recordings by other composers. See CREDITS.md.
const HOME := preload("res://audio/music/home_was_you.ogg")
const CANNERY := preload("res://audio/music/katabasis.ogg")
const OFFICE := preload("res://audio/music/moil.ogg")
const TAPROOM := preload("res://audio/music/bards_tale.ogg")

var bed := AudioStreamPlayer.new()
var fight := AudioStreamPlayer.new()
var ending := AudioStreamPlayer.new()
var in_battle := false:
	set(value):
		in_battle = value
		_settled = false
var _settled := false
var leaving := false
var _dialogue: DialogueBox
var _phrase: AudioStreamPlayer
var _current: AudioStreamOggVorbis
var _next: AudioStreamOggVorbis


## What a room plays, from the save alone, so Continue brings back the
## same piece as walking in.
static func theme(id: String, state: GameStateData) -> AudioStreamOggVorbis:
	var morning := state.has_flag("prologue_pending")
	match id:
		"cottage", "bedroom": return ADA if morning else _house(state)
		"city_flat": return ADA
		"churchyard": return TITLE if morning else FAREWELL
		"chapel", "last_bus": return FAREWELL
		"city_walk": return CITY
		"inn": return TAPROOM
		"marsh", "marsh_road", "west_road", "practice", "records": return INQUIRY
		"kennels": return ADA
		"marsh_pen", "feed_room": return WICK
		"barney_home", "kit_home": return HOME
		"cannery": return CANNERY
		"office": return OFFICE
		"laundry_row", "inn_room": return null # Let the room settle first.
		_: return HARBOUR


## Ada's house without Ada. Only the clock and Wick's paws while she looks
## for her, then the homecoming until the case takes them out to the marsh.
## Anyone who comes back after that gets Ada's own tune.
static func _house(state: GameStateData) -> AudioStreamOggVorbis:
	if state.has_flag("marsh_arrived"):
		return ADA
	return HOME if state.has_flag("homecoming") else null


func bind(room: Harbour, phrase: AudioStreamPlayer) -> void:
	_dialogue = room.dialogue
	_phrase = phrase
	for player in [bed, fight, ending]:
		player.bus = &"Music"
		add_child(player)
	_dialogue.closed.connect(_after)
	_next = theme(room.map_id, Game.state)
	if _next:
		_start(bed, _next)


## The fight is over, though Rook is still in the arena. "" is a quiet end.
func settle(piece: String) -> void:
	_settled = true
	if ENDINGS.has(piece):
		ending.stream = ENDINGS[piece]
		ending.volume_linear = 0.72
		ending.play()


func _after(label: String) -> void:
	match label:
		"d1_bottles": _next = WICK
		"d1_asleep": _next = null # Ada's kitchen returns after the time jump.
		"d4_lean": _next = ADA
		"d6_call": _next = null # Four nights later, only the telephone.
		"d6_saturday": _next = FAREWELL
		"ada_homecoming": _next = HOME


func _start(player: AudioStreamPlayer, piece: AudioStreamOggVorbis) -> void:
	if player == bed:
		_current = piece
	var loop := piece.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	player.stream = loop
	player.volume_linear = 0.0
	player.play()


func _process(delta: float) -> void:
	# The last card keeps its silence after the phrase under it runs out.
	var solo := _phrase.playing or leaving or _dialogue.ending.visible
	if ending.playing:
		# The story picks up again. Let it out from under the first lines.
		if solo or (not in_battle and _dialogue.is_open()):
			ending.volume_linear = move_toward(ending.volume_linear, 0.0, 0.24 * delta)
		if ending.volume_linear < 0.0001:
			ending.stop()
		solo = true
	if in_battle and not _settled and not fight.playing:
		_start(fight, BATTLE)
	var combat := in_battle and not solo and not _settled
	var gain := 0.0 if solo or in_battle or not _next else (0.29 if _dialogue.is_open() else 0.45)
	if _current != _next:
		gain = 0.0
	var rate := 3.0 if solo or in_battle else 0.52
	bed.volume_linear = move_toward(bed.volume_linear, gain, rate * delta)
	if bed.volume_linear < 0.0001 and not in_battle and not solo:
		if not _next:
			if bed.playing:
				bed.stop()
			_current = null
		elif not bed.playing or _current != _next:
			_start(bed, _next)
	if fight.playing:
		fight.volume_linear = move_toward(fight.volume_linear, 0.58 if combat else 0.0, 2.4 * delta)
		if not combat and fight.volume_linear < 0.0001:
			fight.stop()
