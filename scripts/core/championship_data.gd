class_name ChampionshipData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var track_ids: PackedStringArray = PackedStringArray()
@export var points: PackedInt32Array = PackedInt32Array([10, 8, 6, 5, 4, 3, 2, 1])
@export var reward_car: String = ""
@export var reward_credits: int = 5000
@export var win_bonus_credits: int = 1500
