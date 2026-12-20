extends Node
## Buses, music (crossfaded, seamlessly looped), one-shot SFX pool, jingles and the pause "muffle" filter.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const POOL_SIZE := 14

## per-effect trim in dB (generated one-shots are normalised, so quiet UI blips need less and big hits more)
const SFX_TRIM := {
	"ui_move": -14.0, "ui_select": -11.0, "ui_back": -12.0, "ui_error": -12.0, "ui_slider": -16.0,
	"countdown": -10.0, "go": -9.0, "checkpoint": -8.0, "lap": -9.0, "overtake": -7.0, "nearmiss": -8.0,
	"collision": -3.0, "bump": -5.0, "scrape": -9.0, "boost": -8.0, "drift_start": -9.0, "score_tick": -17.0,
	"pause": -11.0, "resume": -11.0, "shift": -14.0, "pop": -10.0, "brake": -12.0, "stars": -9.0,
}
const MIN_INTERVAL := {"ui_move": 0.04, "score_tick": 0.05, "scrape": 0.15, "bump": 0.1, "ui_slider": 0.05}

var _bus_music: int = -1
var _bus_sfx: int = -1
var _players_music: Array[AudioStreamPlayer] = []
var _active_music: int = 0
var _current_music: String = ""
var _jingle: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last_play: Dictionary = {}
var _muffled: bool = false
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus_music = _ensure_bus("Music")
	_bus_sfx = _ensure_bus("SFX")
	var lp: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 1000.0
	AudioServer.add_bus_effect(_bus_music, lp)
	AudioServer.set_bus_effect_enabled(_bus_music, 0, false)
	for i in 2:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players_music.append(p)
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = "Music"
	add_child(_jingle)
	for i in POOL_SIZE:
		var s: AudioStreamPlayer = AudioStreamPlayer.new()
		s.bus = "SFX"
		add_child(s)
		_pool.append(s)
	SaveManager.settings_changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> int:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
	return idx


func apply_volumes() -> void:
	_set_bus(0, float(SaveManager.settings.get("master", 0.8)))
	_set_bus(_bus_music, float(SaveManager.settings.get("music", 0.7)))
	_set_bus(_bus_sfx, float(SaveManager.settings.get("sfx", 0.9)))


func _set_bus(idx: int, linear: float) -> void:
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


## Pausing muffles the music (low-pass) instead of stopping it.
func set_muffled(on: bool) -> void:
	if on == _muffled:
		return
	_muffled = on
	AudioServer.set_bus_effect_enabled(_bus_music, 0, on)


# ------------------------------------------------------------------ streams
func load_stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing audio file %s (run `godot --headless --import` once?)" % path)
		_cache[path] = null
		return null
	var s: AudioStream = load(path) as AudioStream
	_cache[path] = s
	return s


## Returns a looping copy-safe stream. The WAV files carry loop points, this makes sure the flag is set anyway.
func load_loop(path: String) -> AudioStream:
	var s: AudioStream = load_stream(path)
	if s is AudioStreamWAV:
		var w: AudioStreamWAV = s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			var bytes_per_frame: int = (2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if w.stereo else 1)
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = maxi(1, w.data.size() / bytes_per_frame - 1)
	return s


# ------------------------------------------------------------------ music
func play_music(id: String, fade: float = 0.8) -> void:
	if id == _current_music:
		return
	var stream: AudioStream = load_loop(MUSIC_DIR + id + ".wav")
	if stream == null:
		return
	_jingle.stop()
	_current_music = id
	var incoming: AudioStreamPlayer = _players_music[1 - _active_music]
	var outgoing: AudioStreamPlayer = _players_music[_active_music]
	_active_music = 1 - _active_music
	incoming.stream = stream
	incoming.volume_db = -60.0
	incoming.play()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", 0.0, fade)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -60.0, fade)
		_music_tween.chain().tween_callback(outgoing.stop)


func stop_music(fade: float = 0.6) -> void:
	_current_music = ""
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	for p in _players_music:
		if p.playing:
			_music_tween.tween_property(p, "volume_db", -60.0, fade)
	_music_tween.chain().tween_callback(_stop_all_music)


func _stop_all_music() -> void:
	for p in _players_music:
		p.stop()


## Plays a one-shot fanfare (music is faded out first).
func play_jingle(name_: String) -> void:
	var stream: AudioStream = load_stream(MUSIC_DIR + "jingle_" + name_ + ".wav")
	if stream == null:
		return
	stop_music(0.3)
	_jingle.stream = stream
	_jingle.volume_db = -2.0
	_jingle.play()


# ------------------------------------------------------------------ sfx
func sfx(name_: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var gap: float = float(MIN_INTERVAL.get(name_, 0.0))
	if gap > 0.0 and now - float(_last_play.get(name_, -10.0)) < gap:
		return
	_last_play[name_] = now
	var stream: AudioStream = load_stream(SFX_DIR + name_ + ".wav")
	if stream == null:
		return
	var player: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _pool[0]
		for p in _pool:
			if p.get_playback_position() > player.get_playback_position():
				player = p
	player.stream = stream
	player.volume_db = volume_db + float(SFX_TRIM.get(name_, 0.0))
	player.pitch_scale = clampf(pitch, 0.1, 4.0)
	player.play()


func ui(kind: String) -> void:
	sfx("ui_" + kind)
