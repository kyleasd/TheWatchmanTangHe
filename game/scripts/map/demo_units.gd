class_name DemoUnits
extends Node2D

## 守方六字各摆一枚，用于核对字块、格子与动画；正式单位层另做。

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

## 预览期先不摆字；正式摆位再填守格（避开 routes）。
const PLACEMENTS := []

var _tokens: Array = []


func _ready() -> void:
	# 子节点的 _ready 早于父节点，棋盘还没读关卡，等一帧再摆。
	_place.call_deferred()


func _place() -> void:
	var board := get_parent() as MapBoard
	if board == null or board.level == null:
		return
	for p in PLACEMENTS:
		var cell: Vector2i = p["cell"]
		if not board.level.is_placeable_guard(cell):
			push_warning("DemoUnits: %s 落在不可摆格 %s，跳过" % [p["key"], cell])
			continue
		var token := UnitToken.new()
		token.setup(GLYPHS[p["key"]], int(p["max_hp"]), int(p["hp"]), false, p["kind"])
		token.weapon = p.get("weapon", "")
		token.weapon_texture = WEAPONS.get(p["key"], null)
		token.position = board.cell_rect(cell).get_center()
		add_child(token)
		_tokens.append(token)


## 截图时把待机钉在第 0 帧，避免动画帧让截图不确定。
func freeze_for_shot() -> void:
	for token in _tokens:
		token.freeze_at("idle", 0)
