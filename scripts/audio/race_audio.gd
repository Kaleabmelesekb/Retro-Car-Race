class_name RaceAudio
extends Node
## In-race sound: two engine layers crossfaded by RPM (pitch follows speed and gear), wind, tyre squeal, rumble and shift pops.

var _low: AudioStreamPlayer = AudioStreamPlayer.new()
var _high: AudioStreamPlayer = AudioStreamPlayer.new()
var _wind: AudioStreamPlayer = AudioStreamPlayer.new()
var _squeal: AudioStreamPlayer = AudioStreamPlayer.new()
var _rumble: AudioStreamPlayer = AudioStreamPlayer.new()
var _last_gear: int = 1
var _rpm_smooth: float = 0.0
var _enabled: bool = true


func setup(engine_id: String) -> void:
	for p in [_low, _high, _wind, _squeal, _rumble]:
		var pl: AudioStreamPlayer = p
		pl.bus = "SFX"
		pl.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(pl)
	_low.stream = AudioManager.load_loop("res://assets/audio/engine/%s_low.wav" % engine_id)
	_high.stream = AudioManager.load_loop("res://assets/audio/engine/%s_high.wav" % engine_id)
	_wind.stream = AudioManager.load_loop("res://assets/audio/sfx/wind_loop.wav")
	_squeal.stream = AudioManager.load_loop("res://assets/audio/sfx/squeal_loop.wav")
	_rumble.stream = AudioManager.load_loop("res://assets/audio/sfx/rumble_loop.wav")
	for p in [_low, _high, _wind, _squeal, _rumble]:
		var pl2: AudioStreamPlayer = p
		pl2.volume_db = -60.0
		if pl2.stream != null:
			pl2.play()


func set_enabled(on: bool) -> void:
	_enabled = on
	if not on:
		for p in [_low, _high, _wind, _squeal, _rumble]:
			(p as AudioStreamPlayer).volume_db = -60.0


func update_audio(dt: float, r: Racer, throttle: float, racing: bool) -> void:
	if not _enabled:
		return
	var gr: Vector2 = VehiclePhysics.gear_rpm(r)
	var gear: int = int(gr.x)
	var target: float = gr.y
	if not racing:
		target = 0.35 + 0.6 * throttle      # revving on the grid
	_rpm_smooth = lerpf(_rpm_smooth, target, clampf(9.0 * dt, 0.0, 1.0))
	if racing and gear > _last_gear:
		AudioManager.sfx("shift", -8.0, 1.0)
	_last_gear = gear
	var load_f: float = 0.55 + 0.45 * throttle
	var pitch: float = 0.55 + _rpm_smooth * 2.0
	_low.pitch_scale = clampf(pitch * 0.9, 0.3, 3.5)
	_high.pitch_scale = clampf(pitch * 0.8, 0.3, 3.5)
	var mix: float = clampf((_rpm_smooth - 0.25) / 0.6, 0.0, 1.0)
	_low.volume_db = linear_to_db(maxf(0.001, (1.0 - mix * 0.8) * load_f)) - 5.0
	_high.volume_db = linear_to_db(maxf(0.001, mix * load_f)) - 6.0
	var sp: float = clampf(r.speed / 300.0, 0.0, 1.0)
	_wind.volume_db = linear_to_db(maxf(0.001, sp * sp * 0.9)) - 8.0
	_wind.pitch_scale = 0.8 + sp * 0.5
	_squeal.volume_db = -60.0 if not r.drifting else -9.0
	_squeal.pitch_scale = 0.9 + sp * 0.4
	var rough: bool = r.offroad
	_rumble.volume_db = -60.0 if not rough else linear_to_db(maxf(0.001, sp)) - 4.0


func stop_all() -> void:
	for p in [_low, _high, _wind, _squeal, _rumble]:
		(p as AudioStreamPlayer).stop()
