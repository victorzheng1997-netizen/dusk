class_name BattleFoley
extends Node
## Start a move at windup. Contact, misses and faints have independent tails.

const VOICES := 4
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
	"impact": preload("res://audio/battle/impact.wav"),
	"impact_strong": preload("res://audio/battle/impact_strong.wav"),
	"impact_weak": preload("res://audio/battle/impact_weak.wav"),
	"faint": preload("res://audio/battle/faint.wav"),
}

var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.volume_db = 8.0
		add_child(player)
		_players.append(player)


func play_cue(id: String) -> void:
	if not CLIPS.has(id):
		return
	for player in _players:
		if not player.playing:
			player.stream = CLIPS[id]
			player.play()
			return
