extends CanvasLayer
## Retro "blinds" wipe used for every scene change.

const COVER_TIME := 0.28

var progress: float = 0.0:
	set(v):
		progress = v
		if _wipe != null:
			_wipe.progress = v
			_wipe.queue_redraw()

var _wipe: Wipe = null
var _busy: bool = false


class Wipe extends Control:
	var progress: float = 0.0
	const ROW_H := 18.0

	func _draw() -> void:
		if progress <= 0.001:
			return
		var rows: int = int(ceil(size.y / ROW_H))
		for i in rows:
			var delay: float = float(i) / float(rows) * 0.45
			var p: float = clampf((progress - delay) / 0.55, 0.0, 1.0)
			p = p * p * (3.0 - 2.0 * p)
			if p <= 0.0:
				continue
			var y: float = i * ROW_H
			var w: float = size.x * p
			var from_left: bool = i % 2 == 0
			var x0: float = 0.0 if from_left else size.x - w
			draw_rect(Rect2(x0, y, w, ROW_H + 1.0), Palette.MIDNIGHT)
			var edge_x: float = x0 + w - 5.0 if from_left else x0
			var col: Color = Palette.MAGENTA if i % 4 < 2 else Palette.CYAN
			if p < 1.0:
				draw_rect(Rect2(edge_x, y, 5.0, ROW_H + 1.0), col)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wipe = Wipe.new()
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wipe)


func is_busy() -> bool:
	return _busy


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	_wipe.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = create_tween()
	tw.tween_property(self, "progress", 1.0, COVER_TIME)
	await tw.finished
	var err: int = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneFader: change_scene_to_file(%s) failed with error %d" % [path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2: Tween = create_tween()
	tw2.tween_property(self, "progress", 0.0, COVER_TIME)
	await tw2.finished
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
