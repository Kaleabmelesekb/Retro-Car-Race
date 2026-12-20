class_name Const
extends RefCounted
## Project-wide constants. Gameplay tuning that is not per-vehicle / per-track lives here.

const GAME_NAME := "APEX '89"
const TAGLINE := "THE ROAD NEVER ENDS."
const VERSION := "1.0.0"

const BASE_W := 640
const BASE_H := 360

# --- game modes
const MODE_ARCADE := "arcade"
const MODE_TIME_ATTACK := "time_attack"
const MODE_ENDLESS := "endless"
const MODE_FREE_DRIVE := "free_drive"

# --- pseudo-3D road geometry (world units)
const SEG_LEN := 200.0           # length of one road segment
const ROAD_HALF := 1300.0        # half road width; lateral position x = +-1 is the road edge
const LANES := 4
const CAM_HEIGHT := 1000.0
const FOV_DEG := 100.0
const CAM_DEPTH := 0.8391        # 1 / tan(FOV / 2)
const CAM_BEHIND := 1400.0       # camera trails the player by this many world units
const LINE_SEG := 40             # segment index of the start/finish line
const DRAW_SEGS := 240           # default draw distance in segments
const RUMBLE_LEN := 3            # segments per light/dark band
const HORIZON_RATIO := 0.40      # horizon height as a fraction of screen height
const UNITS_PER_KMH := 36.0      # world units travelled per second per km/h
const PX_UNIT := 6.5             # world units per sprite pixel at sprite scale 1.0

# --- driving feel
const OFFROAD_X := 1.0
const DRIFT_MAX_MULT := 8
const COLLISION_COOLDOWN := 0.7
const NEAR_MISS_DIST := 0.34     # lateral gap (road units) that counts as a near miss
const NEAR_MISS_MIN_KMH := 110.0

# --- race
const GRID_GAP_SEGS := 8
const COUNTDOWN_SECS := 3
const MAX_RACERS := 8
const CHECKPOINTS_PER_LAP := 4

# --- file paths
const ATLAS_PATH := "res://assets/sprites/atlas.png"
const FONT_PATH := "res://assets/fonts/pixel_font.png"
const LOGO_PATH := "res://assets/ui/logo.png"

const SCENES := {
	"boot": "res://scenes/boot.tscn",
	"title": "res://scenes/menus/title.tscn",
	"mode_select": "res://scenes/menus/mode_select.tscn",
	"garage": "res://scenes/menus/garage.tscn",
	"track_select": "res://scenes/menus/track_select.tscn",
	"settings": "res://scenes/menus/settings.tscn",
	"records": "res://scenes/menus/records.tscn",
	"credits": "res://scenes/menus/credits.tscn",
	"results": "res://scenes/menus/results.tscn",
	"race": "res://scenes/racing/race.tscn",
}

const VEHICLE_IDS: PackedStringArray = ["aurelia", "hikari", "wisp", "ridge", "thunder", "vortex"]
const TRACK_IDS: PackedStringArray = ["coast", "alpine", "neon", "desert", "country", "midnight"]
const CHAMPIONSHIP_ID := "apex_cup"


static func mode_title(mode: String) -> String:
	match mode:
		MODE_ARCADE:
			return "ARCADE"
		MODE_TIME_ATTACK:
			return "TIME ATTACK"
		MODE_ENDLESS:
			return "ENDLESS HIGHWAY"
		MODE_FREE_DRIVE:
			return "FREE DRIVE"
	return mode.to_upper()


static func fmt_time(secs: float) -> String:
	if secs <= 0.0 or is_inf(secs) or is_nan(secs):
		return "--:--.--"
	var total_cs: int = int(round(secs * 100.0))
	var m: int = total_cs / 6000
	var s: int = (total_cs / 100) % 60
	var cs: int = total_cs % 100
	return "%d:%02d.%02d" % [m, s, cs]


static func fmt_int(v: int) -> String:
	var s: String = str(absi(v))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if v < 0 else "") + out
