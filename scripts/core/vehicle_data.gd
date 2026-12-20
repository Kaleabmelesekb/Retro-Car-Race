class_name VehicleData
extends Resource
## Static description of a drivable car. Edit the .tres files in res://data/vehicles/.

@export var id: String = ""
@export var display_name: String = "UNNAMED"
@export var category: String = ""
@export_multiline var description: String = ""
@export var model: String = "aurelia"       # sprite family in the atlas: car_<model>_<paint>_<steer>
@export var paint: String = "a"
@export var engine: String = "aurelia"      # engine voice (assets/audio/engine/<engine>_low|high.wav)
@export var cost: int = 0                   # credits (0 = unlocked from the start)

# --- performance (real numbers used by VehicleDynamics)
@export var top_speed: float = 280.0        # km/h
@export_range(0.0, 1.0) var accel: float = 0.6         # 0..1 -> time to reach 90% top speed
@export_range(0.0, 1.0) var brake: float = 0.6         # 0..1 -> braking decel
@export_range(0.0, 1.0) var handling: float = 0.7      # 0..1 -> lateral authority and grip
@export_range(0.0, 1.0) var drift: float = 0.6         # 0..1 -> how easily it slides and how big the exit boost is
@export_range(0.0, 1.0) var offroad: float = 0.4       # 0..1 -> speed kept on the grass
@export var half_width: float = 0.13        # collision half width in road units (1.0 = road edge)
@export var mass: float = 1.0               # collision weight
@export var gears: int = 6

## UI bars, 0..1
func stat_speed() -> float:
	return clampf((top_speed - 200.0) / 150.0, 0.05, 1.0)


func stat_accel() -> float:
	return clampf(accel, 0.05, 1.0)


func stat_handling() -> float:
	return clampf(handling, 0.05, 1.0)


func stat_brake() -> float:
	return clampf(brake, 0.05, 1.0)


func stat_drift() -> float:
	return clampf(drift, 0.05, 1.0)
