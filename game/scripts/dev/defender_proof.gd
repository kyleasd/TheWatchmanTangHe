extends Node2D

## 守方六字的贴图与动画（DESIGN §2.24）：
## 民 / 兵 / 弓 / 炮 / 士 / 将，共用同一套四态状态机；民把「攻击」换成「干活」。
##
## 交互运行（六字实时循环）：
##   godot --path game res://scenes/defender_proof.tscn
## 六字静态阵容：
##   godot --path game --fullscreen res://scenes/defender_proof.tscn -- --shot
## 四态规格图（六字 × 待机 / 走路 / 动作 / 死亡）：
##   godot --path game --fullscreen res://scenes/defender_proof.tscn -- --states --shot
## 动画 GIF 帧序列（960×540）：
##   godot --path game --resolution 960x540 res://scenes/defender_proof.tscn -- --gif

const TILE_PAPER := preload("res://art/tile/tile_paper.png")
const MI_GRID := preload("res://art/tile/mi_grid.png")

const GLYPHS := {
	"min": preload("res://art/tile/min_glyph.png"),
	"bing": preload("res://art/tile/bing_glyph.png"),
	"gong": preload("res://art/tile/gong_glyph.png"),
	"pao": preload("res://art/tile/pao_glyph.png"),
	"shi": preload("res://art/tile/shi_glyph.png"),
	"jiang": preload("res://art/tile/jiang_glyph.png"),
}

const WEAPONS := {
	"min": preload("res://art/tile/min_weapon.png"),
	"bing": preload("res://art/tile/bing_weapon.png"),
	"gong": preload("res://art/tile/gong_weapon.png"),
	"pao": preload("res://art/tile/pao_weapon.png"),
	"shi": preload("res://art/tile/shi_weapon.png"),
	"jiang": preload("res://art/tile/jiang_weapon.png"),
}

const CHARS := [
	{"key": "min", "ch": "民", "kind": "civilian", "action": "work", "note": "干活", "weapon": "hoe"},
	{"key": "bing", "ch": "兵", "kind": "soldier", "action": "attack", "note": "攻击", "weapon": "spear"},
	{"key": "gong", "ch": "弓", "kind": "soldier", "action": "attack", "note": "攻击", "weapon": "bow"},
	{"key": "pao", "ch": "炮", "kind": "soldier", "action": "attack", "note": "攻击", "weapon": "fire"},
	{"key": "shi", "ch": "士", "kind": "soldier", "action": "attack", "note": "攻击", "weapon": "sword"},
	{"key": "jiang", "ch": "将", "kind": "soldier", "action": "attack", "note": "攻击", "weapon": "flag"},
]

const STATE_HEADERS := ["待机", "走路", "攻击 / 干活", "死亡"]

var _font: SystemFont
var _labels: Array = []
var _states := false
var _shot := false


func _ready() -> void:
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC"])
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var args := OS.get_cmdline_user_args()
	_states = args.has("--states")
	_shot = args.has("--shot")
	if _states:
		_build_states()
		if _shot:
			_capture_png.call_deferred("defender_states.png")
	elif args.has("--gif"):
		_build_live(false)
		_capture_gif.call_deferred()
	elif _shot:
		_build_live(true)
		_capture_png.call_deferred("defender_lineup.png")
	else:
		_build_live(false)


## 六字实时阵容：3× 字块，错峰循环「待机 → 走路 → 动作」。
func _build_live(frozen: bool) -> void:
	queue_redraw()
	for i in CHARS.size():
		var info: Dictionary = CHARS[i]
		var x := 200.0 + i * 285.0
		var token := _make_token(info, 3)
		token.position = Vector2(x, 500.0)
		add_child(token)
		token.play("idle")
		if frozen:
			token.freeze_at("idle", 1)
		else:
			_loop_action(token, info["action"], 0.35 * i)
		_labels.append({"text": info["ch"], "pos": Vector2(x - 26, 320), "size": 46, "alpha": 0.9})
		_labels.append({"text": info["ch"] + " · " + info["note"], "pos": Vector2(x - 52, 700), "size": 22, "alpha": 0.6})
	_labels.append({"text": "待机 / 走路 / 攻击（民：干活）· 占位动作：静态文字层 + 位移 / 旋转 / 淡出 · 正式帧接 Aseprite 后只换取图",
		"pos": Vector2(70, 940), "size": 20, "alpha": 0.45})


## 六字四态规格图：两列三行，每格 2× 冻结一帧。
func _build_states() -> void:
	queue_redraw()
	var blocks := [CHARS.slice(0, 3), CHARS.slice(3, 6)]
	var states := ["idle", "walk", "", "death"]
	var frames := [1, 1, 1, 2]
	for b in blocks.size():
		var block: Array = blocks[b]
		var x0 := 300.0 + b * 860.0
		for c in STATE_HEADERS.size():
			_labels.append({"text": STATE_HEADERS[c], "pos": Vector2(x0 + c * 200.0 - 40, 250), "size": 24, "alpha": 0.7})
		for r in block.size():
			var info: Dictionary = block[r]
			var y := 340.0 + r * 210.0
			_labels.append({"text": info["ch"], "pos": Vector2(x0 - 120, y + 16), "size": 42, "alpha": 0.9})
			for c in 4:
				var token := _make_token(info, 2)
				token.position = Vector2(x0 + c * 200.0, y)
				add_child(token)
				var key: String = states[c] if states[c] != "" else info["action"]
				token.freeze_at(key, token.attack_key_frame() if key == "attack" else frames[c])
	_labels.append({"text": "占位动作；帧数 / fps：待机 2 · 走路 4 · 攻击 3（炮 5）· 死亡 6（民：干活 3 · 死亡 6）",
		"pos": Vector2(70, 1000), "size": 20, "alpha": 0.45})


func _make_token(info: Dictionary, scale_value: int) -> UnitToken:
	var token := UnitToken.new()
	token.setup(TILE_PAPER, MI_GRID, GLYPHS[info["key"]], 2, 2, false, info["kind"])
	token.weapon = info.get("weapon", "")
	token.weapon_texture = WEAPONS.get(info["key"], null)
	token.scale = Vector2(scale_value, scale_value)
	return token


func _loop_action(token: UnitToken, action: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	while is_instance_valid(token):
		token.play("idle")
		await get_tree().create_timer(0.9).timeout
		token.set_moving(true)
		await get_tree().create_timer(1.1).timeout
		token.set_moving(false)
		if action == "work":
			token.play("work")
			await get_tree().create_timer(0.9).timeout
			token.play("idle")
		else:
			token.attack()
			await token.state_finished
		await get_tree().create_timer(0.9).timeout


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), GridStyle.PAPER)
	var title := "守方六字的四态" if _states else "守方六字：贴图与动画"
	_text(title, Vector2(70, 100), 46, GridStyle.INK)
	var sub := "民 / 兵 / 弓 / 炮 / 士 / 将 · 共用四态状态机；民把攻击换成干活" if not _states \
		else "待机 / 走路 / 攻击（民：干活）/ 死亡 · 2× 放大 · 占位动作，换帧不改状态机"
	_text(sub, Vector2(70, 150), 22, Color(GridStyle.INK, 0.55))
	draw_line(Vector2(70, 186), Vector2(1850, 186), Color(GridStyle.INK, 0.18), 1.0)
	for item in _labels:
		_text(item["text"], item["pos"], item["size"], Color(GridStyle.INK, item["alpha"]))


func _text(s: String, pos: Vector2, px: int, col: Color) -> void:
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _capture_png(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://") + "../.docs/preview/" + name
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := img.save_png(out)
	print("[shot] %s %s err=%d" % [out, str(img.get_size()), err])
	get_tree().quit()


func _capture_gif() -> void:
	Engine.max_fps = 30
	var dir := ProjectSettings.globalize_path("res://") + "../_build/gif_defenders"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	await get_tree().create_timer(0.3).timeout
	for i in 120:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join("frame_%04d.png" % i))
	print("[gif] 120 frames -> %s %s" % [dir, str(get_viewport().get_texture().get_image().get_size())])
	get_tree().quit()
