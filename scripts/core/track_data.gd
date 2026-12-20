class_name TrackData
extends Resource
## Static description of a circuit. The road is described by a compact layout string (see Road.build_layout).

@export var id: String = ""
@export var display_name: String = "TRACK"
@export var subtitle: String = ""
@export_multiline var description: String = ""
@export var environment: String = "coast"   # key into Environments
@export_multiline var layout: String = ""
@export var laps: int = 3
@export var rivals: int = 7
@export_range(0.0, 1.0) var traffic: float = 0.0
@export_range(1, 5) var difficulty: int = 1
@export var par_lap_time: float = 70.0      # seconds, used for medal thresholds in Time Attack
@export var scenery_seed: int = 1
@export var music: String = "coast"
@export var unlock_after: String = ""       # track id that must be podiumed in Arcade first ("" = open)
