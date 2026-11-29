extends Node2D

## 兵的四套动画：待机 / 走路 / 攻击 / 死亡（DESIGN §2.24）。
##
## 交互运行：显示四个实时循环的面板。
##   godot --path game res://scenes/bing_anim_proof.tscn
## 帧序规格图：
##   godot --path game --fullscreen res://scenes/bing_anim_proof.tscn -- --strip
## 动画 GIF 帧序列（960×540）：
##   godot --path game --resolution 960x540 res://scenes/bing_anim_proof.tscn -- --gif

const TILE_PAPER := preload("res://art/tile/tile_paper.png")
const MI_GRID := preload("res://art/tile/mi_grid.png")
const TILE_GLYPH := preload("res://art/tile/bing_glyph.png")
const BING_WEAPON := preload("res://art/tile/bing_weapon.png")

const STATES := [
	{"key": "idle", "name": "待机", "frames": 2, "fps": 2.0, "short": "循环", "note": "循环 · 呼吸 1 px"},
	{"key": "walk", "name": "走路", "frames": 4, "fps": 6.0, "short": "循环", "note": "循环 · 跨步起伏"},
	{"key": "attack", "name": "攻击", "frames": 3, "fps": 12.0, "short": "一次 → 待机", "note": "一次 → 待机 · 后缩 / 前探 / 收势"},
	{"key": "death", "name": "死亡", "frames": 4, "fps": 8.0, "short": "一次 → 停最后一帧", "note": "一次 → 停最后一帧 · 倾倒淡出"},
]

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


func _build_live() -> void:
	queue_redraw()
	for i in STATES.size():
		var info: Dictionary = STATES[i]
		var x := 300.0 + i * 400.0
		var token := UnitToken.new()
		token.setup(TILE_PAPER, MI_GRID, TILE_GLYPH, 2, 2)
		token.weapon = "spear"
		token.weapon_texture = BING_WEAPON
		token.scale = Vector2(3, 3)
		token.position = Vector2(x, 560)
		add_child(token)
		token.play(info["key"])
		_labels.append({"text": info["name"], "pos": Vector2(x - 54, 400), "size": 38, "alpha": 0.9})
		_labels.append({"text": "%d 帧 · %s fps" % [int(info["frames"]), str(info["fps"]).replace(".0", "")],
			"pos": Vector2(x - 70, 760), "size": 20, "alpha": 0.55})
		_labels.append({"text": info["note"], "pos": Vector2(x - 110, 792), "size": 18, "alpha": 0.45})
		if info["key"] == "attack":
			_loop_attack(token)
		elif info["key"] == "death":
			_loop_death(token)


func _build_strip() -> void:
	queue_redraw()
	var row_y := [300.0, 500.0, 700.0, 900.0]
	for i in STATES.size():
		var info: Dictionary = STATES[i]
		var y: float = row_y[i]
		_labels.append({"text": info["name"], "pos": Vector2(70, y + 6), "size": 32, "alpha": 0.9})
		_labels.append({"text": "%d 帧 · %s fps · %s" % [int(info["frames"]), str(info["fps"]).replace(".0", ""), info["short"]],
			"pos": Vector2(70, y + 40), "size": 18, "alpha": 0.5})
		for f in int(info["frames"]):
			var token := UnitToken.new()
			token.setup(TILE_PAPER, MI_GRID, TILE_GLYPH, 2, 2)
			token.weapon = "spear"
			token.weapon_texture = BING_WEAPON
			token.scale = Vector2(2, 2)
			token.position = Vector2(560.0 + f * 190.0, y + 10)
			token.freeze_at(info["key"], f)
			add_child(token)
			_labels.append({"text": "%d / %d" % [f + 1, int(info["frames"])],
				"pos": Vector2(560.0 + f * 190.0 - 22, y + 108), "size": 20, "alpha": 0.5})


func _loop_attack(token: UnitToken) -> void:
	while is_instance_valid(token):
		token.attack()
		await token.state_finished
		await get_tree().create_timer(0.8).timeout


func _loop_death(token: UnitToken) -> void:
	while is_instance_valid(token):
		token.set_hp(token.max_hp)
		token.play("idle")
		await get_tree().create_timer(0.2).timeout
		token.die()
		await token.state_finished
		await get_tree().create_timer(1.2).timeout


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), GridStyle.PAPER)
	_text("兵的四套动画", Vector2(70, 96), 46, GridStyle.INK)
	var sub := "待机 / 走路 / 攻击 / 死亡 · 占位动作：静态 tile + 位移 / 旋转 / 淡出 · 正式帧接 Aseprite 后只换取图"
	if _strip:
		sub = "帧序规格：待机 2 · 走路 4 · 攻击 3 · 死亡 4；帧率 2 / 6 / 12 / 8 fps；占位动作，换帧不改状态机"
	_text(sub, Vector2(70, 148), 22, Color(GridStyle.INK, 0.55))
	draw_line(Vector2(70, 186), Vector2(1850, 186), Color(GridStyle.INK, 0.18), 1.0)
	for item in _labels:
		_text(item["text"], item["pos"], item["size"], Color(GridStyle.INK, item["alpha"]))


func _text(s: String, pos: Vector2, px: int, col: Color) -> void:
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _capture_png() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../.docs/preview/bing_anim_strip.png"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := img.save_png(out)
	print("[strip] %s %s err=%d" % [out, str(img.get_size()), err])
	get_tree().quit()


func _capture_gif() -> void:
	Engine.max_fps = 30
	var dir := ProjectSettings.globalize_path("res://") + "../_build/gif"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	await get_tree().create_timer(0.3).timeout
	for i in 96:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("frame_%04d.png" % i))
	print("[gif] 96 frames -> %s %s" % [dir, str(get_viewport().get_texture().get_image().get_size())])
	get_tree().quit()
