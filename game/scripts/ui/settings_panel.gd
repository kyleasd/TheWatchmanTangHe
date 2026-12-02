class_name SettingsPanel
extends Control

## 设置：墨色蒙层 + 居中纸面板。打开时整棵树暂停，本面板照常响应；Esc 开关。

var _fullscreen: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(GridStyle.INK, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	var skin := UiStyle.panel()
	skin.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", skin)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)

	var title := Label.new()
	title.text = "设　置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	col.add_child(title)

	var resume := _button(col, "继续", close)
	resume.theme_type_variation = "PrimaryButton"
	_fullscreen = _button(col, "", _toggle_fullscreen)
	_button(col, "重新开始", _restart)
	# 网页里关不掉标签页，不给退出
	if not OS.has_feature("web"):
		_button(col, "退出游戏", get_tree().quit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_refresh()
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 72)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _toggle_fullscreen() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if _is_fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh()


func _refresh() -> void:
	_fullscreen.text = "全屏：开" if _is_fullscreen() else "全屏：关"


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
