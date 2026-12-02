class_name Hud
extends Control

## HUD：顶部居中波次牌、右上角设置钮、底部居中征兵栏；设置面板盖在最上层。
## 根节点不吃鼠标，只有面板与按钮挡住下面的棋盘。

signal recruit_pressed

## 战场让出的上下高度：棋盘居中摆在两者之间
const TOP_H := 96.0
const BOTTOM_H := 120.0

var wave_badge: WaveBadge
var recruit_bar: RecruitBar
var settings_button: Button
var settings: SettingsPanel


func _ready() -> void:
	theme = UiStyle.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	wave_badge = WaveBadge.new()
	_pin(wave_badge, Vector2(0.5, 0.0), Vector2(0, UiStyle.MARGIN), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END)

	settings_button = Button.new()
	settings_button.text = "设"
	settings_button.tooltip_text = "设置（Esc）"
	settings_button.custom_minimum_size = Vector2(WaveBadge.H, WaveBadge.H)
	settings_button.add_theme_font_size_override("font_size", 32)
	_pin(settings_button, Vector2(1.0, 0.0), Vector2(-UiStyle.SAFE, UiStyle.MARGIN), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)

	recruit_bar = RecruitBar.new()
	recruit_bar.recruit_pressed.connect(recruit_pressed.emit)
	_pin(recruit_bar, Vector2(0.5, 1.0), Vector2(0, -UiStyle.MARGIN), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN)

	settings = SettingsPanel.new()
	add_child(settings)
	settings_button.pressed.connect(settings.open)


func set_wave(current: int, total: int) -> void:
	wave_badge.set_wave(current, total)


## 钉在屏幕某个锚点上，按 grow 方向长到最小尺寸
func _pin(c: Control, anchor: Vector2, offset: Vector2, grow_h: int, grow_v: int) -> void:
	add_child(c)
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = offset.x
	c.offset_right = offset.x
	c.offset_top = offset.y
	c.offset_bottom = offset.y
	c.grow_horizontal = grow_h
	c.grow_vertical = grow_v
