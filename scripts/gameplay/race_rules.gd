class_name RaceRules
extends RefCounted
## Laps, checkpoints, finishing and live positions. Distances are measured from the start line along the road.

var road: Road = null
var total_laps: int = 3
var racers: Array = []            # Array[Racer]
var clock: float = 0.0
var events: Array = []            # per-update list of {type, racer, ...}
var finish_order: Array = []
var circuit: bool = true


func setup(r: Road, laps: int, list: Array, is_circuit: bool) -> void:
	road = r
	total_laps = maxi(1, laps)
	racers = list
	circuit = is_circuit
	for a in racers:
		var rc: Racer = a
		rc.lap = 1
		rc.next_cp = 0
		rc.finished = false
		rc.lap_start = 0.0
		rc.lap_times = []
		rc.best_lap = -1.0


func update(dt: float, running: bool) -> void:
	events.clear()
	if running:
		clock += dt
	if not circuit:
		for a in racers:
			(a as Racer).race_dist = (a as Racer).z - road.line_z()
		_rank()
		return
	var n_cp: int = Const.CHECKPOINTS_PER_LAP
	var seg_len: float = road.length / float(n_cp)
	for a in racers:
		var r: Racer = a
		r.race_dist = r.z - road.line_z()
		if r.finished:
			continue
		while r.race_dist >= float(r.next_cp + 1) * seg_len:
			var m: int = r.next_cp
			r.next_cp += 1
			if (m + 1) % n_cp == 0:
				var lap_time: float = clock - r.lap_start
				r.lap_times.append(lap_time)
				if r.best_lap < 0.0 or lap_time < r.best_lap:
					r.best_lap = lap_time
				r.lap_start = clock
				if r.lap >= total_laps:
					r.finished = true
					r.finish_time = clock
					finish_order.append(r)
					events.append({"type": "finish", "racer": r, "time": clock, "lap_time": lap_time})
					break
				r.lap += 1
				events.append({"type": "lap", "racer": r, "lap": r.lap, "lap_time": lap_time})
			else:
				events.append({"type": "checkpoint", "racer": r, "index": m % n_cp + 1, "time": clock - r.lap_start})
	_rank()


func _rank() -> void:
	var order: Array = racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool:
		if a.finished != b.finished:
			return a.finished
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		return a.race_dist > b.race_dist)
	for i in order.size():
		(order[i] as Racer).rank = i + 1


func ranked() -> Array:
	var order: Array = racers.duplicate()
	order.sort_custom(func(a: Racer, b: Racer) -> bool: return a.rank < b.rank)
	return order


func lap_progress(r: Racer) -> float:
	if road.length <= 0.0:
		return 0.0
	return clampf(fposmod(r.race_dist, road.length) / road.length, 0.0, 1.0)


func all_finished() -> bool:
	for a in racers:
		if not (a as Racer).finished:
			return false
	return true
