class_name BattleFoley
extends Node
## Start a move at windup. Contact, misses and faints have independent tails.

const VOICES := 6
const CLIPS := {
	"ember_flick": preload("res://audio/battle/ember_flick.wav"),
	"lunge": preload("res://audio/battle/lunge.wav"),
	"low_growl": preload("res://audio/battle/low_growl.wav"),
	"hold_fast": preload("res://audio/battle/hold_fast.wav"),
	"pinch": preload("res://audio/battle/pinch.wav"),
	"brine_spray": preload("res://audio/battle/brine_spray.wav"),
	"shell_up": preload("res://audio/battle/shell_up.wav"),
	"peck": preload("res://audio/battle/peck.wav"),
	"gust": preload("res://audio/battle/gust.wav"),
	"mourning_cry": preload("res://audio/battle/mourning_cry.wav"),
	"banked_coal": preload("res://audio/battle/banked_coal.wav"),
	"kiln_heave": preload("res://audio/battle/kiln_heave.wav"),
	"marsh_snare": preload("res://audio/battle/marsh_snare.wav"),
	"undertow": preload("res://audio/battle/undertow.wav"),
	"bramble_rush": preload("res://audio/battle/bramble_rush.wav"),
	"slate_charge": preload("res://audio/battle/slate_charge.wav"),
	"black_flame": preload("res://audio/battle/black_flame.wav"),
	"squall": preload("res://audio/battle/squall.wav"),
	"climb": preload("res://audio/battle/climb.wav"),
	"dive": preload("res://audio/battle/dive.wav"),
	"deep_breath": preload("res://audio/battle/deep_breath.wav"),
	"toll": preload("res://audio/battle/toll.wav"),
	"shelter": preload("res://audio/battle/shelter.wav"),
	"thick_fog": preload("res://audio/battle/thick_fog.wav"),
	# Reuse the closest recorded cues until the early roster has final art.
	"springheel": preload("res://audio/battle/peck.wav"),
	"echo_chamber": preload("res://audio/battle/mourning_cry.wav"),
	"thornbound": preload("res://audio/battle/bramble_rush.wav"),
	"cinder_scatter": preload("res://audio/battle/ember_flick.wav"),
	"smouldercoat": preload("res://audio/battle/shell_up.wav"),
	"scalding_jet": preload("res://audio/battle/brine_spray.wav"),
	"tailwind": preload("res://audio/battle/gust.wav"),
	"behind_me": preload("res://audio/battle/hold_fast.wav"),
	"swoop": preload("res://audio/battle/dive.wav"),
	"kindle": preload("res://audio/battle/banked_coal.wav"),
	"pry": preload("res://audio/battle/pinch.wav"),
	"downdraft": preload("res://audio/battle/gust.wav"),
	"drowse": preload("res://audio/battle/thick_fog.wav"),
	"stamp_twice": preload("res://audio/foley/stamp.wav"),
	"rime_shove": preload("res://audio/battle/kiln_heave.wav"),
	"rime_swell": preload("res://audio/battle/thick_fog.wav"),
	"breaker_wall": preload("res://audio/battle/slate_charge.wav"),
	"snatch": preload("res://audio/battle/pinch.wav"),
	"scatterseed": preload("res://audio/battle/marsh_snare.wav"),
	"impact": preload("res://audio/battle/impact.wav"),
	"impact_strong": preload("res://audio/battle/impact_strong.wav"),
	"impact_weak": preload("res://audio/battle/impact_weak.wav"),
	"faint": preload("res://audio/battle/faint.wav"),
	# What each creature sounds like (docs/audio/calls.md).
	"call_wick": preload("res://audio/calls/wick.wav"),
	"call_tinclaw": preload("res://audio/calls/tinclaw.wav"),
	"call_drownbell": preload("res://audio/calls/drownbell.wav"),
	"call_haarmoth": preload("res://audio/calls/haarmoth.wav"),
	"call_gull": preload("res://audio/calls/gull.wav"),
	"call_kilnback": preload("res://audio/calls/kilnback.wav"),
	"call_fenlure": preload("res://audio/calls/fenlure.wav"),
	"call_cairnram": preload("res://audio/calls/cairnram.wav"),
	"call_thistlehop": preload("res://audio/calls/thistlehop.wav"),
	"call_bellfry": preload("res://audio/calls/bellfry.wav"),
	"call_rivetusk": preload("res://audio/calls/rivetusk.wav"),
	"call_briarhound": preload("res://audio/calls/briarhound.wav"),
	"call_sootmouse": preload("res://audio/calls/sootmouse.wav"),
	"call_cindermoor": preload("res://audio/calls/cindermoor.wav"),
	"call_steamussel": preload("res://audio/calls/steamussel.wav"),
	"call_reedveil": preload("res://audio/calls/reedveil.wav"),
	"call_roseshore": preload("res://audio/calls/roseshore.wav"),
	"call_maplebur": preload("res://audio/calls/maplebur.wav"),
	"call_breakwater": preload("res://audio/calls/breakwater.wav"),
}

## Hits and faints land on top of a move and always play to the end.
const CONTACT := ["impact", "impact_strong", "impact_weak", "faint"]
const LEVEL := 8.0
## How long a move's tail takes to clear when a faster fight moves on, in
## real seconds. Sounds keep their pitch at any speed, so their tails don't fit.
const CLEAR := 0.1

var _players: Array[AudioStreamPlayer] = []
var _cue := {}
var _clearing := {}


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.volume_db = LEVEL
		add_child(player)
		_players.append(player)


## Short material accents sit below the main hit. At high speed leave
## the limited voices free for the next attack and the damage cue.
func accent(move: String) -> void:
	if Engine.time_scale > 1.0:
		return
	var key: String = {
		"breaker_wall": "pinch", "rime_shove": "shell_up", "slate_charge": "kiln_heave",
		"kindle": "ember_flick", "black_flame": "low_growl", "toll": "brine_spray",
		"undertow": "deep_breath", "squall": "gust", "thornbound": "bramble_rush",
		"dive": "shell_up", "swoop": "peck", "pry": "shell_up",
	}.get(move, "")
	if key != "":
		play_cue(key, -12.0, 0.82)


func play_cue(id: String, gain := 0.0, pitch := 1.0) -> void:
	if not CLIPS.has(id):
		return
	# Above normal speed the next move starts before the last one's tail ends.
	if Engine.time_scale > 1.0 and not id in CONTACT:
		for player in _players:
			if player.playing and not _cue.get(player, "") in CONTACT:
				_clearing[player] = true
	var player := _free_player()
	_clearing.erase(player)
	player.volume_db = LEVEL + gain
	player.pitch_scale = pitch
	player.stream = CLIPS[id]
	_cue[player] = id
	player.play()


## A silent player, or else the one furthest into its sound. Nothing is dropped.
func _free_player() -> AudioStreamPlayer:
	var oldest := _players[0]
	for player in _players:
		if not player.playing:
			return player
		if player.get_playback_position() > oldest.get_playback_position():
			oldest = player
	return oldest


func _process(delta: float) -> void:
	# Fade in real time. The fight's clock runs faster than the sounds.
	var step := 60.0 / CLEAR * delta / maxf(Engine.time_scale, 0.0001)
	for player: AudioStreamPlayer in _clearing.keys():
		player.volume_db -= step
		if player.volume_db <= LEVEL - 60.0 or not player.playing:
			player.stop()
			player.volume_db = LEVEL
			_clearing.erase(player)
