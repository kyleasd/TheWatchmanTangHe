class_name UiStyle
extends RefCounted

## HUD 共用：涂鸦字体（楷体 + 白描边）、贴纸按钮 / 面板皮。颜色只取 GridStyle 五色。

const MARGIN := 12.0       ## 面板离屏幕上 / 下沿
const SAFE := 48.0         ## 左右贴边留白（横屏手机安全区，DESIGN §2.19）
const CELL := 84.0         ## 备战格 = 棋盘格面
const CELL_FILL := Color("#ffffff")
const CELL_LINE := Color("#9a9a9a")
const SHADOW := GridStyle.SHADOW
const DROP := GridStyle.SHADOW_OFFSET.y   ## 纸片落影竖直分量，与棋盘格一致
const OUTLINE := 2                        ## 文字白描边宽度（软一点，别刺眼）
const TEX_MARGIN := 20                    ## 涂鸦九宫边距（与 build_ui_doodle 一致）

const BTN_PAPER := preload("res://art/ui/btn_paper.png")
const BTN_PAPER_HOVER := preload("res://art/ui/btn_paper_hover.png")
const BTN_PAPER_PRESSED := preload("res://art/ui/btn_paper_pressed.png")
const BTN_ZHU := preload("res://art/ui/btn_zhu.png")
const BTN_ZHU_HOVER := preload("res://art/ui/btn_zhu_hover.png")
const BTN_ZHU_PRESSED := preload("res://art/ui/btn_zhu_pressed.png")
const PANEL_DOODLE := preload("res://art/ui/panel_doodle.png")

static var _font: Font
static var _theme: Theme


static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		# 楷体更贴近涂鸦手感；缺字再退宋 / 黑
		f.font_names = PackedStringArray([
			"KaiTi", "楷体", "STKaiti", "Kaiti SC", "FZKai-Z03",
			"SimSun", "宋体", "Microsoft YaHei", "Noto Sans CJK SC",
		])
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font = f
	return _font


## 涂鸦纸面板：歪边贴纸 + 半透
static func panel() -> StyleBoxTexture:
	var s := _tex(PANEL_DOODLE)
	s.modulate_color = Color(1, 1, 1, 0.94)
	s.set_content_margin_all(16)
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	t.set_color("font_color", "Label", GridStyle.INK)
	t.set_color("font_outline_color", "Label", Color.WHITE)
	t.set_constant("outline_size", "Label", OUTLINE)
	t.set_stylebox("panel", "PanelContainer", panel())

	var sep := StyleBoxLine.new()
	sep.vertical = true
	sep.color = Color(GridStyle.INK, 0.18)
	sep.thickness = 2
	t.set_stylebox("separator", "VSeparator", sep)
	t.set_constant("separation", "VSeparator", 8)

	# 普通按钮：白底涂鸦贴纸，悬停描朱，按下压深
	_button_skin(t, "Button", BTN_PAPER, BTN_PAPER_HOVER, BTN_PAPER_PRESSED, GridStyle.INK)
	# 主按钮（征兵）：朱底涂鸦贴纸 + 米白字
	t.set_type_variation("PrimaryButton", "Button")
	_button_skin(t, "PrimaryButton", BTN_ZHU, BTN_ZHU_HOVER, BTN_ZHU_PRESSED, GridStyle.PAPER)
	t.set_stylebox("disabled", "PrimaryButton", _btn_tex(BTN_ZHU, Color(1, 1, 1, 0.45)))
	t.set_color("font_disabled_color", "PrimaryButton", Color(GridStyle.PAPER, 0.75))
	_theme = t
	return t


static func _button_skin(
	t: Theme, type: String,
	normal: Texture2D, hover: Texture2D, pressed: Texture2D,
	ink: Color
) -> void:
	t.set_stylebox("normal", type, _btn_tex(normal))
	t.set_stylebox("hover", type, _btn_tex(hover))
	t.set_stylebox("pressed", type, _btn_tex(pressed, Color.WHITE, true))
	t.set_stylebox("disabled", type, _btn_tex(normal, Color(1, 1, 1, 0.45)))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, type, ink)
	t.set_color("font_disabled_color", type, Color(ink, 0.35))
	t.set_color("font_outline_color", type, Color.WHITE)
	t.set_constant("outline_size", type, OUTLINE)


static func _btn_tex(tex: Texture2D, modulate: Color = Color.WHITE, pressed: bool = false) -> StyleBoxTexture:
	var s := _tex(tex)
	s.modulate_color = modulate
	# 按下时字略下沉，模拟贴纸被按住
	var top := 10.0 if pressed else 8.0
	var bot := 6.0 if pressed else 8.0
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = top
	s.content_margin_bottom = bot
	return s


static func _tex(tex: Texture2D) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = TEX_MARGIN
	s.texture_margin_top = TEX_MARGIN
	s.texture_margin_right = TEX_MARGIN
	s.texture_margin_bottom = TEX_MARGIN
	return s
