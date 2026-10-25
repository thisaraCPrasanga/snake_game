extends Node


func _ready() -> void:
	var start := Time.get_ticks_msec()
	while not Audio.is_ready() and Time.get_ticks_msec() - start < 60000:  # sounds are made on worker threads after start
		await get_tree().process_frame
	print("music tracks ready: ", Audio._music.keys(), " after ", Time.get_ticks_msec() - start, " ms")
	print("sfx count: ", Audio._sfx.size())
	for key in Audio._music:
		var stream: AudioStreamWAV = Audio._music[key]
		print("  ", key, ": ", stream.data.size() / 1024, " KB, length ", stream.get_length(), " s")
	var total := 0
	for key in Audio._sfx:
		total += (Audio._sfx[key] as AudioStreamWAV).data.size()
	print("sfx total KB: ", total / 1024)
	print("AUDIO OK" if Audio.is_ready() and Audio._music.size() >= 7 and Audio._sfx.size() >= 23 else "AUDIO FAIL")
	get_tree().quit()
