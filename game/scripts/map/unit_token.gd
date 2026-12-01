class_name UnitToken
extends Node2D

## 一枚活字块：纸底 + 米字格（通用背景，静止）+ 文字层（动画）。
## 兵种：待机 / 走路 / 攻击 / 死亡；民：待机 / 走路 / 干活 / 死亡（DESIGN §2.24）。
##
## 米字格是通用素材，不绑定任何单位状态；动画只动文字层。
## 字兵有血量（hp / max_hp，归零即死亡）但不画血条；血条只给城门（HpBar）。
##
## 兵器是独立层，平时收在字里当一笔，攻击（民：干活）时拆出来动：
## 兵 = 矛（戳）、弓 = 箭（射）、炮 = 火字旁（拍）、士 = 剑（劈）、将 = 令旗（挥）、民 = 锄头（刨）；弩 = 弩箭（备案）。
## 弓、炮的字身攻击时换成 <字>_attack.png 这条横条：弓 3 帧（字身形变 + 弦，箭从弦上射出）；
## 炮 5 帧（「包」被「火」拍上 → 炸开 → 冒烟），「火」是兵器层，平时就在字里。

signal state_finished(state_name: String)

const SPRITE_SIZE := 72.0

## 兵器动作表：攻击（民是干活）默认 3 帧，可选 frames / fps 覆盖这一种兵器的帧数与快慢、key 指定规格图取哪一帧；每帧兵器绕 pivot 转 rot，再顺着兵器方向 axis 推 push、伸长 stretch。
## 伸长只拉杆身：axis 朝上时贴图第 head 行以上是头（矛头 / 剑尖 / 令旗）、朝右时第 head 列往右是头（箭头），
## 头原样外推、杆身以 pivot 为原点拉长，像素不变形。pivot 是局部坐标，head 是 72 × 72 贴图坐标。
## 改了 art/tools/pixelate.py 里兵器的位置，这里的 pivot / head 要跟着改。
const WEAPON_SPECS := {
	# 兵：长横就是矛，平端着往右：回抽 → 戳出（矛杆伸长）→ 收回
	"spear": {"pivot": Vector2(-22, 5), "axis": Vector2.RIGHT, "head": 49.0,
		"push": [-4.0, 4.0, 1.0], "stretch": [0.0, 18.0, 6.0]},
	# 弓：箭搭在拉满的弦上 → 离弦（箭杆拉长）→ 飞远淡出；比弩飞得远
	"bow": {"pivot": Vector2(-27, -3), "axis": Vector2.RIGHT, "head": 53.0,
		"push": [0.0, 22.0, 56.0], "stretch": [0.0, 8.0, 3.0], "alpha": [1.0, 1.0, 0.25]},
	# 炮：火字旁绕脚后仰 → 甩过去拍在包上 → 包炸开时弹回一点 → 回正；动作比别的慢
	"fire": {"pivot": Vector2(-21, 20), "axis": Vector2.RIGHT, "frames": 5, "fps": 10.0, "key": 2,
		"rot": [-0.3, 0.35, 0.1, 0.0, 0.0], "push": [-2.0, 3.0, 0.0, 0.0, 0.0]},
	# 弩（备案）：箭回挫 → 猛射（箭杆拉长）→ 飞出淡去；射程短，飞得比弓近
	"bolt": {"pivot": Vector2(-12, 6), "axis": Vector2.RIGHT, "head": 50.0,
		"push": [-3.0, 16.0, 34.0], "stretch": [0.0, 10.0, 4.0], "alpha": [1.0, 1.0, 0.2]},
	# 士：剑绕剑根后仰蓄力 → 向右前方劈下（剑身伸长）→ 收势
	"sword": {"pivot": Vector2(0, 17), "axis": Vector2.UP, "head": 17.0,
		"rot": [-0.5, 0.85, 0.35], "stretch": [0.0, 10.0, 3.0]},
	# 将：握旗杆中段，后引 → 向前挥旗（旗杆伸长）→ 回摆
	"flag": {"pivot": Vector2(-11, 4), "axis": Vector2.UP, "head": 22.0,
		"rot": [-0.25, 0.6, 0.2], "stretch": [0.0, 6.0, 2.0]},
	# 民（干活循环）：握锄柄上端，抡起 → 刨下 → 落定
	"hoe": {"pivot": Vector2(0, 3), "axis": Vector2.UP,
		"rot": [-0.85, 0.15, 0.0]},
}

## 死亡消散：粒子起飞时刻摊在前 DUST_SPREAD 的时长里，每粒飞剩下那段；飘起来由墨褪成赭
const DUST_SPREAD := 0.5
const DUST_COLOR := Color8(138, 90, 59)

const STATE_IDLE := "idle"
const STATE_WALK := "walk"
const STATE_ATTACK := "attack"
const STATE_WORK := "work"
const STATE_DEATH := "death"

## 帧数 / fps / 循环，按 DESIGN §2.24 锁定。
const ANIMS := {
	"soldier": {
		"idle": {"frames": 2, "fps": 2.0, "loop": true},
		"walk": {"frames": 4, "fps": 6.0, "loop": true},
		"attack": {"frames": 3, "fps": 12.0, "loop": false},
		"death": {"frames": 6, "fps": 8.0, "loop": false},
	},
	"civilian": {
		"idle": {"frames": 2, "fps": 2.0, "loop": true},
		"walk": {"frames": 4, "fps": 6.0, "loop": true},
		"work": {"frames": 3, "fps": 4.0, "loop": true},
		"death": {"frames": 6, "fps": 8.0, "loop": false},
	},
}

@export var paper_texture: Texture2D   ## 纸底：通用背景，静止
@export var mi_texture: Texture2D      ## 米字格：通用素材，静止
@export var texture: Texture2D         ## 文字层：字 + 白描边，动画只动这一层
@export var weapon_texture: Texture2D  ## 兵器层：与文字层同画布
@export var max_hp := 2
@export var hp := 2
@export var hostile := false           ## 预留给敌我区分
@export var kind := "soldier"
var weapon := ""                      ## WEAPON_SPECS 的键；""：没有兵器层
var death_seed := 0                   ## 死亡消散的随机种子；同字单位想散得不一样就各给一个

var state := STATE_IDLE
var moving := false

var _frame := 0
var _time := 0.0
var _finished := false


func setup(paper_tex: Texture2D, mi_tex: Texture2D, glyph_tex: Texture2D, max_hp_value: int, hp_value: int, is_hostile: bool = false, unit_kind: String = "soldier") -> void:
	paper_texture = paper_tex
	mi_texture = mi_tex
	texture = glyph_tex
	max_hp = max_hp_value
	hp = hp_value
	hostile = is_hostile
	kind = unit_kind
	play(STATE_IDLE)


func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	queue_redraw()


## 切换状态：从第 0 帧重新开始。
func play(state_name: String) -> void:
	var kind_anims: Dictionary = ANIMS.get(kind, {})
	if not kind_anims.has(state_name):
		return
	state = state_name
	_frame = 0
	_time = 0.0
	_finished = false
	set_process(true)
	queue_redraw()


## 出手：攻击是一次性动作，播完回到走路 / 待机。
func attack() -> void:
	if state == STATE_DEATH:
		return
	play(STATE_ATTACK)


## 移动开关：只在待机 / 走路之间切，不打断攻击与死亡。
func set_moving(value: bool) -> void:
	moving = value
	if state == STATE_DEATH or state == STATE_ATTACK:
		return
	var want := STATE_WALK if moving else STATE_IDLE
	if state != want:
		play(want)


## 血格归零：死亡是一次性动作，播完停在最后一帧。
func die() -> void:
	if state == STATE_DEATH:
		return
	hp = 0
	play(STATE_DEATH)


func is_dead() -> bool:
	return state == STATE_DEATH and _finished


## 截图 / 规格图用：把某一帧钉死，不再推进。
func freeze_at(state_name: String, frame_index: int) -> void:
	var kind_anims: Dictionary = ANIMS.get(kind, {})
	if not kind_anims.has(state_name):
		return
	state = state_name
	var frames := _frame_count(kind_anims[state_name])
	_frame = clampi(frame_index, 0, frames - 1)
	_time = 0.0
	_finished = true
	set_process(false)
	if state_name == STATE_DEATH:
		hp = 0
	queue_redraw()


func _process(delta: float) -> void:
	if _finished:
		return
	var kind_anims: Dictionary = ANIMS.get(kind, {})
	var anim: Dictionary = kind_anims.get(state, {})
	if anim.is_empty():
		return
	_time += delta
	if state == STATE_DEATH:
		queue_redraw()
	var step := 1.0 / maxf(_fps(anim), 0.001)
	while _time >= step:
		_time -= step
		if _frame + 1 < _frame_count(anim):
			_frame += 1
			queue_redraw()
		elif bool(anim["loop"]):
			_frame = 0
			queue_redraw()
		else:
			_finished = true
			queue_redraw()
			state_finished.emit(state)
			if state == STATE_ATTACK:
				play(STATE_WALK if moving else STATE_IDLE)
			elif state == STATE_DEATH:
				set_process(false)
			break


## 这一状态的帧数 / 帧率：兵器动作可以在 WEAPON_SPECS 里自带 frames / fps（炮比别的长）。
func _frame_count(anim: Dictionary) -> int:
	if _weapon_acting() and WEAPON_SPECS[weapon].has("frames"):
		return int(WEAPON_SPECS[weapon]["frames"])
	return int(anim["frames"])


func _fps(anim: Dictionary) -> float:
	if _weapon_acting() and WEAPON_SPECS[weapon].has("fps"):
		return float(WEAPON_SPECS[weapon]["fps"])
	return float(anim["fps"])


## 规格图 / 截图里代表「攻击」的那一帧。
func attack_key_frame() -> int:
	if WEAPON_SPECS.has(weapon):
		return int(WEAPON_SPECS[weapon].get("key", 1))
	return 1


func _draw() -> void:
	var rect := Rect2(
		Vector2(-SPRITE_SIZE, -SPRITE_SIZE) * 0.5,
		Vector2(SPRITE_SIZE, SPRITE_SIZE))
	# 纸底 + 米字格：通用背景，永远不动。
	if paper_texture != null:
		draw_texture_rect(paper_texture, rect, false)
	if mi_texture != null:
		draw_texture_rect(mi_texture, rect, false)
	# 死亡：字散成粒子飘走，格子留下。
	if state == STATE_DEATH:
		var dust: Variant = _dust()
		if dust != null:
			_draw_dust(dust)
		return
	# 文字层：平时兵器收在字里（有 <字>_body.png 的字，文字层已含兵器；没有的再叠一层兵器）；
	# 攻击 / 干活时换成不含兵器的字身（有 <字>_attack.png 的换成横条里这一帧），兵器单独按 WEAPON_SPECS 动。
	var pose := _pose()
	var offset: Vector2 = pose["offset"]
	var acting := _weapon_acting()
	if texture != null:
		var rot: float = pose["rot"]
		var scl: float = pose["scale"]
		var alpha: float = pose["alpha"]
		var body := _split_body()
		var strip := _attack_strip()
		draw_set_transform(offset, rot, Vector2(scl, scl))
		if acting and strip != null:
			draw_texture_rect_region(strip, rect,
				Rect2(_frame * SPRITE_SIZE, 0, SPRITE_SIZE, SPRITE_SIZE), Color(1, 1, 1, alpha))
		elif acting and body != null:
			draw_texture_rect(body, rect, false, Color(1, 1, 1, alpha))
		else:
			draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))
		if weapon_texture != null and not acting and body == null and strip == null:
			draw_texture_rect(weapon_texture, rect, false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if acting:
		_draw_weapon(rect, offset)


## 兵器拆出来单独动：兵种攻击、民干活。
func _weapon_acting() -> bool:
	if weapon_texture == null or not WEAPON_SPECS.has(weapon):
		return false
	return state == STATE_ATTACK or state == STATE_WORK


## 兵器拆出来时的字身：<字>_glyph.png 旁边有 <字>_body.png 才用（兵器收在字里当一笔的字）。
static var _body_cache := {}


func _split_body() -> Texture2D:
	if texture == null or weapon_texture == null or not texture.resource_path.ends_with("_glyph.png"):
		return null
	var path := texture.resource_path.trim_suffix("_glyph.png") + "_body.png"
	if not _body_cache.has(path):
		_body_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _body_cache[path]


## 攻击横条：<字>_glyph.png 旁边有 <字>_attack.png（3 帧 × 72 并排）就按帧画它，代替字身。
static var _strip_cache := {}


func _attack_strip() -> Texture2D:
	if texture == null or not texture.resource_path.ends_with("_glyph.png"):
		return null
	var path := texture.resource_path.trim_suffix("_glyph.png") + "_attack.png"
	if not _strip_cache.has(path):
		_strip_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _strip_cache[path]


## 消散粒子：平时那一层字（文字层 + 叠在上面的兵器）的每个不透明像素就是一粒。
## 同一组贴图只取一次像素，所有同字单位共用。
static var _dust_cache := {}


func _dust() -> Variant:
	if texture == null:
		return null
	var overlay: Texture2D = weapon_texture if _split_body() == null and _attack_strip() == null else null
	var key := texture.resource_path + "|" + (overlay.resource_path if overlay != null else "")
	if _dust_cache.has(key):
		return _dust_cache[key]
	var img := _rgba_image(texture)
	if overlay != null:
		var top := _rgba_image(overlay)
		img.blend_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
	var pos := PackedVector2Array()
	var cols := PackedColorArray()
	var half := Vector2(img.get_width(), img.get_height()) * 0.5
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				pos.append(Vector2(x, y) - half)
				cols.append(c)
	var data := {"pos": pos, "cols": cols}
	_dust_cache[key] = data
	return data


static func _rgba_image(tex: Texture2D) -> Image:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## 消散：每粒按「随机 + 偏上先走」错开起飞，起飞后往上飘、往两侧散，由墨褪成赭再淡出；
## 没起飞的粒子留在原位拼成字，所以字是一点点被吹散的。
## 先后与方向由「字 + 粒号 + death_seed」决定：同一次死亡逐帧一致，换 seed 换散法。
func _draw_dust(dust: Dictionary) -> void:
	var anim: Dictionary = ANIMS.get(kind, {}).get(STATE_DEATH, {})
	var step := 1.0 / maxf(float(anim.get("fps", 8.0)), 0.001)
	var t := clampf((float(_frame) + (1.0 if _finished else _time / step)) / float(anim.get("frames", 6)), 0.0, 1.0)
	var pos: PackedVector2Array = dust["pos"]
	var cols: PackedColorArray = dust["cols"]
	var rng := RandomNumberGenerator.new()
	var base := hash(texture.resource_path) + death_seed
	for i in pos.size():
		var p := pos[i]
		rng.seed = base + i * 7919
		var start := DUST_SPREAD * (0.65 * rng.randf() + 0.35 * (p.y / SPRITE_SIZE + 0.5))
		var u := (t - start) / (1.0 - DUST_SPREAD)
		if u <= 0.0:
			draw_rect(Rect2(p, Vector2.ONE), cols[i])
			continue
		if u >= 1.0:
			continue
		var vel := Vector2(rng.randf_range(-8.0, 8.0) + p.x * 0.3, -rng.randf_range(10.0, 24.0))
		var q := (p + vel * (1.0 - (1.0 - u) * (1.0 - u))).round()
		var col := cols[i].lerp(DUST_COLOR, u)
		col.a = 1.0 - u
		draw_rect(Rect2(q, Vector2.ONE * (1.0 if u < 0.25 else 2.0)), col)


## 画一帧兵器：绕 pivot 转、顺 axis 推，伸长时头原样外推、只拉杆身。offset 是字身这一帧的位移，兵器跟着手走。
func _draw_weapon(rect: Rect2, offset: Vector2) -> void:
	var spec: Dictionary = WEAPON_SPECS[weapon]
	var f := _frame
	var pivot: Vector2 = spec["pivot"]
	var axis: Vector2 = spec["axis"]
	var rot := _track(spec, "rot", f, 0.0)
	var push := _track(spec, "push", f, 0.0)
	var ext := _track(spec, "stretch", f, 0.0)
	var col := Color(1, 1, 1, _track(spec, "alpha", f, 1.0))
	var origin := offset + pivot - pivot.rotated(rot) + axis.rotated(rot) * push
	draw_set_transform(origin, rot, Vector2.ONE)
	if ext <= 0.0:
		draw_texture_rect(weapon_texture, rect, false, col)
	elif axis == Vector2.UP:
		var cut: float = spec["head"]
		var cut_y := rect.position.y + cut
		var k := (pivot.y - cut_y + ext) / (pivot.y - cut_y)
		var bottom := pivot.y + (rect.end.y - pivot.y) * k
		draw_texture_rect_region(weapon_texture,
			Rect2(rect.position.x, cut_y - ext, rect.size.x, bottom - cut_y + ext),
			Rect2(0, cut, SPRITE_SIZE, SPRITE_SIZE - cut), col)
		draw_texture_rect_region(weapon_texture,
			Rect2(rect.position.x, rect.position.y - ext, rect.size.x, cut),
			Rect2(0, 0, SPRITE_SIZE, cut), col)
	else:
		var cut: float = spec["head"]
		var cut_x := rect.position.x + cut
		var k := (cut_x - pivot.x + ext) / (cut_x - pivot.x)
		var left := pivot.x - (pivot.x - rect.position.x) * k
		draw_texture_rect_region(weapon_texture,
			Rect2(left, rect.position.y, cut_x + ext - left, rect.size.y),
			Rect2(0, 0, cut, SPRITE_SIZE), col)
		draw_texture_rect_region(weapon_texture,
			Rect2(cut_x + ext, rect.position.y, SPRITE_SIZE - cut, rect.size.y),
			Rect2(cut, 0, SPRITE_SIZE - cut, SPRITE_SIZE), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _track(spec: Dictionary, key: String, f: int, fallback: float) -> float:
	return float(spec[key][f]) if spec.has(key) else fallback


## 占位姿态：正式帧到位后，这里换成「按 state + frame 取贴图」。
func _pose() -> Dictionary:
	var f := _frame
	match state:
		STATE_IDLE:
			return {"offset": Vector2(0, -1.0 if f == 1 else 0.0), "rot": 0.0, "scale": 1.0, "alpha": 1.0}
		STATE_WALK:
			var walk_off := [Vector2(0, 0), Vector2(1, -3), Vector2(0, 0), Vector2(-1, -3)]
			var walk_rot := [0.0, 0.05, 0.0, -0.05]
			return {"offset": walk_off[f], "rot": walk_rot[f], "scale": 1.0, "alpha": 1.0}
		STATE_ATTACK:
			# 近战兵器：字身跟着蓄力 / 出手，幅度小，动作交给兵器
			if weapon in ["spear", "sword", "flag"]:
				var s_off := [Vector2(-2, 0), Vector2(2, -1), Vector2(1, 0)]
				var s_rot := [0.03, 0.04, 0.0]
				return {"offset": s_off[f], "rot": s_rot[f], "scale": 1.0, "alpha": 1.0}
			if weapon == "bow":
				# 弓：拉弓 / 回弹已经画在横条里，字身只跟一点后坐
				var b_off := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 0)]
				var b_rot := [0.0, 0.0, 0.0]
				return {"offset": b_off[f], "rot": b_rot[f], "scale": 1.0, "alpha": 1.0}
			# 炮：拍上时字身被带得往前一顶，爆炸时往上一震
			if weapon == "fire":
				var p_off := [Vector2.ZERO, Vector2(1, 0), Vector2(0, -1), Vector2.ZERO, Vector2.ZERO]
				return {"offset": p_off[f], "rot": 0.0, "scale": 1.0, "alpha": 1.0}
			# 弩（备案）：上弦压低 → 发射时被后坐力顶回 → 回正
			if weapon == "bolt":
				var c_off := [Vector2(0, 1), Vector2(-4, 0), Vector2(-1, 0)]
				var c_rot := [0.0, -0.06, 0.0]
				return {"offset": c_off[f], "rot": c_rot[f], "scale": 1.0, "alpha": 1.0}
			var atk_off := [Vector2(-3, 0), Vector2(7, -1), Vector2(0, 0)]
			var atk_rot := [-0.09, 0.08, 0.0]
			var atk_scale := [1.0, 1.05, 1.0]
			return {"offset": atk_off[f], "rot": atk_rot[f], "scale": atk_scale[f], "alpha": 1.0}
		STATE_WORK:
			var work_off := [Vector2(0, 0), Vector2(0, 2), Vector2(0, 0)]
			var work_rot := [0.0, -0.09, 0.0]
			return {"offset": work_off[f], "rot": work_rot[f], "scale": 1.0, "alpha": 1.0}
	return {"offset": Vector2.ZERO, "rot": 0.0, "scale": 1.0, "alpha": 1.0}
