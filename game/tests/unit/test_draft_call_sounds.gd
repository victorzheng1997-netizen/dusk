extends RefCounted

const Sounds := preload("res://tools/draft/call_sounds.gd")


func test_bell_stops_shaking_between_bursts_and_before_the_next_ring():
	var bell := Sounds.ring()
	T.ok(Sounds.ringing_at(0.1))
	T.ok(not Sounds.ringing_at(0.45))
	T.ok(Sounds.ringing_at(0.7))
	T.ok(not Sounds.ringing_at(1.1))
	T.ok(bell.get_length() < Sounds.PERIOD)
	var samples := bell.data
	for start: float in Sounds.STRIKES:
		var peak := 0
		for i in range(roundi(start * bell.mix_rate), roundi((start + Sounds.BURST) * bell.mix_rate)):
			peak = maxi(peak, absi(samples.decode_s16(i * 2)))
		T.ok(peak > 1000 and peak < 32767, "each burst must sound without clipping")


func test_dinner_whistle_repeats_and_pens_last_stroke_precedes_rooks_reply():
	var whistle := Sounds.whistle()
	T.ok(whistle.data == Sounds.whistle().data)
	var script := FileAccess.get_file_as_string("res://tools/draft/draft.dlg")
	var beat := script.get_slice("@pose draft pen\n@beat ", 1).get_slice("\n", 0).to_int()
	T.ok(Sounds.pen().get_length() * 1000 <= beat)
