extends Control
## Entry scene: warms caches, applies saved display settings, then opens the title screen.


func _ready() -> void:
	DisplaySettings.apply()
	SpriteAtlas.ensure_loaded()
	PixelFont.ensure_loaded()
	AudioManager.apply_volumes()
	await get_tree().process_frame
	# first scene change happens without the wipe: there is nothing to wipe away yet
	get_tree().change_scene_to_file.call_deferred(Const.SCENES["title"])
