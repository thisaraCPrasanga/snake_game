extends Node
## Plays procedurally generated sound effects and music loops (no external assets).

const SFX_RATE := 22050
const MUSIC_RATE := 11025
## How much quieter the Music bus is than the SFX bus at the same slider value.
const MUSIC_BUS_SCALE := 0.8
## Every music track is normalised to this average level, so the menu tune is as loud as the game tunes.
const MUSIC_TARGET_RMS_DB := -18.0
const VOICES := 10

var _sfx: Dictionary = {}
var _music: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music_player: AudioStreamPlayer
var _wanted_music: StringName = &""
var _music_bus := -1
var _sfx_bus := -1
var _thread_task := -1
var _music_mutex := Mutex.new()
var _music_pending: Dictionary = {}
## Sound effects are synthesised on a worker thread (about 3 s of work on a slow phone) and handed over one by one.
var _sfx_task := -1
var _sfx_mutex := Mutex.new()
var _sfx_pending: Dictionary = {}
var _sfx_finished := false
var _sfx_ready := false


## Both generators start here, the moment the autoload object exists: the main thread then keeps loading scripts and
## building the menu while the sounds are made on other cores. Until a sound is ready, play() simply stays silent.
func _init() -> void:
	StartupTrace.mark("Audio._init")
	_sfx_task = WorkerThreadPool.add_task(_build_sfx_async, false, "Generate sound effects")
	_thread_task = WorkerThreadPool.add_task(_build_music_async, false, "Generate music")


func _ready() -> void:
	StartupTrace.mark("Audio._ready begin")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_bus = _ensure_bus("Music")
	_sfx_bus = _ensure_bus("SFX")
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)
	apply_settings()
	StartupTrace.mark("Audio._ready end (sounds are being made on worker threads)")


func _process(_delta: float) -> void:
	var arrived := false
	_music_mutex.lock()
	for key: StringName in _music_pending:
		_music[key] = _music_pending[key]
		arrived = true
	_music_pending.clear()
	_music_mutex.unlock()
	_sfx_mutex.lock()
	for key: StringName in _sfx_pending:
		_sfx[key] = _sfx_pending[key]
	_sfx_pending.clear()
	var finished := _sfx_finished
	_sfx_mutex.unlock()
	if finished and not _sfx_ready:
		_sfx_ready = true
		StartupTrace.mark("Audio: every sound effect is ready (%d)" % _sfx.size())
	if arrived and _wanted_music != &"" and not _music_player.playing:
		play_music(_wanted_music)


## True once every sound effect and music track has been made (they are built in the background after start).
func is_ready() -> bool:
	return _sfx_ready and _music.size() >= 7


func _exit_tree() -> void:
	if _thread_task != -1:
		WorkerThreadPool.wait_for_task_completion(_thread_task)
		_thread_task = -1
	if _sfx_task != -1:
		WorkerThreadPool.wait_for_task_completion(_sfx_task)
		_sfx_task = -1


## The Music bus level for a music slider value (0..1). Music sits under the effects, so it is scaled down a little.
func music_bus_gain_db(setting: float) -> float:
	return linear_to_db(maxf(0.0001, setting * MUSIC_BUS_SCALE))


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(_music_bus, music_bus_gain_db(float(Save.settings["music"])))
	AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(0.0001, float(Save.settings["sfx"]))))
	AudioServer.set_bus_mute(_music_bus, float(Save.settings["music"]) <= 0.001)
	AudioServer.set_bus_mute(_sfx_bus, float(Save.settings["sfx"]) <= 0.001)


func play(sfx_name: StringName, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(sfx_name)
	if stream == null:
		return
	var player := _players[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func play_music(track: StringName) -> void:
	_wanted_music = track
	if track == &"":
		_music_player.stop()
		return
	var stream: AudioStream = _music.get(track)
	if stream == null:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.pitch_scale = 1.0
	_music_player.play()


func set_music_intensity(amount: float) -> void:
	_music_player.pitch_scale = 1.0 + clampf(amount, 0.0, 1.0) * 0.12


func _ensure_bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
	return index


# --- Sound effects -----------------------------------------------------------

func _build_sfx_async() -> void:
	var W := Synth.Wave
	var s: Synth
	s = Synth.new(SFX_RATE, 0.14)
	s.tone(0.0, 0.09, 520, 1100, W.SINE, 0.42, 0.003, 1.2)
	s.tone(0.02, 0.07, 1040, 1560, W.SINE, 0.16, 0.003, 1.4)
	_publish_sfx(&"click", s.to_wav())

	s = Synth.new(SFX_RATE, 0.15)
	s.tone(0.0, 0.1, 500, 300, W.SQUARE, 0.2)
	_publish_sfx(&"back", s.to_wav())

	s = Synth.new(SFX_RATE, 0.3)
	s.tone(0.0, 0.18, 330, 760, W.SINE, 0.45, 0.004, 1.0)
	s.tone(0.1, 0.16, 640, 980, W.TRIANGLE, 0.3, 0.004, 1.2)
	_publish_sfx(&"boop", s.to_wav())

	s = Synth.new(SFX_RATE, 0.35)
	for i in 4:
		s.tone(i * 0.06, 0.1, Synth.midi_to_freq(79 + (i % 2) * 5), Synth.midi_to_freq(81 + (i % 2) * 5), W.SINE, 0.3, 0.003, 1.2)
	_publish_sfx(&"giggle", s.to_wav())

	s = Synth.new(SFX_RATE, 0.25)
	s.tone(0.0, 0.2, 440, 440, W.SQUARE, 0.25)
	_publish_sfx(&"count", s.to_wav())

	s = Synth.new(SFX_RATE, 0.4)
	s.tone(0.0, 0.35, 880, 880, W.SQUARE, 0.28)
	s.tone(0.0, 0.35, 1320, 1320, W.SQUARE, 0.18)
	_publish_sfx(&"go", s.to_wav())

	s = Synth.new(SFX_RATE, 0.5)
	for i in 5:
		s.tone(i * 0.06, 0.18, Synth.midi_to_freq(67 + i * 3), Synth.midi_to_freq(69 + i * 3), W.TRIANGLE, 0.35)
	_publish_sfx(&"powerup", s.to_wav())

	s = Synth.new(SFX_RATE, 0.2)
	s.tone(0.0, 0.08, 660, 990, W.SQUARE, 0.28)
	s.tone(0.05, 0.12, 990, 1320, W.SINE, 0.32)
	_publish_sfx(&"pickup", s.to_wav())

	s = Synth.new(SFX_RATE, 0.4)
	for i in 4:
		s.tone(i * 0.07, 0.12, Synth.midi_to_freq(72 + i * 4), Synth.midi_to_freq(72 + i * 4), W.SQUARE, 0.2)
	_publish_sfx(&"combo", s.to_wav())

	s = Synth.new(SFX_RATE, 0.3)
	s.tone(0.0, 0.25, 300, 60, W.NOISE, 0.4, 0.001, 2.0)
	s.tone(0.0, 0.25, 700, 350, W.SQUARE, 0.2)
	_publish_sfx(&"hit", s.to_wav())

	s = Synth.new(SFX_RATE, 0.7)
	s.tone(0.0, 0.6, 260, 38, W.SAW, 0.45, 0.002, 1.2)
	s.tone(0.0, 0.5, 0, 0, W.NOISE, 0.5, 0.002, 2.0)
	_publish_sfx(&"collision", s.to_wav())

	s = Synth.new(SFX_RATE, 0.5)
	s.tone(0.0, 0.4, 0, 0, W.NOISE, 0.5, 0.001, 2.0)
	s.tone(0.0, 0.3, 900, 150, W.TRIANGLE, 0.4)
	_publish_sfx(&"shield_break", s.to_wav())

	s = Synth.new(SFX_RATE, 0.35)
	s.tone(0.0, 0.3, 200, 900, W.SAW, 0.3, 0.003, 1.0)
	_publish_sfx(&"dash", s.to_wav())

	s = Synth.new(SFX_RATE, 0.4)
	s.tone(0.0, 0.3, 300, 1800, W.SINE, 0.4, 0.002, 0.8)
	s.tone(0.05, 0.3, 450, 2400, W.SINE, 0.2, 0.002, 0.8)
	_publish_sfx(&"teleport", s.to_wav())

	s = Synth.new(SFX_RATE, 0.9)
	s.tone(0.0, 0.8, 0, 0, W.NOISE, 0.55, 0.001, 1.3)
	s.tone(0.0, 0.7, 140, 28, W.SINE, 0.7, 0.001, 1.0)
	_publish_sfx(&"bomb", s.to_wav())

	s = Synth.new(SFX_RATE, 0.5)
	s.tone(0.0, 0.45, 2200, 1400, W.SINE, 0.25, 0.01, 1.0)
	s.tone(0.05, 0.4, 1760, 1100, W.SINE, 0.2, 0.01, 1.0)
	_publish_sfx(&"freeze", s.to_wav())

	s = Synth.new(SFX_RATE, 0.5)
	s.tone(0.0, 0.45, 400, 800, W.SINE, 0.3, 0.05, 0.6)
	s.tone(0.0, 0.45, 405, 810, W.SINE, 0.3, 0.05, 0.6)
	_publish_sfx(&"ghost", s.to_wav())

	s = Synth.new(SFX_RATE, 0.4)
	s.tone(0.0, 0.2, 0, 0, W.NOISE, 0.5, 0.001, 2.5)
	s.tone(0.0, 0.3, 500, 90, W.SQUARE, 0.35)
	_publish_sfx(&"enemy_die", s.to_wav())

	s = Synth.new(SFX_RATE, 1.0)
	for i in 3:
		s.tone(i * 0.3, 0.2, 880, 880, W.SQUARE, 0.25)
		s.tone(i * 0.3 + 0.1, 0.12, 660, 660, W.SQUARE, 0.2)
	_publish_sfx(&"shift_warning", s.to_wav())

	s = Synth.new(SFX_RATE, 0.9)
	s.tone(0.0, 0.7, 90, 900, W.SAW, 0.4, 0.01, 1.0)
	s.tone(0.0, 0.3, 0, 0, W.NOISE, 0.3, 0.002, 2.0)
	s.tone(0.4, 0.4, 300, 600, W.SQUARE, 0.2)
	_publish_sfx(&"shift_start", s.to_wav())

	s = Synth.new(SFX_RATE, 1.2)
	s.tone(0.0, 1.1, 90, 40, W.SAW, 0.5, 0.02, 1.0)
	s.tone(0.0, 0.9, 0, 0, W.NOISE, 0.25, 0.01, 1.5)
	s.tone(0.1, 1.0, 130, 55, W.SQUARE, 0.25, 0.02, 1.0)
	_publish_sfx(&"boss", s.to_wav())

	s = Synth.new(SFX_RATE, 1.4)
	var melody := [60, 64, 67, 72, 67, 72, 76, 84]
	for i in melody.size():
		s.tone(i * 0.14, 0.3, Synth.midi_to_freq(melody[i]), Synth.midi_to_freq(melody[i]), W.SQUARE, 0.22)
		s.tone(i * 0.14, 0.3, Synth.midi_to_freq(melody[i] - 12), Synth.midi_to_freq(melody[i] - 12), W.TRIANGLE, 0.25)
	_publish_sfx(&"victory", s.to_wav())

	s = Synth.new(SFX_RATE, 1.3)
	var fall := [67, 63, 58, 51]
	for i in fall.size():
		s.tone(i * 0.28, 0.45, Synth.midi_to_freq(fall[i]), Synth.midi_to_freq(fall[i] - 2), W.SAW, 0.3, 0.005, 1.0)
	_publish_sfx(&"game_over", s.to_wav())

	_sfx_mutex.lock()
	_sfx_finished = true
	_sfx_mutex.unlock()


## Hands a finished sound to the main thread (see _process).
func _publish_sfx(sfx_name: StringName, stream: AudioStreamWAV) -> void:
	_sfx_mutex.lock()
	_sfx_pending[sfx_name] = stream
	_sfx_mutex.unlock()


# --- Music -------------------------------------------------------------------

func _build_music_async() -> void:
	var tracks := {
		&"menu": _make_track(96, 57, [0, -4, 3, -2], false, false),
		&"game": _make_track(128, 57, [0, -4, 3, -2], true, false),
		&"boss": _make_track(148, 52, [0, 1, 0, -2], true, true),
		&"forest": _make_track(112, 52, [0, 5, 3, 7], true, false),
		&"station": _make_track(120, 50, [0, 3, -2, 5], true, false),
		&"virus": _make_track(138, 49, [0, 1, 3, 1], true, true),
		&"core": _make_track(144, 45, [0, -2, 3, 5], true, true),
	}
	_music_mutex.lock()
	for key: StringName in tracks:
		_music_pending[key] = tracks[key]
	_music_mutex.unlock()


func _make_track(bpm: int, root: int, chords: Array, drums: bool, heavy: bool) -> AudioStreamWAV:
	var W := Synth.Wave
	var step := 60.0 / bpm / 4.0
	var steps_per_bar := 16
	var bars := chords.size()
	var s := Synth.new(MUSIC_RATE, step * steps_per_bar * bars)
	var chord_tones := [0, 3, 7, 12, 7, 3, 10, 7]
	for bar in bars:
		var chord_root: int = root + int(chords[bar])
		for i in steps_per_bar:
			var t: float = (bar * steps_per_bar + i) * step
			if i % 2 == 0:
				var bass_note: int = chord_root - 12 + (7 if (i % 8 == 6) else 0)
				s.tone(t, step * 1.8, Synth.midi_to_freq(bass_note), Synth.midi_to_freq(bass_note), W.SQUARE if heavy else W.TRIANGLE, 0.22 if drums else 0.18, 0.004, 1.0)
			var arp_note: int = chord_root + 12 + int(chord_tones[i % chord_tones.size()])
			# (the melody is loud on purpose: phone speakers play it well, but they hardly reproduce the deep bass)
			var arp_volume := 0.13 if drums else 0.11
			s.tone(t, step * (1.6 if drums else 3.0), Synth.midi_to_freq(arp_note), Synth.midi_to_freq(arp_note), W.SQUARE if drums else W.SINE, arp_volume, 0.003, 1.2)
			if drums:
				if i % 4 == 0:
					s.tone(t, 0.12, 150, 45, W.SINE, 0.5, 0.001, 1.0)
				if i % 4 == 2:
					s.tone(t, 0.04, 0, 0, W.NOISE, 0.1, 0.001, 1.0)
				if i % 8 == 4:
					s.tone(t, 0.1, 0, 0, W.NOISE, 0.2, 0.001, 1.5)
	s.normalize(MUSIC_TARGET_RMS_DB)
	return s.to_wav(true)
