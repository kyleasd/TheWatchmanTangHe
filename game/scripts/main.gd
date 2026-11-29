extends Node2D

## 主场景：把棋盘摆进顶栏与底栏之间的战场，接上悬停读数，并提供截图钩子。

const DESIGN := Vector2(1920, 1080)
const TOP_H := 72.0
const BOTTOM_H := 96.0

@onready var board: MapBoard = $Board
@onready var overlay: BoardOverlay = $Board/Overlay
@onready var hud: GameHud = $HUD/HudRoot
@onready var units: DemoUnits = $Board/Units


func _ready() -> void:
	if board.level == null:
		push_error("Main: 关卡没加载，检查 Board.level_path")
		return
	_layout()
	hud.level = board.level
	overlay.cell_focused.connect(_on_cell_focused)
	if OS.get_cmdline_user_args().has("--shot"):
		_capture.call_deferred()


func _layout() -> void:
	var field := Rect2(0, TOP_H, DESIGN.x, DESIGN.y - TOP_H - BOTTOM_H)
	var board_size := Vector2(board.level.cols * board.pitch, board.level.rows * board.pitch)
	board.position = (field.size - board_size) * 0.5 + field.position


func _on_cell_focused(c: Vector2i) -> void:
	hud.focus_text = board.level.describe(c)
	hud.queue_redraw()


## 开发期截图：godot --path . --fullscreen -- --shot [--breach]
func _capture() -> void:
	var breach := OS.get_cmdline_user_args().has("--breach")
	if breach:
		board.level.break_segment(5)
		board.queue_redraw()

	var focus := Vector2i(10, 5)  # 东墙受伤段
	if not breach:
		focus = board.level.gates[1]["cell"]  # 东门
	overlay.set_process(false)
	overlay.hover_cell = focus
	overlay.selected_cell = focus
	overlay.queue_redraw()
	hud.focus_text = board.level.describe(focus)
	hud.queue_redraw()
	units.freeze_for_shot()

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var img := get_viewport().get_texture().get_image()
	var name := "map_grid_breach_1920.png" if breach else "map_grid_1920.png"
	var out := ProjectSettings.globalize_path("res://") + "../.docs/preview/" + name
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := img.save_png(out)
	print("[shot] %s %s err=%d" % [out, str(img.get_size()), err])
	get_tree().quit()
