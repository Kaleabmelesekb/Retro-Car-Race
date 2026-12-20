class_name SettingsScreen
extends MenuScreen
## Every option here is live: audio volumes, window / fullscreen, quality, steering, key rebinding and touch layout.

var _capturing: String = ""
var _confirm_reset: bool = false


func _ready() -> void:
	title_text = "SETTINGS"
	list_rect = Rect2(90.0, 66.0, 460.0, 268.0)
	text_scale = 1.0 if false else 2.0
	super._ready()


func build() -> void:
	add_header("AUDIO")
	add_slider("MASTER VOLUME", float(SaveManager.get_setting("master")), 0.0, 1.0, 0.05, func(v: float) -> void: _set_vol("master", v))
	add_slider("MUSIC VOLUME", float(SaveManager.get_setting("music")), 0.0, 1.0, 0.05, func(v: float) -> void: _set_vol("music", v))
	add_slider("EFFECTS VOLUME", float(SaveManager.get_setting("sfx")), 0.0, 1.0, 0.05, func(v: float) -> void: _set_vol("sfx", v))
	add_header("VIDEO")
	if DisplaySettings.is_desktop():
		add_toggle("FULLSCREEN", bool(SaveManager.get_setting("fullscreen")), func(on: bool) -> void:
			SaveManager.set_setting("fullscreen", on)
			DisplaySettings.apply())
		var sizes: Array = []
		for s in DisplaySettings.available_sizes():
			sizes.append("%dX%d" % [s.x, s.y])
		add_choice("WINDOW SIZE", sizes, clampi(int(SaveManager.get_setting("window_size")), 0, sizes.size() - 1), func(i: int) -> void:
			SaveManager.set_setting("window_size", i)
			DisplaySettings.apply())
	add_choice("QUALITY", ["LOW", "MEDIUM", "HIGH"], clampi(int(SaveManager.get_setting("quality")), 0, 2), func(i: int) -> void: SaveManager.set_setting("quality", i))
	add_slider("SCREEN SHAKE", float(SaveManager.get_setting("shake")), 0.0, 1.0, 0.1, func(v: float) -> void: SaveManager.set_setting("shake", v))
	add_toggle("SHOW FPS", bool(SaveManager.get_setting("show_fps")), func(on: bool) -> void: SaveManager.set_setting("show_fps", on))
	add_header("GAMEPLAY")
	add_slider("STEERING SENSITIVITY", float(SaveManager.get_setting("steer_sens")), 0.5, 1.5, 0.05, func(v: float) -> void: SaveManager.set_setting("steer_sens", v), "num")
	add_choice("SPEED UNIT", ["KM/H", "MPH"], clampi(int(SaveManager.get_setting("speed_unit")), 0, 1), func(i: int) -> void: SaveManager.set_setting("speed_unit", i))
	add_header("CONTROLS  (SELECT AN ACTION, THEN PRESS A KEY)")
	for a in Controls.ACTIONS:
		var act: String = a
		var label: String = String(Controls.LABELS.get(act, act)).to_upper()
		var note: String = "PRESS A KEY..." if _capturing == act else Controls.binding_text(act)
		add_button(label, func() -> void: _begin_capture(act), true, note)
	add_button("RESET KEY BINDINGS", func() -> void:
		Controls.reset_bindings()
		rebuild())
	add_header("TOUCH CONTROLS")
	add_choice("TOUCH BUTTONS", ["AUTO", "ALWAYS ON", "OFF"], clampi(int(SaveManager.get_setting("touch_mode")), 0, 2), func(i: int) -> void: SaveManager.set_setting("touch_mode", i))
	add_slider("TOUCH STEERING", float(SaveManager.get_setting("touch_sens")), 0.4, 2.0, 0.1, func(v: float) -> void: SaveManager.set_setting("touch_sens", v), "num")
	add_slider("BUTTON SIZE", float(SaveManager.get_setting("touch_size")), 0.7, 1.4, 0.1, func(v: float) -> void: SaveManager.set_setting("touch_size", v), "num")
	add_slider("BUTTON OPACITY", float(SaveManager.get_setting("touch_opacity")), 0.2, 1.0, 0.05, func(v: float) -> void: SaveManager.set_setting("touch_opacity", v))
	add_header("DATA")
	add_button("RESET SETTINGS", func() -> void:
		SaveManager.reset_settings()
		Controls.apply_bindings()
		AudioManager.apply_volumes()
		DisplaySettings.apply()
		rebuild())
	add_button("DELETE ALL PROGRESS" if not _confirm_reset else "PRESS AGAIN TO CONFIRM", _reset_progress, true, "" if _confirm_reset else "CAREFUL")
	add_spacer(4.0)
	add_button("BACK", func() -> void: GameState.go("title"))


func _set_vol(key: String, v: float) -> void:
	SaveManager.set_setting(key, v)
	AudioManager.apply_volumes()


func _begin_capture(action: String) -> void:
	_capturing = action
	rebuild()


func _reset_progress() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		rebuild()
		return
	_confirm_reset = false
	SaveManager.reset_progress()
	GameState.car_id = "aurelia"
	GameState.track_id = "coast"
	rebuild()


func on_input(event: InputEvent) -> bool:
	if _capturing != "" and event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo:
			if k.physical_keycode != KEY_ESCAPE:
				Controls.rebind(_capturing, int(k.physical_keycode))
				AudioManager.ui("select")
			_capturing = ""
			rebuild()
		return true
	if _capturing != "":
		return event is InputEventKey
	return false


func on_back() -> void:
	_confirm_reset = false
	GameState.go("title")
