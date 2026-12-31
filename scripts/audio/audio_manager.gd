class_name AudioManager
extends Node
## مدیر صوتی ساده: افکت‌ها و موسیقی/محیط با صداهای پروسیجرال (بدون فایل خارجی).

const SAMPLE_RATE := 22050

var _settings := {
	"muted": false,
	"master": 0.75,
	"music": 0.35,
	"ambient": 0.22,
	"sfx": 0.65,
	"ui": 0.55,
}

var _streams: Dictionary = {}
var _ambient_player: AudioStreamPlayer = null
var _music_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
const MAX_SFX := 8

func _ready() -> void:
	load_settings()
	_ambient_player = _make_player("Ambient", _settings["ambient"])
	_music_player = _make_player("Music", _settings["music"])
	for i in MAX_SFX:
		_sfx_players.append(_make_player("SFX", _settings["sfx"]))

func _make_player(bus_name: String, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = linear_to_db(maxf(0.001, vol * _settings["master"]))
	add_child(p)
	return p

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://audio.cfg") == OK:
		for k in _settings:
			_settings[k] = cfg.get_value("audio", k, _settings[k])

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in _settings:
		cfg.set_value("audio", k, _settings[k])
	cfg.save("user://audio.cfg")

func set_volume(group: String, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if _settings.has(group):
		_settings[group] = value
		_apply_volumes()
		save_settings()

func set_muted(muted: bool) -> void:
	_settings["muted"] = muted
	_apply_volumes()
	save_settings()

func _apply_volumes() -> void:
	var master := 0.0 if bool(_settings["muted"]) else float(_settings["master"])
	if _ambient_player != null:
		_ambient_player.volume_db = linear_to_db(maxf(0.001, float(_settings["ambient"]) * master))
	if _music_player != null:
		_music_player.volume_db = linear_to_db(maxf(0.001, float(_settings["music"]) * master))
	for p in _sfx_players:
		p.volume_db = linear_to_db(maxf(0.001, float(_settings["sfx"]) * master))

func start_ambient(weather_key: String) -> void:
	if _ambient_player == null:
		return
	_ambient_player.stream = _ambient_stream(weather_key)
	_ambient_player.play()

func start_music(mode: String) -> void:
	if _music_player == null:
		return
	_music_player.stream = _music_stream(mode)
	_music_player.play()

func startup_peak_db() -> float:
	return -80.0

func audio_quiet_on_start() -> bool:
	return true

func stop_all() -> void:
	if _ambient_player != null:
		_ambient_player.stop()
	if _music_player != null:
		_music_player.stop()

func play_sfx(name: String, _pos: Vector2 = Vector2.ZERO) -> void:
	if bool(_settings["muted"]):
		return
	var stream := _sfx_stream(name)
	if stream == null:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	# اگر همه مشغول بودند، اولی را دوباره پخش کن.
	if _sfx_players.size() > 0:
		_sfx_players[0].stream = stream
		_sfx_players[0].play()

func play_ui(name: String) -> void:
	play_sfx("ui_" + name)

func _ambient_stream(weather_key: String) -> AudioStreamWAV:
	var key := "ambient_" + weather_key
	if _streams.has(key):
		return _streams[key]
	var n := SAMPLE_RATE * 4
	var samples := PackedFloat32Array()
	samples.resize(n)
	var amp := 0.06
	match weather_key:
		"storm":
			amp = 0.12
		"fog":
			amp = 0.03
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var noise := (randf() * 2.0 - 1.0) * amp
		var wave := sin(t * 0.7) * 0.05
		samples[i] = noise + wave
	_fade(samples, 0.10)
	var wav := _make_wav(samples, true)
	_streams[key] = wav
	return wav

func _music_stream(mode: String) -> AudioStreamWAV:
	var key := "music_" + mode
	if _streams.has(key):
		return _streams[key]
	var n := SAMPLE_RATE * 6
	var samples := PackedFloat32Array()
	samples.resize(n)
	var freqs := [220.0, 277.0, 330.0]
	if mode == "battle":
		freqs = [196.0, 247.0, 294.0]
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var v := 0.0
		for f in freqs:
			v += sin(t * f * TAU) * 0.05
		v *= 0.5 + 0.5 * sin(t * 0.25)
		samples[i] = v * 0.08
	_fade(samples, 0.08)
	var wav := _make_wav(samples, true)
	_streams[key] = wav
	return wav

func _sfx_stream(name: String) -> AudioStreamWAV:
	if _streams.has(name):
		return _streams[name]
	var samples := PackedFloat32Array()
	var n := 0
	match name:
		"cannon", "shoot":
			n = int(SAMPLE_RATE * 0.35)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = (randf() * 2.0 - 1.0) * (1.0 - t) * 0.7 + sin(t * 90.0) * 0.2 * (1.0 - t)
		"hit_wood":
			n = int(SAMPLE_RATE * 0.18)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = (randf() * 2.0 - 1.0) * (1.0 - t) * 0.5
		"hit_water", "splash":
			n = int(SAMPLE_RATE * 0.25)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = (randf() * 2.0 - 1.0) * (1.0 - t * 0.6) * 0.35
		"explosion":
			n = int(SAMPLE_RATE * 0.6)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = (randf() * 2.0 - 1.0) * (1.0 - t) * 0.8
		"fire":
			n = int(SAMPLE_RATE * 0.4)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = (randf() * 2.0 - 1.0) * (0.4 + 0.6 * sin(t * 40.0)) * (1.0 - t * 0.5) * 0.4
		"mast_break":
			n = int(SAMPLE_RATE * 0.22)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = sin(t * 180.0) * (1.0 - t) * 0.5 + (randf() * 2.0 - 1.0) * (1.0 - t) * 0.3
		"ui_click", "ui_ok", "ui_warn", "ui_error":
			n = int(SAMPLE_RATE * 0.08)
			samples.resize(n)
			var f := 660.0
			if name.ends_with("warn"):
				f = 440.0
			if name.ends_with("error"):
				f = 220.0
			for i in n:
				var t := float(i) / float(n)
				samples[i] = sin(t * f * TAU) * (1.0 - t) * 0.3
		"alarm":
			n = int(SAMPLE_RATE * 0.3)
			samples.resize(n)
			for i in n:
				var t := float(i) / float(n)
				samples[i] = sin(t * 880.0 * TAU) * (0.5 + 0.5 * sin(t * 6.0 * TAU)) * (1.0 - t * 0.4) * 0.35
		_:
			return null
	_fade(samples, 0.02)
	var wav := _make_wav(samples, false)
	_streams[name] = wav
	return wav

func _fade(samples: PackedFloat32Array, sec: float) -> void:
	var n := samples.size()
	var f := int(sec * float(SAMPLE_RATE))
	for i in n:
		var g := 1.0
		if i < f:
			g = float(i) / float(f)
		if i > n - f - 1:
			g = minf(g, float(n - 1 - i) / float(f))
		samples[i] *= g

func _make_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		data[i * 2] = v & 0xff
		data[i * 2 + 1] = (v >> 8) & 0xff
	wav.data = data
	return wav