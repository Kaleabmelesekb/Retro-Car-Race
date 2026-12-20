class_name Actor
extends RefCounted
## Anything that sits on the road and is drawn as a sprite: the player, AI rivals and traffic.

var z: float = 0.0              # absolute distance along the road (world units, unbounded)
var x: float = 0.0              # lateral position in road units (-1 left edge .. +1 right edge)
var speed: float = 0.0          # km/h
var half_width: float = 0.13    # collision half width, road units
var steer_vis: float = -0.0     # -1..1 drives the sprite frame
var braking: bool = false
var frames: PackedInt32Array = PackedInt32Array()   # sprite ids: [c, l1, l2, r1, r2]
var display_name: String = ""
var mass: float = 1.0
var alive: bool = true          # traffic cars are recycled
var alpha: float = 1.0          # < 1 for the ghost car


func sprite_for_steer() -> int:
	if frames.size() < 5:
		return -1
	var s: float = steer_vis
	var a: float = absf(s)
	if a < 0.2:
		return frames[0]
	if s < 0.0:
		return frames[2] if a > 0.7 else frames[1]
	return frames[4] if a > 0.7 else frames[3]


## Resolves the 5 steering frames for a car model/paint, falling back when paint "b" lacks the extreme frames.
static func car_frames(model: String, paint: String) -> PackedInt32Array:
	SpriteAtlas.ensure_loaded()
	var base: String = "car_%s_%s_" % [model, paint]
	var c: int = SpriteAtlas.id_of(base + "c")
	var l1: int = _pick(base + "l1", c)
	var r1: int = _pick(base + "r1", c)
	var l2: int = _pick(base + "l2", l1)
	var r2: int = _pick(base + "r2", r1)
	return PackedInt32Array([c, l1, l2, r1, r2])


static func traffic_frames(kind: String, variant: String) -> PackedInt32Array:
	var id: int = SpriteAtlas.id_of("tr_%s_%s" % [kind, variant])
	return PackedInt32Array([id, id, id, id, id])


static func _pick(sprite_name: String, fallback: int) -> int:
	if SpriteAtlas.ids.has(sprite_name):
		return int(SpriteAtlas.ids[sprite_name])
	return fallback
