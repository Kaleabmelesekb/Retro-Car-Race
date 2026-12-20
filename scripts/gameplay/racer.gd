class_name Racer
extends Actor
## A car taking part in the race (player or AI). Dynamics live in VehiclePhysics, decisions in AIDriver.

var vehicle: VehicleData = null
var is_player: bool = false
var personality: String = "balanced"
var skill: float = 0.8

# dynamics state
var lat_vel: float = 0.0        # lateral speed in road units / s
var drifting: bool = false
var drift_time: float = 0.0
var drift_dir: float = 0.0
var boost: float = 0.0          # remaining exit-boost seconds
var offroad: bool = false
var collide_cd: float = 0.0
var airborne_y: float = 0.0
var bounce: float = 0.0         # visual vertical bob

# race state
var grid_pos: int = 0
var lap: int = 1
var next_cp: int = 0
var finished: bool = false
var finish_time: float = 0.0
var rank: int = 1
var lap_start: float = 0.0
var best_lap: float = -1.0
var lap_times: Array = []
var race_dist: float = 0.0      # distance since the start line, used for ranking

# AI scratch
var ai_target_x: float = 0.0
var ai_lane_timer: float = 0.0
var ai_mistake: float = 0.0
var ai_mistake_dir: float = 0.0


func setup(v: VehicleData, paint_override: String = "") -> void:
	vehicle = v
	half_width = v.half_width
	mass = v.mass
	frames = Actor.car_frames(v.model, paint_override if paint_override != "" else v.paint)
