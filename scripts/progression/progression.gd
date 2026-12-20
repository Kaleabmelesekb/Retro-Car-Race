class_name Progression
extends RefCounted
## Applies a finished race to the save file: stats, records, credits, unlocks, achievements, championship.
## Pure data in / data out so it can be unit tested without a scene.

const ARCADE_CREDITS := [1200, 800, 500, 300, 200, 150, 100, 80]


## result keys: mode, track_id, car_id, finished, position, racers, time, best_lap, score, distance_km, play_time,
##   drift_time, max_drift, overtakes, near_misses, collisions, top_speed, standings (Array of {name, pos}), ghost (dict)
## Returns a summary dictionary for the results screen.
static func apply_result(result: Dictionary, progress: Dictionary) -> Dictionary:
	var summary: Dictionary = {"credits": 0, "points": 0, "new_records": [], "unlocked_tracks": [], "unlocked_cars": [], "achievements": [], "notes": []}
	var mode: String = String(result.get("mode", Const.MODE_ARCADE))
	var track_id: String = String(result.get("track_id", "coast"))
	var finished: bool = bool(result.get("finished", false))
	var stats: Dictionary = progress["stats"]
	var position: int = int(result.get("position", 0))

	# ---- lifetime stats
	stats["distance_km"] = float(stats["distance_km"]) + float(result.get("distance_km", 0.0))
	stats["time_s"] = float(stats["time_s"]) + float(result.get("play_time", 0.0))
	stats["drift_time"] = float(stats["drift_time"]) + float(result.get("drift_time", 0.0))
	stats["max_drift"] = maxf(float(stats["max_drift"]), float(result.get("max_drift", 0.0)))
	stats["overtakes"] = int(stats["overtakes"]) + int(result.get("overtakes", 0))
	stats["near_misses"] = int(stats["near_misses"]) + int(result.get("near_misses", 0))
	stats["collisions"] = int(stats["collisions"]) + int(result.get("collisions", 0))
	stats["top_speed"] = maxf(float(stats["top_speed"]), float(result.get("top_speed", 0.0)))
	stats["best_score"] = maxi(int(stats["best_score"]), int(result.get("score", 0)))
	if mode != Const.MODE_FREE_DRIVE or float(result.get("distance_km", 0.0)) > 0.5:
		var driven: Array = stats["tracks_driven"]
		if mode != Const.MODE_ENDLESS and not driven.has(track_id):
			driven.append(track_id)

	# ---- credits
	var credits: int = 0
	var score: int = int(result.get("score", 0))
	match mode:
		Const.MODE_ARCADE:
			credits = score / 25
			if finished and position >= 1:
				credits += int(ARCADE_CREDITS[clampi(position - 1, 0, ARCADE_CREDITS.size() - 1)])
		Const.MODE_TIME_ATTACK:
			credits = score / 30 + (250 if finished else 0)
		Const.MODE_ENDLESS:
			credits = score / 20
		Const.MODE_FREE_DRIVE:
			credits = int(float(result.get("distance_km", 0.0)) * 12.0)
	credits = maxi(0, credits)

	# ---- records
	var records: Dictionary = progress["records"]
	if mode == Const.MODE_ENDLESS:
		var e: Dictionary = progress["endless"]
		e["runs"] = int(e["runs"]) + 1
		if score > int(e["best_score"]):
			e["best_score"] = score
			summary["new_records"].append("HIGH SCORE")
		if float(result.get("distance_km", 0.0)) > float(e["best_distance"]):
			e["best_distance"] = float(result.get("distance_km", 0.0))
			summary["new_records"].append("LONGEST RUN")
	elif mode != Const.MODE_FREE_DRIVE:
		if not records.has(track_id):
			records[track_id] = {"best_lap": 0.0, "best_race": 0.0, "best_score": 0, "best_pos": 0}
		var r: Dictionary = records[track_id]
		var best_lap: float = float(result.get("best_lap", 0.0))
		if best_lap > 0.0 and (float(r["best_lap"]) <= 0.0 or best_lap < float(r["best_lap"])):
			r["best_lap"] = best_lap
			summary["new_records"].append("BEST LAP")
			var ghost: Variant = result.get("ghost", null)
			if typeof(ghost) == TYPE_DICTIONARY and mode == Const.MODE_TIME_ATTACK:
				progress["ghosts"][track_id] = ghost
		if finished:
			var t: float = float(result.get("time", 0.0))
			if t > 0.0 and (float(r["best_race"]) <= 0.0 or t < float(r["best_race"])):
				r["best_race"] = t
				summary["new_records"].append("BEST RACE")
			if position > 0 and (int(r["best_pos"]) <= 0 or position < int(r["best_pos"])):
				r["best_pos"] = position
		if score > int(r["best_score"]):
			r["best_score"] = score
			summary["new_records"].append("BEST SCORE")

	# ---- arcade progression
	if mode == Const.MODE_ARCADE and finished:
		stats["races"] = int(stats["races"]) + 1
		if position == 1:
			stats["wins"] = int(stats["wins"]) + 1
		if position >= 1 and position <= 3:
			stats["podiums"] = int(stats["podiums"]) + 1
			var next_id: String = _next_track(track_id)
			if next_id != "" and not (progress["unlocked_tracks"] as Array).has(next_id):
				(progress["unlocked_tracks"] as Array).append(next_id)
				summary["unlocked_tracks"].append(next_id)
		summary["points"] = _championship_points(result, progress, summary)
	elif mode == Const.MODE_TIME_ATTACK and finished:
		stats["races"] = int(stats["races"]) + 1

	progress["credits"] = int(progress["credits"]) + credits
	summary["credits"] = credits

	# ---- achievements (may add credits, so evaluate after the base reward)
	var earned: PackedStringArray = Achievements.evaluate(result, progress)
	for id in earned:
		progress["achievements"][id] = true
		var a: Dictionary = Achievements.find(id)
		var bonus: int = int(a.get("reward", 0))
		progress["credits"] = int(progress["credits"]) + bonus
		summary["credits"] = int(summary["credits"]) + bonus
		summary["achievements"].append(id)
	return summary


static func _next_track(track_id: String) -> String:
	var i: int = Const.TRACK_IDS.find(track_id)
	if i < 0 or i + 1 >= Const.TRACK_IDS.size():
		return ""
	return Const.TRACK_IDS[i + 1]


## Updates cup standings. The player only advances after a podium; otherwise the race can be retried.
static func _championship_points(result: Dictionary, progress: Dictionary, summary: Dictionary) -> int:
	var cup: Dictionary = progress["championship"]
	var track_id: String = String(result.get("track_id", ""))
	var cup_idx: int = Const.TRACK_IDS.find(track_id)
	if cup_idx != int(cup["race"]):
		return 0  # replaying an old track: no points
	var position: int = int(result.get("position", 0))
	if position < 1 or position > 3:
		summary["notes"].append("PODIUM NEEDED TO ADVANCE")
		return 0
	var pts_table: Array = [10, 8, 6, 5, 4, 3, 2, 1]
	var standings: Dictionary = cup["standings"]
	var order: Array = result.get("standings", [])
	var player_pts: int = 0
	for entry in order:
		var nm: String = String(entry.get("name", "?"))
		var pos: int = int(entry.get("pos", 8))
		var p: int = int(pts_table[clampi(pos - 1, 0, pts_table.size() - 1)])
		standings[nm] = int(standings.get(nm, 0)) + p
		if nm == "YOU":
			player_pts = p
	cup["race"] = int(cup["race"]) + 1
	(cup["history"] as Array).append({"track": track_id, "pos": position})
	if int(cup["race"]) >= Const.TRACK_IDS.size():
		var best_name: String = "YOU"
		var best_pts: int = -1
		for nm in standings.keys():
			if int(standings[nm]) > best_pts:
				best_pts = int(standings[nm])
				best_name = String(nm)
		cup["completed"] = int(cup["completed"]) + 1
		summary["cup_complete"] = true
		summary["cup_winner"] = best_name
		summary["cup_points"] = int(standings.get("YOU", 0))
		if best_name == "YOU":
			result["championship_won"] = true
			summary["notes"].append("APEX CUP CHAMPION!")
			progress["credits"] = int(progress["credits"]) + 5000
			summary["credits"] = int(summary["credits"]) + 5000
			if not (progress["unlocked_cars"] as Array).has("vortex"):
				(progress["unlocked_cars"] as Array).append("vortex")
				summary["unlocked_cars"].append("vortex")
		# the cup restarts so it can be replayed
		cup["race"] = 0
		cup["standings"] = {}
		cup["history"] = []
	return player_pts


static func can_afford(progress: Dictionary, cost: int) -> bool:
	return int(progress["credits"]) >= cost
