class_name ModeSelectScreen
extends MenuScreen
## Pick a game mode. Quick race / time attack / endless / free drive continue to track selection.


func _ready() -> void:
	title_text = "SELECT MODE"
	list_rect = Rect2(40.0, 90.0, 270.0, 220.0)
	super._ready()


func build() -> void:
	var idx: int = GameState.cup_race_index()
	var tid: String = Const.TRACK_IDS[idx]
	var td: TrackData = GameState.get_track(tid)
	var cup: Dictionary = add_button("APEX CUP", _cup, GameState.is_track_unlocked(tid), "%d/%d" % [idx + 1, Const.TRACK_IDS.size()])
	cup["desc"] = "SIX RACE CHAMPIONSHIP. NEXT: %s. FINISH ON THE PODIUM TO ADVANCE AND UNLOCK THE NEXT TRACK. WIN THE CUP FOR THE VORTEX." % td.display_name
	var quick: Dictionary = add_button("QUICK RACE", func() -> void: _pick(Const.MODE_ARCADE))
	quick["desc"] = "RACE EIGHT CARS ON ANY UNLOCKED TRACK. EARN CREDITS AND SCORE. PASS TRAFFIC, DRIFT AND CHASE THE WIN."
	var ta: Dictionary = add_button("TIME ATTACK", func() -> void: _pick(Const.MODE_TIME_ATTACK))
	ta["desc"] = "THREE LAPS ALONE. BEAT YOUR BEST LAP AND RACE YOUR GHOST. CHECKPOINT SPLITS SHOW YOUR DELTA."
	var en: Dictionary = add_button("ENDLESS HIGHWAY", func() -> void: _pick(Const.MODE_ENDLESS))
	en["desc"] = "THE ROAD NEVER ENDS. DODGE TRAFFIC, NEAR MISS AND DRIFT FOR SCORE. THE CLOCK EXTENDS EVERY 2.5 KM."
	var fd: Dictionary = add_button("FREE DRIVE", func() -> void: _pick(Const.MODE_FREE_DRIVE))
	fd["desc"] = "NO TIMER, NO RIVALS, LIGHT TRAFFIC. LEARN THE CARS AND THE ROADS AT YOUR OWN PACE."
	add_spacer(6.0)
	var gar: Dictionary = add_button("GARAGE", func() -> void: GameState.go("garage"))
	gar["desc"] = "CHOOSE OR BUY A CAR. CURRENT: %s." % GameState.selected_vehicle().display_name
	add_button("BACK", func() -> void: GameState.go("title"))


func _cup() -> void:
	var tid: String = Const.TRACK_IDS[GameState.cup_race_index()]
	GameState.start_race(Const.MODE_ARCADE, tid)


func _pick(m: String) -> void:
	GameState.mode = m
	GameState.go("track_select")


func on_back() -> void:
	GameState.go("title")


func draw_extra() -> void:
	panel(Rect2(330.0, 90.0, 280.0, 130.0), Palette.MAGENTA)
	var d: String = focused_desc()
	if d != "":
		draw_wrapped(d, Vector2(340.0, 102.0), 43, 1.0, Palette.CREAM, 11.0)
	var car: VehicleData = GameState.selected_vehicle()
	panel(Rect2(330.0, 230.0, 280.0, 80.0), Palette.CYAN)
	PixelFont.draw_text(self, "CAR  " + car.display_name, Vector2(340.0, 240.0), 1.0, Palette.ORANGE)
	PixelFont.draw_text(self, "CREDITS $%s" % Const.fmt_int(GameState.credits()), Vector2(340.0, 254.0), 1.0, Palette.GOLD)
	var cup: Dictionary = SaveManager.progress["championship"]
	PixelFont.draw_text(self, "CUP RACE %d OF %d" % [int(cup["race"]) + 1, Const.TRACK_IDS.size()], Vector2(340.0, 268.0), 1.0, Palette.CREAM)
	PixelFont.draw_text(self, "CUPS WON %d" % int(cup["completed"]), Vector2(340.0, 282.0), 1.0, Palette.CREAM)
