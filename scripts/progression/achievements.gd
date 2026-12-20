class_name Achievements
extends RefCounted
## Achievement definitions + evaluation. Evaluation reads the persistent stats and the race that just finished.

const LIST := [
	{"id": "first_win", "name": "FIRST BLOOD", "desc": "Win an Arcade race.", "reward": 300},
	{"id": "podium_5", "name": "PODIUM HABIT", "desc": "Finish on the podium 5 times.", "reward": 400},
	{"id": "drift_5", "name": "SIDEWAYS", "desc": "Hold one drift for 5 seconds.", "reward": 200},
	{"id": "drift_12", "name": "DRIFT KING", "desc": "Hold one drift for 12 seconds.", "reward": 600},
	{"id": "speed_300", "name": "SPEED DEMON", "desc": "Reach 300 km/h.", "reward": 400},
	{"id": "clean_race", "name": "CLEAN SWEEP", "desc": "Finish a race without a single collision.", "reward": 500},
	{"id": "overtake_50", "name": "SLIPSTREAM", "desc": "Overtake 50 cars in total.", "reward": 400},
	{"id": "near_100", "name": "CLOSE SHAVE", "desc": "Make 100 near misses in total.", "reward": 400},
	{"id": "distance_500", "name": "MARATHON", "desc": "Drive 500 km in total.", "reward": 800},
	{"id": "champion", "name": "APEX CHAMPION", "desc": "Win the APEX Cup.", "reward": 2000},
	{"id": "collector", "name": "COLLECTOR", "desc": "Own every car in the garage.", "reward": 1000},
	{"id": "endless_10", "name": "ROAD WARRIOR", "desc": "Drive 10 km in one Endless run.", "reward": 700},
	{"id": "world_tour", "name": "WORLD TOUR", "desc": "Drive on all six tracks.", "reward": 600},
	{"id": "gold_lap", "name": "GOLD LAP", "desc": "Beat a track's par lap in Time Attack.", "reward": 500},
	{"id": "score_50k", "name": "HIGH ROLLER", "desc": "Score 50,000 in a single run.", "reward": 600},
]


static func find(id: String) -> Dictionary:
	for a in LIST:
		if a["id"] == id:
			return a
	return {}


## Returns ids newly earned by this result. Does not mutate progress.
static func evaluate(result: Dictionary, progress: Dictionary) -> PackedStringArray:
	var got: Dictionary = progress["achievements"]
	var stats: Dictionary = progress["stats"]
	var earned: PackedStringArray = PackedStringArray()
	var checks := {
		"first_win": result.get("mode", "") == Const.MODE_ARCADE and int(result.get("position", 99)) == 1 and bool(result.get("finished", false)),
		"podium_5": int(stats["podiums"]) >= 5,
		"drift_5": float(result.get("max_drift", 0.0)) >= 5.0 or float(stats["max_drift"]) >= 5.0,
		"drift_12": float(result.get("max_drift", 0.0)) >= 12.0 or float(stats["max_drift"]) >= 12.0,
		"speed_300": float(stats["top_speed"]) >= 300.0,
		"clean_race": bool(result.get("finished", false)) and int(result.get("collisions", 1)) == 0 and result.get("mode", "") in [Const.MODE_ARCADE, Const.MODE_TIME_ATTACK],
		"overtake_50": int(stats["overtakes"]) >= 50,
		"near_100": int(stats["near_misses"]) >= 100,
		"distance_500": float(stats["distance_km"]) >= 500.0,
		"champion": bool(result.get("championship_won", false)),
		"collector": (progress["unlocked_cars"] as Array).size() >= Const.VEHICLE_IDS.size(),
		"endless_10": result.get("mode", "") == Const.MODE_ENDLESS and float(result.get("distance_km", 0.0)) >= 10.0,
		"world_tour": (stats["tracks_driven"] as Array).size() >= Const.TRACK_IDS.size(),
		"gold_lap": bool(result.get("gold_lap", false)),
		"score_50k": int(result.get("score", 0)) >= 50000,
	}
	for id in checks.keys():
		if checks[id] and not got.has(id):
			earned.append(id)
	return earned
