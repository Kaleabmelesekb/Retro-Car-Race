extends Node
## Global session state: data registries (vehicles / tracks / cup), current selections, scene routing and unlock helpers.

signal selection_changed

var mode: String = Const.MODE_ARCADE
var car_id: String = "aurelia"
var track_id: String = "coast"
var last_result: Dictionary = {}     # result of the race that just ended (read by the results screen)
var last_summary: Dictionary = {}    # rewards summary produced by Progression

var vehicles: Dictionary = {}        # id -> VehicleData
var tracks: Dictionary = {}          # id -> TrackData
var championship: ChampionshipData = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_data()
	car_id = String(SaveManager.progress.get("selected_car", "aurelia"))
	track_id = String(SaveManager.progress.get("selected_track", "coast"))
	if not vehicles.has(car_id):
		car_id = "aurelia"
	if not tracks.has(track_id):
		track_id = "coast"


func _load_data() -> void:
	for id in Const.VEHICLE_IDS:
		var res: Resource = load("res://data/vehicles/%s.tres" % id)
		if res is VehicleData:
			vehicles[id] = res
		else:
			push_error("GameState: failed to load vehicle '%s'" % id)
			var v: VehicleData = VehicleData.new()
			v.id = id
			v.display_name = id.to_upper()
			v.model = id
			v.engine = id
			vehicles[id] = v
	for id in Const.TRACK_IDS:
		var res: Resource = load("res://data/tracks/%s.tres" % id)
		if res is TrackData:
			tracks[id] = res
		else:
			push_error("GameState: failed to load track '%s'" % id)
			var t: TrackData = TrackData.new()
			t.id = id
			t.display_name = id.to_upper()
			t.environment = id
			t.layout = "S 200; C 100 3; S 200; C 100 -3; S 100"
			tracks[id] = t
	var cup: Resource = load("res://data/championships/%s.tres" % Const.CHAMPIONSHIP_ID)
	if cup is ChampionshipData:
		championship = cup
	else:
		push_error("GameState: failed to load championship")
		championship = ChampionshipData.new()
		championship.track_ids = Const.TRACK_IDS


# ------------------------------------------------------------------ lookups
func get_vehicle(id: String) -> VehicleData:
	return vehicles.get(id, vehicles.get("aurelia")) as VehicleData


func get_track(id: String) -> TrackData:
	return tracks.get(id, tracks.get("coast")) as TrackData


func selected_vehicle() -> VehicleData:
	return get_vehicle(car_id)


func selected_track() -> TrackData:
	return get_track(track_id)


func is_car_unlocked(id: String) -> bool:
	return (SaveManager.progress["unlocked_cars"] as Array).has(id)


func is_track_unlocked(id: String) -> bool:
	return (SaveManager.progress["unlocked_tracks"] as Array).has(id)


func credits() -> int:
	return int(SaveManager.progress["credits"])


func select_car(id: String) -> void:
	if vehicles.has(id) and is_car_unlocked(id):
		car_id = id
		SaveManager.progress["selected_car"] = id
		SaveManager.request_save_progress()
		selection_changed.emit()


func select_track(id: String) -> void:
	if tracks.has(id) and is_track_unlocked(id):
		track_id = id
		SaveManager.progress["selected_track"] = id
		SaveManager.request_save_progress()
		selection_changed.emit()


## Returns true when the purchase succeeded.
func buy_car(id: String) -> bool:
	if not vehicles.has(id) or is_car_unlocked(id):
		return false
	var cost: int = get_vehicle(id).cost
	if credits() < cost:
		return false
	SaveManager.progress["credits"] = credits() - cost
	(SaveManager.progress["unlocked_cars"] as Array).append(id)
	var earned: PackedStringArray = Achievements.evaluate({}, SaveManager.progress)
	for a in earned:
		SaveManager.progress["achievements"][a] = true
		SaveManager.progress["credits"] = credits() + int(Achievements.find(a).get("reward", 0))
	SaveManager.request_save_progress()
	return true


func record_for(track: String) -> Dictionary:
	var rec: Dictionary = SaveManager.progress["records"]
	if rec.has(track):
		return rec[track]
	return {"best_lap": 0.0, "best_race": 0.0, "best_score": 0, "best_pos": 0}


## Arcade: index (0..5) of the next championship race the player is on.
func cup_race_index() -> int:
	return clampi(int(SaveManager.progress["championship"]["race"]), 0, Const.TRACK_IDS.size() - 1)


# ------------------------------------------------------------------ flow
func go(scene_key: String) -> void:
	var path: String = Const.SCENES.get(scene_key, "")
	if path == "":
		push_error("GameState.go: unknown scene key '%s'" % scene_key)
		return
	get_tree().paused = false
	SceneFader.change_scene(path)


func start_race(new_mode: String, track: String = "") -> void:
	mode = new_mode
	if track != "":
		track_id = track
	go("race")


## Called by the race when it ends. Stores the result, applies progression and opens the results screen.
func finish_race(result: Dictionary) -> void:
	last_result = result
	last_summary = Progression.apply_result(result, SaveManager.progress)
	SaveManager.request_save_progress()
	SaveManager.flush()
	go("results")
