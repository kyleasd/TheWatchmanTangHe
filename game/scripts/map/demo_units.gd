class_name DemoUnits
extends Node2D

## 守方六字各摆一枚，用于核对字块、格子与动画；正式单位层另做。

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

const PLACEMENTS := [
	{"key": "min", "cell": Vector2i(6, 5), "hp": 2, "max_hp": 3, "kind": "civilian", "weapon": "hoe"},
	{"key": "bing", "cell": Vector2i(9, 4), "hp": 2, "max_hp": 2, "kind": "soldier", "weapon": "spear"},
	{"key": "gong", "cell": Vector2i(8, 2), "hp": 1, "max_hp": 2, "kind": "soldier", "weapon": "bow"},
	{"key": "pao", "cell": Vector2i(10, 6), "hp": 2, "max_hp": 2, "kind": "soldier", "weapon": "fire"},
	{"key": "shi", "cell": Vector2i(7, 7), "hp": 2, "max_hp": 2, "kind": "soldier", "weapon": "sword"},
	{"key": "jiang", "cell": Vector2i(9, 6), "hp": 3, "max_hp": 4, "kind": "soldier", "weapon": "flag"},
]

var _tokens: Array = []


func _ready() -> void:
	# 子节点的 _ready 早于父节点，棋盘还没读关卡，等一帧再摆。
	_place.call_deferred()


func _place() -> void:
	var board := get_parent() as MapBoard
	if board == null or board.level == null:
		return
	for p in PLACEMENTS:
		var token := UnitToken.new()
		token.setup(TILE_PAPER, MI_GRID, GLYPHS[p["key"]],
			int(p["max_hp"]), int(p["hp"]), false, p["kind"])
		token.weapon = p.get("weapon", "")
		token.weapon_texture = WEAPONS.get(p["key"], null)
		token.position = board.cell_rect(p["cell"]).get_center()
		add_child(token)
		_tokens.append(token)


## 截图时把待机钉在第 0 帧，避免动画帧让截图不确定。
func freeze_for_shot() -> void:
	for token in _tokens:
		token.freeze_at("idle", 0)
