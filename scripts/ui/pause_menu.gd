class_name PauseMenu
extends MenuScreen
## In-race pause overlay. Everything here is wired to the race controller through signals.

signal resume_requested
signal restart_requested
signal quit_requested
signal finish_requested

var can_finish: bool = false


func _ready() -> void:
	draw_backdrop = false
	list_rect = Rect2(190.0, 118.0, 260.0, 200.0)
	title_text = "PAUSED"
	super._ready()
	visible = false


func build() -> void:
	add_button("RESUME", func() -> void: resume_requested.emit())
	add_button("RESTART", func() -> void: restart_requested.emit())
	if can_finish:
		add_button("FINISH RUN", func() -> void: finish_requested.emit())
	add_slider("MUSIC", float(SaveManager.get_setting("music")), 0.0, 1.0, 0.05, _set_music)
	add_slider("SOUND FX", float(SaveManager.get_setting("sfx")), 0.0, 1.0, 0.05, _set_sfx)
	add_button("QUIT TO MENU", func() -> void: quit_requested.emit())


func open_menu() -> void:
	rebuild()
	focus = 0
	visible = true


func on_back() -> void:
	resume_requested.emit()


func draw_extra() -> void:
	draw_rect(Rect2(0, 0, Const.BASE_W, Const.BASE_H), Color(0.02, 0.0, 0.08, 0.72))


func _set_music(v: float) -> void:
	SaveManager.set_setting("music", v)
	AudioManager.apply_volumes()


func _set_sfx(v: float) -> void:
	SaveManager.set_setting("sfx", v)
	AudioManager.apply_volumes()
