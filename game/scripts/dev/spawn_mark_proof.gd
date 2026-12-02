extends Node2D

## 敌方出生点 · 涂鸦贴纸动画规格图 / 实时预览。
##
## 交互运行：
##   godot --path game res://scenes/spawn_mark_proof.tscn
## 帧序规格图：
##   godot --path game --fullscreen res://scenes/spawn_mark_proof.tscn -- --strip
## GIF 帧序列：
##   godot --path game --resolution 960x540 res://scenes/spawn_mark_proof.tscn -- --gif

const FRAMES := 8
const FPS := 10.0

var _font: SystemFont
var _labels: Array = []
var _strip := false


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_strip = OS.get_cmdline_user_args().has("--strip")
	if _strip:
		_build_strip()
		_capture_png.call_deferred()
	elif OS.get_cmdline_user_args().has("--gif"):
		_build_live()
		_capture_gif.call_deferred()
	else:
		_build_live()


func _beach_pad(at: Vector2, scale: float) -> void:
	## 滩色垫底，模拟摆在 beach 格上。
	var pad := ColorRect.new()
	pad.color = Color("#e8d4c1")
	pad.size = Vector2(84, 84) * scale
	pad.position = at - pad.size * 0.5
	add_child(pad)


func _build_live() -> void:
	queue_redraw()
	_labels.append({"text": "敌方出生点 · 涂鸦传送阵", "pos": Vector2(80, 80), "size": 42, "alpha": 0.92})
	_labels.append({"text": "88 × 88 · 8 帧 · 10 fps · 同心歪圆 · 白描边 · 不垫白底格",
		"pos": Vector2(80, 140), "size": 22, "alpha": 0.55})

	var mark := SpawnMark.new()
	mark.scale = Vector2(4, 4)
	mark.position = Vector2(480, 400)
	_beach_pad(mark.position, 4.0)
	add_child(mark)
	mark.play()
	_labels.append({"text": "实时循环", "pos": Vector2(430, 560), "size": 24, "alpha": 0.7})

	# 右侧小一档对照
	var mark2 := SpawnMark.new()
	mark2.scale = Vector2(2, 2)
	mark2.position = Vector2(900, 400)
	_beach_pad(mark2.position, 2.0)
	add_child(mark2)
	mark2.play()
	_labels.append({"text": "2×（格面大致比例）", "pos": Vector2(820, 520), "size": 20, "alpha": 0.55})


func _build_strip() -> void:
	queue_redraw()
	_labels.append({"text": "敌方出生点 · 涂鸦传送阵 · 帧序", "pos": Vector2(70, 60), "size": 36, "alpha": 0.92})
	_labels.append({"text": "8 帧 · 10 fps · 环外扩淡出", "pos": Vector2(70, 110), "size": 20, "alpha": 0.5})
	for f in FRAMES:
		var x := 120.0 + f * 220.0
		var y := 420.0
		_beach_pad(Vector2(x, y), 3.0)
		var mark := SpawnMark.new()
		mark.scale = Vector2(3, 3)
		mark.position = Vector2(x, y)
		mark.freeze_at(f)
		add_child(mark)
		_labels.append({"text": "%d / %d" % [f + 1, FRAMES],
			"pos": Vector2(x - 28, y + 140), "size": 22, "alpha": 0.55})


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color("#efe6d2"))
	for item in _labels:
		draw_string(_font, item["pos"], item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(item["size"]), Color(0.12, 0.11, 0.09, float(item["alpha"])))


func _capture_png() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../.docs/preview/spawn_mark_strip.png")
	img.save_png(path)
	print("[strip] -> ", path)
	get_tree().quit()


func _capture_gif() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../.docs/preview/spawn_mark_gif_frames")
	DirAccess.make_dir_recursive_absolute(dir)
	# 约 1.5 个循环：6 帧 × 8 fps → 0.75 s/循环；录 90 帧 @60fps ≈ 1.5 循环
	for i in 90:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("frame_%04d.png" % i))
	print("[gif] 90 frames -> %s" % dir)
	get_tree().quit()
