class_name Synth
extends RefCounted
## Tiny offline synthesizer used to generate all sound effects and music loops.

enum Wave { SINE, SQUARE, SAW, NOISE, TRIANGLE }

var rate: int
var data := PackedFloat32Array()


func _init(sample_rate: int, seconds: float) -> void:
	rate = sample_rate
	data.resize(int(seconds * sample_rate))


static func midi_to_freq(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


func tone(start: float, duration: float, f_start: float, f_end: float, wave: int, volume: float, attack := 0.004, decay_power := 1.5) -> void:
	var first := int(start * rate)
	var count := int(duration * rate)
	var size := data.size()
	var attack_samples := maxf(1.0, attack * rate)
	var phase := 0.0
	for i in count:
		var index := first + i
		if index >= size:
			break
		var t := float(i) / count
		phase += lerpf(f_start, f_end, t) / rate
		phase -= floorf(phase)
		var sample: float
		match wave:
			Wave.SINE: sample = sin(phase * TAU)
			Wave.SQUARE: sample = 1.0 if phase < 0.5 else -1.0
			Wave.SAW: sample = phase * 2.0 - 1.0
			Wave.TRIANGLE: sample = absf(phase * 4.0 - 2.0) - 1.0
			_: sample = randf() * 2.0 - 1.0
		var envelope := minf(1.0, i / attack_samples) * pow(1.0 - t, decay_power)
		data[index] += sample * envelope * volume


## Makes the sound as loud as `target_rms_db` (average level) without clipping: it raises the level, then gently
## squashes the loudest peaks (drum hits) and repeats a few times. Used so every music track is equally loud.
func normalize(target_rms_db: float, ceiling: float = 0.9) -> void:
	if data.is_empty():
		return
	var wanted := db_to_linear(target_rms_db)
	for _pass in 4:
		var sum := 0.0
		for sample in data:
			sum += sample * sample
		var rms := sqrt(sum / data.size())
		if rms < 0.00001:
			return
		var gain := wanted / rms
		for i in data.size():
			data[i] = ceiling * tanh(data[i] * gain / ceiling)


func to_wav(loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = data.size()
	return stream
