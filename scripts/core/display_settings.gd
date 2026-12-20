class_name DisplaySettings
extends RefCounted
## Applies window / fullscreen settings on desktop. All of it is a no-op on mobile.

const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]


static func is_desktop() -> bool:
	return not (OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web"))


static func available_sizes() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var screen: Vector2i = DisplayServer.screen_get_size()
	for s in WINDOW_SIZES:
		if s.x <= screen.x and s.y <= screen.y:
			out.append(s)
	if out.is_empty():
		out.append(WINDOW_SIZES[0])
	return out


static func apply() -> void:
	if not is_desktop():
		return
	var fullscreen: bool = bool(SaveManager.settings.get("fullscreen", false))
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var sizes: Array[Vector2i] = available_sizes()
	var idx: int = clampi(int(SaveManager.settings.get("window_size", 0)), 0, sizes.size() - 1)
	var size: Vector2i = sizes[idx]
	DisplayServer.window_set_size(size)
	var screen: Vector2i = DisplayServer.screen_get_size()
	DisplayServer.window_set_position((screen - size) / 2)
