class_name RecordsScreen
extends MenuScreen
## Records, lifetime stats and achievements in three tabs.

var tab: int = 0


func _ready() -> void:
	title_text = "RECORDS"
	list_rect = Rect2(30.0, 306.0, 200.0, 48.0)
	super._ready()


func build() -> void:
	add_choice("VIEW", ["BEST TIMES", "STATISTICS", "ACHIEVEMENTS"], tab, func(i: int) -> void: tab = i)
	add_button("BACK", func() -> void: GameState.go("title"))


func on_back() -> void:
	GameState.go("title")


func draw_extra() -> void:
	panel(Rect2(30.0, 62.0, 580.0, 236.0), Palette.CYAN)
	match tab:
		0:
			_draw_times()
		1:
			_draw_stats()
		_:
			_draw_achievements()


func _draw_times() -> void:
	var y: float = 70.0
	PixelFont.draw_text(self, "TRACK", Vector2(40.0, y), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "BEST LAP", Vector2(200.0, y), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "BEST RACE", Vector2(300.0, y), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "POS", Vector2(410.0, y), 1.0, Palette.CYAN)
	PixelFont.draw_text(self, "SCORE", Vector2(460.0, y), 1.0, Palette.CYAN)
	y += 16.0
	for id in Const.TRACK_IDS:
		var t: TrackData = GameState.get_track(id)
		var r: Dictionary = GameState.record_for(id)
		var open: bool = GameState.is_track_unlocked(id)
		PixelFont.draw_text(self, t.display_name, Vector2(40.0, y), 1.0, Palette.CREAM if open else Palette.GREY)
		PixelFont.draw_text(self, Const.fmt_time(float(r["best_lap"])) if float(r["best_lap"]) > 0.0 else "--", Vector2(200.0, y), 1.0, Palette.GOLD)
		PixelFont.draw_text(self, Const.fmt_time(float(r["best_race"])) if float(r["best_race"]) > 0.0 else "--", Vector2(300.0, y), 1.0, Palette.GOLD)
		PixelFont.draw_text(self, str(int(r["best_pos"])) if int(r["best_pos"]) > 0 else "-", Vector2(410.0, y), 1.0, Palette.CREAM)
		PixelFont.draw_text(self, Const.fmt_int(int(r["best_score"])), Vector2(460.0, y), 1.0, Palette.CREAM)
		y += 14.0
	y += 10.0
	var e: Dictionary = SaveManager.progress["endless"]
	PixelFont.draw_text(self, "ENDLESS HIGHWAY", Vector2(40.0, y), 1.0, Palette.ORANGE)
	PixelFont.draw_text(self, "HIGH SCORE %s   LONGEST %.1f KM   RUNS %d" % [Const.fmt_int(int(e["best_score"])), float(e["best_distance"]), int(e["runs"])], Vector2(40.0, y + 12.0), 1.0, Palette.CREAM)
	var cup: Dictionary = SaveManager.progress["championship"]
	PixelFont.draw_text(self, "APEX CUP", Vector2(40.0, y + 30.0), 1.0, Palette.ORANGE)
	PixelFont.draw_text(self, "CUPS WON %d   CURRENT RACE %d OF %d" % [int(cup["completed"]), int(cup["race"]) + 1, Const.TRACK_IDS.size()], Vector2(40.0, y + 42.0), 1.0, Palette.CREAM)


func _draw_stats() -> void:
	var s: Dictionary = SaveManager.progress["stats"]
	var rows: Array = [
		["RACES", str(int(s["races"]))],
		["WINS", str(int(s["wins"]))],
		["PODIUMS", str(int(s["podiums"]))],
		["DISTANCE", "%.1f KM" % float(s["distance_km"])],
		["TIME DRIVEN", Const.fmt_time(float(s["time_s"]))],
		["TOP SPEED", "%d KM/H" % int(float(s["top_speed"]))],
		["DRIFT TIME", "%d S" % int(float(s["drift_time"]))],
		["LONGEST DRIFT", "%.1f S" % float(s["max_drift"])],
		["OVERTAKES", str(int(s["overtakes"]))],
		["NEAR MISSES", str(int(s["near_misses"]))],
		["COLLISIONS", str(int(s["collisions"]))],
		["BEST SCORE", Const.fmt_int(int(s["best_score"]))],
		["CREDITS", "$" + Const.fmt_int(GameState.credits())],
	]
	var y: float = 74.0
	for r in rows:
		var row: Array = r
		PixelFont.draw_text(self, String(row[0]), Vector2(50.0, y), 2.0, Palette.CYAN)
		PixelFont.draw_right(self, String(row[1]), 330.0, y, 2.0, Palette.CREAM)
		y += 16.0


func _draw_achievements() -> void:
	var got: Dictionary = SaveManager.progress["achievements"]
	var n: int = 0
	var y: float = 70.0
	for a in Achievements.LIST:
		var ad: Dictionary = a
		var done: bool = got.has(String(ad["id"]))
		if done:
			n += 1
		var col: Color = Palette.CREAM if done else Palette.GREY
		draw_rect(Rect2(40.0, y + 1.0, 6.0, 6.0), Palette.LIME if done else Color(1, 1, 1, 0.15))
		PixelFont.draw_text(self, String(ad["name"]), Vector2(54.0, y), 1.0, col)
		PixelFont.draw_text(self, String(ad["desc"]).to_upper(), Vector2(190.0, y), 1.0, col)
		PixelFont.draw_right(self, "+$%d" % int(ad["reward"]), 600.0, y, 1.0, Palette.GOLD if done else Palette.GREY)
		y += 14.0
	PixelFont.draw_right(self, "%d / %d" % [n, Achievements.LIST.size()], 600.0, 284.0, 1.0, Palette.CYAN)
