class_name LevelData
extends RefCounted

## 关卡数据（路线塔防）：ASCII 地形 + 路线列表。
## 见 .docs/MAP_GRID.md §7 与 DESIGN.md §2.13 / §2.20。

const LAND := "land"
const ROAD := "road"
const WATER := "water"
const BEACH := "beach"
const FANG := "fang"
const WALL := "wall"
const GATE := "gate"

## 旧名兼容：坊格曾叫 ground
const GROUND := FANG

const CHAR_KIND := {
	".": LAND,
	"-": ROAD,
	"~": WATER,
	"_": BEACH,
	"f": FANG,
	"#": WALL,
	"G": GATE,
}

var id := ""
var title := ""
var subtitle := ""
var cols := 0
var rows := 0
var cell := GridStyle.PITCH

var kinds: Dictionary = {}           ## Vector2i -> String
var gate_cell := Vector2i(-1, -1)
var gate_hp := 50.0
var gate_hp_max := 50.0
var routes: Dictionary = {}          ## name -> Array[Vector2i]
var route_cells: Dictionary = {}     ## Vector2i -> true（任意路线经过的格）
var spawn_cells: Dictionary = {}     ## Vector2i -> true（各路线起点 = 敌方出生点）
var start_silver := 0
var start_villagers := 0
var start_fangs: Array = []
var general_cell := Vector2i(-1, -1)
var wave_total := 12                 ## 守满这么多波即胜；波表到位后改由波表长度给出

## 旧截图 / HUD 兼容
var gates: Array = []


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

	kinds.clear()
	var terrain: Array = data.get("terrain", [])
	for y in rows:
		var line: String = str(terrain[y]) if y < terrain.size() else ""
		if line.length() != cols:
			push_warning("LevelData: terrain 第 %d 行长度 %d ≠ cols %d" % [y, line.length(), cols])
		for x in cols:
			var ch := line.substr(x, 1) if x < line.length() else " "
			# 空格 = 这一格不存在（出生点 / 城门可以凸出棋盘）
			if ch == " ":
				continue
			kinds[Vector2i(x, y)] = CHAR_KIND.get(ch, LAND)

	gates.clear()
	gate_cell = Vector2i(-1, -1)
	if data.has("gate"):
		var gate: Dictionary = data.get("gate", {})
		var gc: Array = gate.get("cell", [])
		if gc.size() >= 2:
			gate_cell = Vector2i(int(gc[0]), int(gc[1]))
			gate_hp_max = float(gate.get("hp", 50))
			gate_hp = gate_hp_max
			kinds[gate_cell] = GATE
			gates = [{
				"side": "东",
				"name": "环海楼",
				"cell": gate_cell,
				"open": false,
			}]

	routes.clear()
	route_cells.clear()
	spawn_cells.clear()
	var raw_routes: Dictionary = data.get("routes", {})
	for key in raw_routes.keys():
		var pts: Array = []
		for item in raw_routes[key]:
			var p := Vector2i(int(item[0]), int(item[1]))
			pts.append(p)
			route_cells[p] = true
			# 路线经过的格标成路；城门 / 滩 / 海保持原样
			var k := kind_at(p)
			if k != BEACH and k != WATER and k != GATE:
				kinds[p] = ROAD
		routes[str(key)] = pts
		if not pts.is_empty():
			spawn_cells[pts[0]] = true

	var start: Dictionary = data.get("start", {})
	start_silver = int(start.get("silver", 0))
	start_villagers = int(start.get("villagers", 0))
	start_fangs.clear()
	for item in start.get("fangs", []):
		start_fangs.append(Vector2i(int(item[0]), int(item[1])))
	var gj: Array = start.get("general_cell", [-1, -1])
	if gj.size() >= 2:
		general_cell = Vector2i(int(gj[0]), int(gj[1]))
	wave_total = int(data.get("wave_total", 12))


func has_cell(c: Vector2i) -> bool:
	return kinds.has(c)


func kind_at(c: Vector2i) -> String:
	return kinds.get(c, "")


func gate_hp_ratio() -> float:
	if gate_hp_max <= 0.0:
		return 0.0
	return clampf(gate_hp / gate_hp_max, 0.0, 1.0)


func is_route_cell(c: Vector2i) -> bool:
	return route_cells.has(c)


func is_spawn_cell(c: Vector2i) -> bool:
	return spawn_cells.has(c)


func is_walkable(c: Vector2i) -> bool:
	var k := kind_at(c)
	return k == ROAD or k == BEACH or k == GATE or k == LAND or k == FANG


## 守方只能摆在非路线的守格上。
func is_placeable_guard(c: Vector2i) -> bool:
	if is_route_cell(c):
		return false
	return kind_at(c) == LAND


func is_placeable_fang(c: Vector2i) -> bool:
	return kind_at(c) == FANG


func describe(c: Vector2i) -> String:
	if not has_cell(c):
		return ""
	var label := ""
	if is_spawn_cell(c):
		label = "敌方出生点"
	elif is_route_cell(c):
		label = "进攻路线（不可摆守方）"
	else:
		match kind_at(c):
			WALL:
				label = "城郭"
			GATE:
				label = "东门 环海楼 · 血 %.0f/%.0f" % [gate_hp, gate_hp_max]
			FANG:
				label = "坊格"
			ROAD:
				label = "路"
			WATER:
				label = "海"
			BEACH:
				label = "滩"
			LAND:
				label = "守格"
			_:
				label = kind_at(c)
	return "格 %d,%d · %s" % [c.x, c.y, label]
