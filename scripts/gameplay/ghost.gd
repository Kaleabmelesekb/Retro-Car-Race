class_name Ghost
extends RefCounted
## Records the player's lap at 10 Hz and replays a saved one as a translucent car.

const RATE := 10.0

var samples_z: Array = []   # lap-relative distance
var samples_x: Array = []
var model: String = "aurelia"
var paint: String = "a"
var _acc: float = 0.0
var _recording: bool = false
var frames: PackedInt32Array = PackedInt32Array()


func start_recording() -> void:
	samples_z = []
	samples_x = []
	_acc = 0.0
	_recording = true


func record(dt: float, lap_dist: float, x: float) -> void:
	if not _recording:
		return
	_acc += dt
	while _acc >= 1.0 / RATE:
		_acc -= 1.0 / RATE
		samples_z.append(snappedf(lap_dist, 1.0))
		samples_x.append(snappedf(x, 0.01))


func stop_recording() -> Dictionary:
	_recording = false
	return {"model": model, "paint": paint, "z": samples_z.duplicate(), "x": samples_x.duplicate()}


func load_from(d: Variant) -> bool:
	if not (d is Dictionary):
		return false
	var dd: Dictionary = d
	if not (dd.get("z") is Array) or not (dd.get("x") is Array):
		return false
	samples_z = dd["z"]
	samples_x = dd["x"]
	if samples_z.size() < 20 or samples_z.size() != samples_x.size():
		return false
	model = String(dd.get("model", "aurelia"))
	paint = String(dd.get("paint", "a"))
	frames = Actor.car_frames(model, "b" if paint == "a" else "a")
	return true


func duration() -> float:
	return float(samples_z.size()) / RATE


## Interpolated [lap distance, x] at time t seconds into the lap; (-1e9, 0) after the end.
func sample(t: float) -> Vector2:
	var f: float = t * RATE
	var i: int = int(f)
	if i < 0 or i >= samples_z.size() - 1:
		return Vector2(-1.0e9, 0.0)
	var u: float = f - float(i)
	return Vector2(lerpf(float(samples_z[i]), float(samples_z[i + 1]), u), lerpf(float(samples_x[i]), float(samples_x[i + 1]), u))


## Seconds into the lap at which the ghost reached lap distance `dist` (-1 if it never did).
func time_at(dist: float) -> float:
	for i in range(1, samples_z.size()):
		if float(samples_z[i]) >= dist:
			var a: float = float(samples_z[i - 1])
			var b: float = float(samples_z[i])
			var u: float = 0.0 if b <= a else (dist - a) / (b - a)
			return (float(i - 1) + u) / RATE
	return -1.0
