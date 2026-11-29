class_name LevelData
extends RefCounted

## 关卡数据：地形用 ASCII 行描述，城郭由 city 矩形生成，城墙 12 段按数据给掩码与血量。
## 见 .docs/DESIGN.md §2.20（关卡数据）与 §2.12（城墙 12 段）。

const LAND := "land"
const ROAD := "road"
const WATER := "water"
const BEACH := "beach"
const GROUND := "ground"
const WALL := "wall"
const GATE_OPEN := "gate_open"
const GATE_CLOSED := "gate_closed"
const VOID := "void"

const CHAR_KIND := {
	".": LAND,
	"-": ROAD,
	"~": WATER,
	"_": BEACH,
}

const GATE_NAMES := {
	"北": "通市楼",
	"东": "环海楼",
	"南": "迎川楼",
	"西": "镇山楼",
}

var id := ""
var title := ""
var subtitle := ""
var cols := 0
var rows := 0
var cell := GridStyle.PITCH
var city := Rect2i()

var kinds: Dictionary = {}        ## Vector2i -> String
var gates: Array = []             ## [{side, name, cell, open}]
var segments: Array = []          ## [{id, cells, hp, present}]
var segment_at: Dictionary = {}   ## Vector2i -> int


static func load_file(path: String) -> LevelData:
	if not FileAccess.file_exists(path):
		push_error("LevelData: 找不到关卡 %s" % path)
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("LevelData: 关卡 JSON 解析失败 %s" % path)
		return null
	var lv := LevelData.new()
	lv._parse(data)
	return lv


func _parse(data: Dictionary) -> void:
	id = str(data.get("id", ""))
	title = str(data.get("title", ""))
	subtitle = str(data.get("subtitle", ""))
	var grid: Dictionary = data.get("grid", {})
	cols = int(grid.get("cols", 0))
	rows = int(grid.get("rows", 0))
	cell = int(grid.get("cell", GridStyle.PITCH))

	var c: Dictionary = data.get("city", {})
	var s := int(c.get("size", 0))
	city = Rect2i(int(c.get("x", 0)), int(c.get("y", 0)), s, s)

	# 1. 铺地形
	kinds.clear()
	var terrain: Array = data.get("terrain", [])
	for y in rows:
		var line: String = str(terrain[y]) if y < terrain.size() else ""
		for x in cols:
			var ch := line.substr(x, 1) if x < line.length() else "."
			kinds[Vector2i(x, y)] = CHAR_KIND.get(ch, LAND)

	# 2. 盖城郭
	_build_city(data)


func _build_city(data: Dictionary) -> void:
	var s := city.size.x
	if s < 5 or s % 2 == 0:
		push_error("LevelData: 城内边长必须是 ≥5 的奇数，当前 %d" % s)
		return
	var x0 := city.position.x
	var y0 := city.position.y
	var cx := x0 + s / 2
	var cy := y0 + s / 2

	# 四门：每边正中一格
	var gate_defs := [
		{"side": "北", "cell": Vector2i(cx, y0)},
		{"side": "东", "cell": Vector2i(x0 + s - 1, cy)},
		{"side": "南", "cell": Vector2i(cx, y0 + s - 1)},
		{"side": "西", "cell": Vector2i(x0, cy)},
	]
	var open_flags: Array = data.get("gates_open", [])
	gates.clear()
	for i in gate_defs.size():
		var g: Dictionary = gate_defs[i]
		g["name"] = GATE_NAMES.get(g["side"], "")
		g["open"] = bool(open_flags[i]) if i < open_flags.size() else false
		gates.append(g)
		kinds[g["cell"]] = GATE_OPEN if g["open"] else GATE_CLOSED

	# 墙环：每边 5 格（角 1 + 门两侧各 2），每边切 3 段 —— 四方共 12 段。
	# 角段归各边顺时针方向的起始角：北→西北、东→东北、南→东南、西→西南。
	var side_defs := [
		{"side": "北", "cells": [
			Vector2i(x0, y0),
			Vector2i(x0 + 1, y0), Vector2i(x0 + 2, y0),
			Vector2i(x0 + 4, y0), Vector2i(x0 + 5, y0),
		]},
		{"side": "东", "cells": [
			Vector2i(x0 + s - 1, y0),
			Vector2i(x0 + s - 1, y0 + 1), Vector2i(x0 + s - 1, y0 + 2),
			Vector2i(x0 + s - 1, y0 + 4), Vector2i(x0 + s - 1, y0 + 5),
		]},
		{"side": "南", "cells": [
			Vector2i(x0 + s - 1, y0 + s - 1),
			Vector2i(x0 + s - 2, y0 + s - 1), Vector2i(x0 + s - 3, y0 + s - 1),
			Vector2i(x0 + s - 5, y0 + s - 1), Vector2i(x0 + s - 6, y0 + s - 1),
		]},
		{"side": "西", "cells": [
			Vector2i(x0, y0 + s - 1),
			Vector2i(x0, y0 + s - 2), Vector2i(x0, y0 + s - 3),
			Vector2i(x0, y0 + s - 5), Vector2i(x0, y0 + s - 6),
		]},
	]

	var mask: Array = data.get("walls", [])
	var hp_list: Array = data.get("wall_hp", [])
	segments.clear()
	segment_at.clear()
	var seg_id := 1
	for side in side_defs:
		var cells: Array = side["cells"]
		var groups: Array = [cells.slice(0, 1), cells.slice(1, 3), cells.slice(3, 5)]
		for seg_cells in groups:
			var present: bool = bool(mask[seg_id - 1]) if seg_id - 1 < mask.size() else true
			var hp := float(hp_list[seg_id - 1]) if seg_id - 1 < hp_list.size() else 1.0
			segments.append({
				"id": seg_id, "side": side["side"], "cells": seg_cells,
				"hp": hp, "present": present,
			})
			for pos in seg_cells:
				segment_at[pos] = seg_id
				kinds[pos] = WALL if present else VOID
			seg_id += 1

	# 城内：十字街对齐四门，其余是空地
	for y in range(y0 + 1, y0 + s - 1):
		for x in range(x0 + 1, x0 + s - 1):
			var p := Vector2i(x, y)
			kinds[p] = ROAD if (x == cx or y == cy) else GROUND


func has_cell(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func kind_at(c: Vector2i) -> String:
	return kinds.get(c, "")


func segment_hp_at(c: Vector2i) -> float:
	var sid: int = segment_at.get(c, -1)
	if sid < 0:
		return 1.0
	for seg in segments:
		if seg["id"] == sid:
			return float(seg["hp"])
	return 1.0


func gate_name_at(c: Vector2i) -> String:
	for g in gates:
		if g["cell"] == c:
			return "%s门 %s" % [g["side"], g["name"]]
	return ""


func is_walkable(c: Vector2i) -> bool:
	# 缺口是可通行的：墙倒了，那两格就是路。
	var k := kind_at(c)
	return k != WALL and k != GATE_CLOSED and k != WATER


## 打穿一段墙：这一段的所有格子直接消失，棋盘上留下一个缺口。
func break_segment(seg_id: int) -> void:
	for seg in segments:
		if seg["id"] != seg_id:
			continue
		seg["present"] = false
		seg["hp"] = 0.0
		for pos in seg["cells"]:
			kinds[pos] = VOID
		return


func segment_label_at(c: Vector2i) -> String:
	var sid: int = segment_at.get(c, -1)
	for seg in segments:
		if seg["id"] == sid:
			return "城墙 · %s墙 %d/3 段" % [seg["side"], (sid - 1) % 3 + 1]
	return "城墙"


func describe(c: Vector2i) -> String:
	if not has_cell(c):
		return ""
	var label := ""
	match kind_at(c):
		WALL:
			label = segment_label_at(c)
		GATE_CLOSED:
			label = gate_name_at(c) + " · 闭"
		GATE_OPEN:
			label = gate_name_at(c) + " · 开"
		GROUND:
			label = "城内空地"
		ROAD:
			label = "十字街"
		WATER:
			label = "海"
		BEACH:
			label = "滩"
		LAND:
			label = "城外"
		_:
			label = "缺口"
	return "格 %d,%d · %s" % [c.x, c.y, label]
