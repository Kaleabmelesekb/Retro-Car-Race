class_name ScoreSystem
extends RefCounted
## Arcade scoring: drifting (with a rising multiplier), near misses, overtakes, high speed and clean driving.
## Drift points stay "pending" until the drift is banked by leaving the slide cleanly; a collision loses them.

signal popup(text: String, color: Color)

var score: int = 0
var pending: float = 0.0              # drift points not yet banked
var multiplier: int = 1
var near_misses: int = 0
var overtakes: int = 0
var collisions: int = 0
var drift_total_time: float = 0.0
var max_drift: float = 0.0
var clean_time: float = 0.0
var top_speed: float = 0.0
var distance_km: float = 0.0
var combo_timer: float = 0.0
var near_chain: int = 0
var _speed_acc: float = 0.0
var _was_drifting: bool = false


func update(dt: float, r: Racer) -> void:
	top_speed = maxf(top_speed, r.speed)
	distance_km += r.speed * dt / 3600.0
	clean_time += dt
	combo_timer = maxf(0.0, combo_timer - dt)
	if combo_timer <= 0.0:
		near_chain = 0
	if r.drifting:
		drift_total_time += dt
		max_drift = maxf(max_drift, r.drift_time)
		multiplier = clampi(1 + int(r.drift_time / 1.2), 1, Const.DRIFT_MAX_MULT)
		pending += r.speed * dt * 1.4 * float(multiplier)
	elif _was_drifting:
		if pending > 0.0 and not r.offroad:
			var gain: int = int(pending)
			score += gain
			popup.emit("DRIFT +%d  x%d" % [gain, multiplier], Color(1.0, 0.85, 0.2))
		pending = 0.0
		multiplier = 1
	_was_drifting = r.drifting
	# speed bonus: every second above 200 km/h
	if r.speed > 200.0:
		_speed_acc += dt
		if _speed_acc >= 1.0:
			_speed_acc -= 1.0
			score += int((r.speed - 200.0) * 0.5)
	if clean_time > 15.0:
		clean_time = 0.0
		score += 500
		popup.emit("CLEAN DRIVING +500", Color(0.3, 1.0, 0.6))


func near_miss() -> void:
	near_misses += 1
	near_chain += 1
	combo_timer = 3.0
	var pts: int = 200 * mini(near_chain, 5)
	score += pts
	popup.emit("NEAR MISS +%d" % pts, Color(0.2, 0.95, 1.0))


func overtake() -> void:
	overtakes += 1
	score += 300
	popup.emit("OVERTAKE +300", Color(1.0, 0.45, 0.8))


func collision() -> void:
	collisions += 1
	if pending > 0.0:
		popup.emit("DRIFT LOST", Color(1.0, 0.3, 0.3))
	pending = 0.0
	multiplier = 1
	clean_time = 0.0
	near_chain = 0


func add(points: int, text: String, color: Color) -> void:
	score += points
	popup.emit(text, color)


func total() -> int:
	return score + int(pending)
