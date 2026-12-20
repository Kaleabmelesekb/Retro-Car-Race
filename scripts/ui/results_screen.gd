class_name ResultsScreen
extends MenuScreen
## Post-race summary: placement / time / score, standings, rewards, unlocks and achievements.

var res: Dictionary = {}
var sum: Dictionary = {}


func _ready() -> void:
	res = GameState.last_result
	sum = GameState.last_summary
	list_rect = Rect2(30.0, 270.0, 250.0, 80.0)
	var mode: String = String(res.get("mode", ""))
	title_text = "RESULTS"
	super._ready()
	if mode == Const.MODE_ARCADE and int(res.get("position", 9)) <= 3 and bool(res.get("finished", false)):
		AudioManager.play_jingle("win")
	elif not (sum.get("unlocked_cars", []) as Array).is_empty() or not (sum.get("unlocked_tracks", []) as Array).is_empty():
		AudioManager.play_jingle("unlock")
	else:
		AudioManager.play_music("menu")


func build() -> void:
	add_button("RACE AGAIN", func() -> void: GameState.start_race(String(res.get("mode", Const.MODE_ARCADE)), String(res.get("track_id", ""))))
	var cup_next: bool = String(res.get("mode", "")) == Const.MODE_ARCADE and not (sum.get("notes", []) as Array).has("PODIUM NEEDED TO ADVANCE") and not bool(sum.get("cup_complete", false))
	if cup_next:
		add_button("NEXT CUP RACE", func() -> void: GameState.start_race(Const.MODE_ARCADE, Const.TRACK_IDS[GameState.cup_race_index()]))
	add_button("MENU", func() -> void: GameState.go("mode_select"))


func on_back() -> void:
	GameState.go("mode_select")


func draw_extra() -> void:
	var mode: String = String(res.get("mode", ""))
	panel(Rect2(30.0, 58.0, 290.0, 200.0), Palette.MAGENTA)
	var y: float = 66.0
	PixelFont.draw_text(self, Const.mode_title(mode) + "  " + GameState.get_track(String(res.get("track_id", "coast"))).display_name, Vector2(38.0, y), 1.0, Palette.CYAN)
	y += 16.0
	if mode == Const.MODE_ARCADE:
		var pos: int = int(res.get("position", 0))
		PixelFont.draw_text(self, "POSITION %d / %d" % [pos, int(res.get("total", 8))], Vector2(38.0, y), 2.0, Palette.ORANGE if pos <= 3 else Palette.CREAM)
	elif mode == Const.MODE_TIME_ATTACK:
		PixelFont.draw_text(self, _medal(), Vector2(38.0, y), 2.0, Palette.ORANGE)
	elif mode == Const.MODE_ENDLESS:
		PixelFont.draw_text(self, "RUN OVER", Vector2(38.0, y), 2.0, Palette.ORANGE)
	else:
		PixelFont.draw_text(self, "FREE DRIVE", Vector2(38.0, y), 2.0, Palette.ORANGE)
	y += 24.0
	var rows: Array = [
		["SCORE", Const.fmt_int(int(res.get("score", 0)))],
		["TIME", Const.fmt_time(float(res.get("time", 0.0)))],
		["BEST LAP", Const.fmt_time(float(res["best_lap"])) if float(res.get("best_lap", 0.0)) > 0.0 else "--"],
		["DISTANCE", "%.1f KM" % float(res.get("distance_km", 0.0))],
		["TOP SPEED", "%d KM/H" % int(float(res.get("top_speed", 0.0)))],
		["OVERTAKES", str(int(res.get("overtakes", 0)))],
		["NEAR MISSES", str(int(res.get("near_misses", 0)))],
		["COLLISIONS", str(int(res.get("collisions", 0)))],
	]
	for r in rows:
		var row: Array = r
		PixelFont.draw_text(self, String(row[0]), Vector2(38.0, y), 1.0, Palette.CYAN)
		PixelFont.draw_right(self, String(row[1]), 312.0, y, 1.0, Palette.CREAM)
		y += 12.0
	# right column
	panel(Rect2(330.0, 58.0, 280.0, 288.0), Palette.CYAN)
	var ry: float = 66.0
	var board: Array = res.get("board", [])
	if not board.is_empty():
		PixelFont.draw_text(self, "STANDINGS", Vector2(338.0, ry), 1.0, Palette.CYAN)
		ry += 12.0
		for b in board:
			var bd: Dictionary = b
			var me: bool = bool(bd["player"])
			PixelFont.draw_text(self, "%d  %s" % [int(bd["pos"]), String(bd["name"])], Vector2(338.0, ry), 1.0, Palette.ORANGE if me else Palette.CREAM)
			var tm: float = float(bd["time"])
			PixelFont.draw_right(self, Const.fmt_time(tm) if tm > 0.0 else "DNF", 602.0, ry, 1.0, Palette.ORANGE if me else Palette.GREY_L)
			ry += 11.0
		ry += 6.0
	PixelFont.draw_text(self, "REWARDS", Vector2(338.0, ry), 1.0, Palette.CYAN)
	ry += 12.0
	PixelFont.draw_text(self, "CREDITS +$%s" % Const.fmt_int(int(sum.get("credits", 0))), Vector2(338.0, ry), 1.0, Palette.GOLD)
	ry += 11.0
	if int(sum.get("points", 0)) > 0:
		PixelFont.draw_text(self, "CUP POINTS +%d" % int(sum["points"]), Vector2(338.0, ry), 1.0, Palette.CREAM)
		ry += 11.0
	for rec in sum.get("new_records", []):
		PixelFont.draw_text(self, "NEW " + String(rec), Vector2(338.0, ry), 1.0, Palette.LIME)
		ry += 11.0
	for t in sum.get("unlocked_tracks", []):
		PixelFont.draw_text(self, "UNLOCKED " + GameState.get_track(String(t)).display_name, Vector2(338.0, ry), 1.0, Palette.MAGENTA)
		ry += 11.0
	for c in sum.get("unlocked_cars", []):
		PixelFont.draw_text(self, "UNLOCKED " + GameState.get_vehicle(String(c)).display_name, Vector2(338.0, ry), 1.0, Palette.MAGENTA)
		ry += 11.0
	for a in sum.get("achievements", []):
		PixelFont.draw_text(self, "ACHIEVEMENT " + String(Achievements.find(String(a)).get("name", a)), Vector2(338.0, ry), 1.0, Palette.ORANGE_L)
		ry += 11.0
	for n in sum.get("notes", []):
		PixelFont.draw_text(self, String(n), Vector2(338.0, ry), 1.0, Palette.CYAN_L)
		ry += 11.0


func _medal() -> String:
	var bl: float = float(res.get("best_lap", 0.0))
	var par: float = float(res.get("par", 0.0))
	if bl <= 0.0 or par <= 0.0:
		return "NO LAP SET"
	if bl <= par:
		return "GOLD MEDAL"
	if bl <= par * 1.06:
		return "SILVER MEDAL"
	if bl <= par * 1.15:
		return "BRONZE MEDAL"
	return "KEEP PUSHING"
