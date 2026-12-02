extends Node2D

## 主场景：把棋盘摆进 HUD 上下让出的战场，接上征兵，并提供截图钩子。
## 滚轮缩放 / 鼠标拖拽只作用棋盘；BGLayer 与 HUD 是 CanvasLayer，不跟着动。
## 拉伸是 canvas_items + expand：窗口不是 16:9 时可见区域比 1920×1080 宽或高，棋盘按实际可见区域居中。

const ZOOM_MIN := 0.5
const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.1
const DRAG_THRESH := 4.0  ## 超过此像素才算拖拽，否则留给点选

@onready var board: MapBoard = $Board
@onready var overlay: BoardOverlay = $Board/Overlay
@onready var hud: Hud = $HUD/HudRoot
@onready var units: DemoUnits = $Board/Units
@onready var spawns: SpawnMarks = $Board/SpawnMarks

var _zoom := 1.0
var _pan_button := -1
var _panning := false
var _pan_accum := Vector2.ZERO
var _view_size := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

static var _window_ready := false  ## 重新开始会重载场景；全屏只在首次进场时切，之后尊重设置面板里的选择


func _ready() -> void:
	if board.level == null:
		push_error("Main: 关卡没加载，检查 Board.level_path")
		return
	_enter_fullscreen()
	_layout()
	get_viewport().size_changed.connect(_on_view_resized)
	hud.set_wave(1, board.level.wave_total)
	hud.recruit_pressed.connect(_on_recruit)
	if OS.get_cmdline_user_args().has("--shot"):
		_capture.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_set_zoom(_zoom * ZOOM_STEP, get_global_mouse_position())
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_set_zoom(_zoom / ZOOM_STEP, get_global_mouse_position())
				get_viewport().set_input_as_handled()
			elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
				_pan_button = mb.button_index
				_panning = false
				_pan_accum = Vector2.ZERO
		else:
			if mb.button_index == _pan_button:
				_pan_button = -1
				_panning = false
				_pan_accum = Vector2.ZERO
	elif event is InputEventMouseMotion and _pan_button >= 0:
		var mm := event as InputEventMouseMotion
		_pan_accum += mm.relative
		if not _panning and _pan_accum.length() >= DRAG_THRESH:
			_panning = true
		if _panning:
			board.global_position += mm.relative
			get_viewport().set_input_as_handled()


func _set_zoom(z: float, pivot: Vector2) -> void:
	z = clampf(z, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(z, _zoom):
		return
	# 锚住光标下的棋盘点，缩放时画面不「跳开」
	var local := (pivot - board.global_position) / _zoom
	_zoom = z
	board.scale = Vector2(_zoom, _zoom)
	board.global_position = pivot - local * _zoom


func _layout() -> void:
	_zoom = 1.0
	board.scale = Vector2.ONE
	_pan_button = -1
	_panning = false
	_pan_accum = Vector2.ZERO
	_view_size = get_viewport_rect().size
	var field := Rect2(0, Hud.TOP_H, _view_size.x, _view_size.y - Hud.TOP_H - Hud.BOTTOM_H)
	var board_size := Vector2(board.level.cols * board.pitch, board.level.rows * board.pitch)
	board.position = (field.size - board_size) * 0.5 + field.position


## 进游戏即全屏；截图或 `-- --windowed` 时不切。
## 不写进 project.godot：那样引擎的 --resolution / --windowed 压不住，演示场景的截图 / GIF 都会变成全屏尺寸。
## 网页全屏要等玩家点击，见 DESIGN §2.19。
func _enter_fullscreen() -> void:
	if _window_ready:
		return
	_window_ready = true
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web") or args.has("--shot") or args.has("--windowed"):
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## 窗口变了：战场中心挪了多少，棋盘就跟着挪多少，保留玩家的缩放与拖拽
func _on_view_resized() -> void:
	var size := get_viewport_rect().size
	board.position += (size - _view_size) * 0.5
	_view_size = size


func _on_recruit() -> void:
	hud.recruit_bar.show_batch(Recruit.roll(_rng))


## 开发期截图：godot --path . -- --shot
func _capture() -> void:
	# 截图前回到 1×，避免缩放 / 拖拽进预览图
	_layout()
	# 预览不画选中框，只看棋盘、背景与 HUD
	overlay.set_process(false)
	overlay.hover_cell = Vector2i(-1, -1)
	overlay.selected_cell = Vector2i(-1, -1)
	overlay.queue_redraw()
	units.freeze_for_shot()
	if spawns != null:
		spawns.freeze_for_shot()
	# 征兵栏填一组固定的字，预览图每次一样
	_rng.seed = 19
	hud.recruit_bar.show_batch(Recruit.roll(_rng), false)

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../.docs/preview/map_grid_1920.png"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := img.save_png(out)
	print("[shot] %s %s err=%d" % [out, str(img.get_size()), err])
	get_tree().quit()
