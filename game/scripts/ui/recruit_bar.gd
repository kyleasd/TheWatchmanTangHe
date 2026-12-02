class_name RecruitBar
extends PanelContainer

## 底部居中：左边征兵钮，右边一排备战格，放本次征兵得到的字。

signal recruit_pressed
signal slot_selected(index: int)   ## -1 = 取消选中

const POP_STAGGER := 0.08          ## 字一枚接一枚弹进格（DESIGN §2.9）

var button: Button
var _slots: Array[RecruitSlot] = []
var _selected := -1


func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)

	button = Button.new()
	button.text = "征兵"
	button.theme_type_variation = "PrimaryButton"
	button.custom_minimum_size = Vector2(144, UiStyle.CELL)
	button.add_theme_font_size_override("font_size", 34)
	button.pressed.connect(recruit_pressed.emit)
	row.add_child(button)

	row.add_child(VSeparator.new())

	for i in Recruit.BATCH:
		var slot := RecruitSlot.new()
		slot.pressed.connect(_on_slot_pressed.bind(i))
		row.add_child(slot)
		_slots.append(slot)


## 换上本次征兵的字；animate = false 时直接落定（截图用）
func show_batch(keys: Array, animate: bool = true) -> void:
	select(-1)
	for i in _slots.size():
		var k: String = keys[i] if i < keys.size() else ""
		_slots[i].set_key(k, i * POP_STAGGER if animate else -1.0)


func key_at(index: int) -> String:
	return _slots[index].key if index >= 0 and index < _slots.size() else ""


## 摆上场 / 合成后把这一格腾空
func clear_slot(index: int) -> void:
	if index == _selected:
		select(-1)
	_slots[index].set_key("")


func select(index: int) -> void:
	if index == _selected:
		return
	if _selected >= 0:
		_slots[_selected].selected = false
	_selected = index
	if index >= 0:
		_slots[index].selected = true
	slot_selected.emit(index)


func _on_slot_pressed(index: int) -> void:
	if _slots[index].key == "":
		return
	select(-1 if index == _selected else index)
