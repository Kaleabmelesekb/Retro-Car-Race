class_name Rivals
extends RefCounted
## The fixed roster of AI drivers. Each has a personality that changes how they drive (see ai_driver.gd).

const PERSONALITIES := ["aggressive", "defensive", "balanced", "speed"]

const ROSTER := [
	{"name": "RAVEN", "personality": "aggressive", "model": "thunder", "paint": "b", "skill": 0.93},
	{"name": "KIRA", "personality": "speed", "model": "hikari", "paint": "b", "skill": 0.95},
	{"name": "MAX", "personality": "balanced", "model": "aurelia", "paint": "b", "skill": 0.91},
	{"name": "DUKE", "personality": "defensive", "model": "ridge", "paint": "b", "skill": 0.90},
	{"name": "NOVA", "personality": "speed", "model": "vortex", "paint": "b", "skill": 0.92},
	{"name": "JUNO", "personality": "balanced", "model": "wisp", "paint": "b", "skill": 0.92},
	{"name": "SOL", "personality": "defensive", "model": "aurelia", "paint": "a", "skill": 0.89},
]
