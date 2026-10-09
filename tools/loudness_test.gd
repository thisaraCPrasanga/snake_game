extends Node
## Prints how loud every music track and sound effect is (peak and RMS in dBFS) and the final level after the
## bus gains, so music and effects can be balanced by numbers instead of by ear.


func _ready() -> void:
	var start := Time.get_ticks_msec()
	while Audio._music.size() < 7 and Time.get_ticks_msec() - start < 30000:
		await get_tree().process_frame
	print("music (stored level, then level after the Music bus at the default 70% setting):")
	for key in Audio._music:
		var stats := _measure(Audio._music[key])
		print("  %-8s peak %6.1f dB   rms %6.1f dB   -> rms at speaker %6.1f dB" % [key, stats[0], stats[1], stats[1] + Audio.music_bus_gain_db(0.7)])
	var peaks: Array[float] = []
	var rmses: Array[float] = []
	for key in Audio._sfx:
		var stats := _measure(Audio._sfx[key])
		peaks.append(stats[0])
		rmses.append(stats[1])
	peaks.sort()
	rmses.sort()
	print("sound effects (%d): median peak %.1f dB, loudest peak %.1f dB, median rms %.1f dB (at the default 90%% setting: %.1f dB)" % [peaks.size(), peaks[peaks.size() / 2], peaks[-1], rmses[rmses.size() / 2], rmses[rmses.size() / 2] + linear_to_db(0.9)])
	get_tree().quit()


## Returns [peak dB, rms dB] of a 16-bit mono WAV stream.
func _measure(stream: AudioStreamWAV) -> Array[float]:
	var data := stream.data
	var count := data.size() / 2
	var peak := 0.0
	var sum := 0.0
	for i in count:
		var value := absf(data.decode_s16(i * 2) / 32768.0)
		peak = maxf(peak, value)
		sum += value * value
	var rms := sqrt(sum / maxf(1.0, float(count)))
	return [linear_to_db(maxf(peak, 0.00001)), linear_to_db(maxf(rms, 0.00001))]
