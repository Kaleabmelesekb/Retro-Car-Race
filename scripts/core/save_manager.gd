extends Node
## Persistent settings + progress. JSON files in user://, written atomically (tmp -> rename) with a .bak fallback.
## Corrupt / missing / partial files never crash the game: values are merged over defaults with type checks.

signal settings_changed
signal progress_changed

const SETTINGS_PATH := "user://apex89_settings.json"
const PROGRESS_PATH := "user://apex89_progress.json"
const SAVE_VERSION := 1
const SAVE_DELAY := 0.75

var settings: Dictionary = {}
var progress: Dictionary = {}

var _settings_dirty: bool = false
var _progress_dirty: bool = false
var _timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_all()


func _process(delta: float) -> void:
	if _settings_dirty or _progress_dirty:
		_timer -= delta
		if _timer <= 0.0:
			flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_PREDELETE:
		flush()


# ------------------------------------------------------------------ defaults
static func default_settings() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"master": 0.8,
		"music": 0.7,
		"sfx": 0.9,
		"fullscreen": false,
		"window_size": 0,           # index into Display.WINDOW_SIZES
		"quality": 2,               # 0 low, 1 medium, 2 high
		"steer_sens": 1.0,
		"shake": 1.0,
		"speed_unit": 0,            # 0 km/h, 1 mph
		"show_fps": false,
		"touch_mode": 0,            # 0 auto, 1 always, 2 never
		"touch_sens": 1.0,
		"touch_size": 1.0,
		"touch_opacity": 0.6,
		"bindings": {},             # action -> [physical keycodes]
	}


static func default_progress() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"credits": 0,
		"unlocked_cars": ["aurelia", "hikari"],
		"unlocked_tracks": ["coast"],
		"selected_car": "aurelia",
		"selected_track": "coast",
		"championship": {"race": 0, "standings": {}, "history": [], "completed": 0},
		"records": {},              # track_id -> {best_lap, best_race, best_score, best_pos}
		"endless": {"best_score": 0, "best_distance": 0.0, "runs": 0},
		"ghosts": {},               # track_id -> {time, car, samples:[z, x, ...]}
		"stats": {
			"distance_km": 0.0, "time_s": 0.0, "races": 0, "wins": 0, "podiums": 0,
			"drift_time": 0.0, "max_drift": 0.0, "overtakes": 0, "near_misses": 0,
			"collisions": 0, "top_speed": 0.0, "best_score": 0, "tracks_driven": [],
		},
		"achievements": {},         # id -> true
	}


# ------------------------------------------------------------------ load / save
func load_all() -> void:
	settings = _load_file(SETTINGS_PATH, default_settings())
	progress = _load_file(PROGRESS_PATH, default_progress())
	_sanitize_progress()


func _load_file(path: String, defaults: Dictionary) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var f: FileAccess = FileAccess.open(candidate, FileAccess.READ)
		if f == null:
			push_warning("SaveManager: could not open %s" % candidate)
			continue
		var text: String = f.get_as_text()
		f.close()
		var json: JSON = JSON.new()
		var err: int = json.parse(text)
		if err != OK or typeof(json.data) != TYPE_DICTIONARY:
			push_warning("SaveManager: %s is corrupt (line %d: %s)%s" % [candidate, json.get_error_line(), json.get_error_message(), ", trying backup" if candidate == path else ""])
			continue
		return _merge(defaults, json.data)
	return defaults


## Copies values from `loaded` into a deep copy of `defaults`, keeping only entries whose JSON type matches the default.
static func _merge(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var out: Dictionary = defaults.duplicate(true)
	for key in defaults.keys():
		if not loaded.has(key):
			continue
		var d: Variant = defaults[key]
		var l: Variant = loaded[key]
		var dt: int = typeof(d)
		var lt: int = typeof(l)
		if dt == TYPE_DICTIONARY and lt == TYPE_DICTIONARY:
			var dd: Dictionary = d
			if dd.is_empty():
				out[key] = (l as Dictionary).duplicate(true)  # free-form dictionary
			else:
				out[key] = _merge(dd, l)
		elif dt == TYPE_ARRAY and lt == TYPE_ARRAY:
			out[key] = (l as Array).duplicate(true)
		elif (dt == TYPE_FLOAT or dt == TYPE_INT) and (lt == TYPE_FLOAT or lt == TYPE_INT):
			out[key] = float(l) if dt == TYPE_FLOAT else int(l)
		elif dt == lt:
			out[key] = l
	return out


func _sanitize_progress() -> void:
	# make sure the starter content is always available and selections are valid
	for c in ["aurelia", "hikari"]:
		if not (progress["unlocked_cars"] as Array).has(c):
			(progress["unlocked_cars"] as Array).append(c)
	if not (progress["unlocked_tracks"] as Array).has("coast"):
		(progress["unlocked_tracks"] as Array).append("coast")
	if not (progress["unlocked_cars"] as Array).has(progress["selected_car"]):
		progress["selected_car"] = "aurelia"
	if not (progress["unlocked_tracks"] as Array).has(progress["selected_track"]):
		progress["selected_track"] = "coast"
	progress["credits"] = maxi(0, int(progress["credits"]))


func _write_file(path: String, data: Dictionary) -> bool:
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: cannot write %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		var cp: int = DirAccess.copy_absolute(path, path + ".bak")
		if cp != OK:
			push_warning("SaveManager: could not refresh backup for %s (error %d)" % [path, cp])
	var rn: int = DirAccess.rename_absolute(tmp, path)
	if rn != OK:
		# some platforms refuse to rename over an existing file
		DirAccess.remove_absolute(path)
		rn = DirAccess.rename_absolute(tmp, path)
	if rn != OK:
		push_error("SaveManager: could not move %s into place (error %d)" % [tmp, rn])
		return false
	return true


func flush() -> void:
	if _settings_dirty:
		_settings_dirty = not _write_file(SETTINGS_PATH, settings)
	if _progress_dirty:
		_progress_dirty = not _write_file(PROGRESS_PATH, progress)
	_timer = SAVE_DELAY


func request_save_settings() -> void:
	_settings_dirty = true
	_timer = SAVE_DELAY
	settings_changed.emit()


func request_save_progress() -> void:
	_progress_dirty = true
	_timer = SAVE_DELAY
	progress_changed.emit()


# ------------------------------------------------------------------ convenience
func get_setting(key: String, fallback: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	var d: Variant = default_settings().get(key)
	return fallback if d == null else d


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	request_save_settings()


func reset_settings() -> void:
	settings = default_settings()
	request_save_settings()


func reset_progress() -> void:
	progress = default_progress()
	request_save_progress()
	flush()


func is_touch_enabled() -> bool:
	var mode: int = int(settings.get("touch_mode", 0))
	if mode == 1:
		return true
	if mode == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("android") or OS.has_feature("ios")
