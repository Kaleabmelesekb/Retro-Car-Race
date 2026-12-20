class_name Traffic
extends RefCounted
## Ambient traffic: cars that keep to their lane, hold distance to each other and politely dodge a fast car behind them.

class TrafficCar extends Actor:
	var lane_x: float = 0.25
	var target_x: float = 0.25
	var cruise: float = 70.0
	var last_dz: float = 1.0
	var near_scored: bool = false
	var hit: bool = false

const LANE_X := [-0.75, -0.25, 0.25, 0.75]
const KINDS := ["sedan", "hatch", "van", "truck"]
const VARIANTS := ["a", "b", "c", "d"]

var cars: Array = []
var density: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var spawn_ahead_min: float = 110.0   # segments
var spawn_ahead_max: float = 200.0
var enabled: bool = true


func setup(d: float, seed_value: int) -> void:
	density = clampf(d, 0.0, 1.5)
	rng.seed = seed_value
	cars.clear()


func target_count() -> int:
	return int(round(density * 26.0))


func update(dt: float, player: Racer, road: Road) -> void:
	if not enabled or density <= 0.0:
		return
	# recycle
	for c in cars:
		var car: TrafficCar = c
		if car.z < player.z - 40.0 * Const.SEG_LEN or car.z > player.z + (spawn_ahead_max + 60.0) * Const.SEG_LEN:
			car.alive = false
	var keep: Array = []
	for c in cars:
		if (c as TrafficCar).alive:
			keep.append(c)
	cars = keep
	# spawn
	var guard: int = 0
	while cars.size() < target_count() and guard < 3:
		guard += 1
		_spawn(player, road)
	# behaviour
	for c in cars:
		var car: TrafficCar = c
		var ahead: TrafficCar = _nearest_ahead(car)
		var want: float = car.cruise
		if ahead != null and ahead.z - car.z < 1800.0:
			want = minf(want, ahead.speed)
		car.speed = lerpf(car.speed, want, clampf(1.5 * dt, 0.0, 1.0))
		car.braking = car.speed < want - 3.0 or (ahead != null and ahead.z - car.z < 900.0)
		# dodge a fast player closing in from behind in the same lane
		var gap: float = car.z - player.z
		if gap > 0.0 and gap < 5200.0 and player.speed > car.speed + 40.0 and absf(player.x - car.x) < 0.3:
			var dir: float = 1.0 if car.x >= player.x else -1.0
			var nx: float = car.lane_x + dir * 0.5
			if absf(nx) <= 0.8 and not _lane_blocked(car, nx):
				car.target_x = nx
		car.x = move_toward(car.x, car.target_x, 0.55 * dt)
		car.steer_vis = clampf((car.target_x - car.x) * 4.0, -1.0, 1.0)
		car.z += car.speed * Const.UNITS_PER_KMH * dt
		if absf(car.x - car.target_x) < 0.01:
			car.lane_x = car.target_x


func _nearest_ahead(car: TrafficCar) -> TrafficCar:
	var best: TrafficCar = null
	var best_d: float = 1.0e9
	for c in cars:
		var o: TrafficCar = c
		if o == car:
			continue
		var d: float = o.z - car.z
		if d > 0.0 and d < best_d and absf(o.x - car.x) < 0.3:
			best_d = d
			best = o
	return best


func _lane_blocked(car: TrafficCar, nx: float) -> bool:
	for c in cars:
		var o: TrafficCar = c
		if o != car and absf(o.x - nx) < 0.3 and absf(o.z - car.z) < 1800.0:
			return true
	return false


func _spawn(player: Racer, road: Road) -> void:
	var lane: int = rng.randi_range(0, 3)
	var lx: float = float(LANE_X[lane])
	var seg: float = rng.randf_range(spawn_ahead_min, spawn_ahead_max)
	var z: float = player.z + seg * Const.SEG_LEN
	for c in cars:
		var o: TrafficCar = c
		if absf(o.x - lx) < 0.3 and absf(o.z - z) < 3000.0:
			return
	var car: TrafficCar = TrafficCar.new()
	var kind: String = String(KINDS[rng.randi() % KINDS.size()])
	var variant: String = String(VARIANTS[rng.randi() % VARIANTS.size()])
	car.frames = Actor.traffic_frames(kind, variant)
	car.z = z
	car.x = lx
	car.lane_x = lx
	car.target_x = lx
	# left lanes are the fast ones
	car.cruise = rng.randf_range(55.0, 80.0) + float(3 - lane) * 9.0 + (0.0 if kind != "truck" else -12.0)
	car.speed = car.cruise
	car.half_width = 0.17 if kind == "truck" else 0.12
	car.mass = 1.6 if kind == "truck" else 1.0
	car.display_name = kind
	cars.append(car)
