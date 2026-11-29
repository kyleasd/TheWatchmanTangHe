class_name UnitToken
extends Node2D

## 一枚活字块：纸底 + 米字格（通用背景，静止）+ 文字层（动画）+ 横条血条。
## 兵种：待机 / 走路 / 攻击 / 死亡；民：待机 / 走路 / 干活 / 死亡（DESIGN §2.24）。
##
## 米字格是通用素材，不绑定任何单位状态；血条是单位自己的一条横条：
## 珊瑚红打底、青玉绿覆盖、1 px 白内线 + 1 px 墨外廓，画在格子下部，不动米字格。
## 动画只动文字层。
##
## 兵器是独立层：兵的捺是一杆矛，攻击时绕胯挥砍；弓的中横是一支箭，攻击时射出去。
##
## 血条：绿 = 剩余血格 / 最大血格，从左往右填；守方 / 攻方共用同一套条。

signal state_finished(state_name: String)

const SPRITE_SIZE := 72.0

## 血条素材（art/ui）：60 × 9 底条（墨外廓 + 白内线 + 珊瑚红）+ 56 × 5 覆盖条
const HP_BAR_BG := preload("res://art/ui/hp_bar_bg.png")
const HP_BAR_FILL := preload("res://art/ui/hp_bar_fill.png")
const HP_BAR_POS := Vector2(-30.0, 22.0)
const HP_BAR_FILL_ORIGIN := Vector2(-28.0, 24.0)
const HP_BAR_FILL_SIZE := Vector2(56.0, 5.0)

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
		"death": {"frames": 4, "fps": 8.0, "loop": false},
	},
	"civilian": {
		"idle": {"frames": 2, "fps": 2.0, "loop": true},
		"walk": {"frames": 4, "fps": 6.0, "loop": true},
		"work": {"frames": 3, "fps": 4.0, "loop": true},
		"death": {"frames": 3, "fps": 6.0, "loop": false},
	},
}

@export var paper_texture: Texture2D   ## 纸底：通用背景，静止
@export var mi_texture: Texture2D      ## 米字格：通用素材，静止
@export var texture: Texture2D         ## 文字层：字 + 白描边，动画只动这一层
@export var weapon_texture: Texture2D  ## 兵器层：兵 = 矛、弓 = 箭；与文字层同画布
@export var max_hp := 2
@export var hp := 2
@export var hostile := false           ## 预留给敌我区分（血条统一绿 / 红）
@export var kind := "soldier"
var weapon := ""                      ## "spear" / "bow" / ""：兵器的攻击方式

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
	var frames: int = kind_anims[state_name]["frames"]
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
	var step := 1.0 / maxf(float(anim["fps"]), 0.001)
	while _time >= step:
		_time -= step
		if _frame + 1 < int(anim["frames"]):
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


func _draw() -> void:
	var rect := Rect2(
		Vector2(-SPRITE_SIZE, -SPRITE_SIZE) * 0.5,
		Vector2(SPRITE_SIZE, SPRITE_SIZE))
	# 纸底 + 米字格：通用背景，永远不动。
	if paper_texture != null:
		draw_texture_rect(paper_texture, rect, false)
	if mi_texture != null:
		draw_texture_rect(mi_texture, rect, false)
	# 文字层：字身；待机 / 走路 / 死亡时兵器跟着字走。
	if texture != null:
		var pose := _pose()
		var offset: Vector2 = pose["offset"]
		var rot: float = pose["rot"]
		var scl: float = pose["scale"]
		var alpha: float = pose["alpha"]
		draw_set_transform(offset, rot, Vector2(scl, scl))
		draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))
		if weapon_texture != null and state != STATE_ATTACK:
			draw_texture_rect(weapon_texture, rect, false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 攻击：兵器独立动——兵挥砍，弓把箭射出去。
	if weapon_texture != null and state == STATE_ATTACK:
		var wp := _weapon_pose()
		var w_origin: Vector2 = wp["origin"]
		var w_rot: float = wp["rot"]
		var w_alpha: float = wp["alpha"]
		draw_set_transform(w_origin, w_rot, Vector2.ONE)
		draw_texture_rect(weapon_texture, rect, false, Color(1, 1, 1, w_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 血条：单位自己的一条，盖在格子下部，跟米字格无关。
	if state != STATE_DEATH and hp > 0 and max_hp > 0:
		_draw_hp_bar(float(hp) / float(max_hp))


## 横条：底条整条画，绿色按血量从左往右裁。
func _draw_hp_bar(frac: float) -> void:
	frac = clampf(frac, 0.0, 1.0)
	draw_texture(HP_BAR_BG, HP_BAR_POS)
	var w := roundi(HP_BAR_FILL_SIZE.x * frac)
	if w <= 0:
		return
	draw_texture_rect_region(
		HP_BAR_FILL,
		Rect2(HP_BAR_FILL_ORIGIN, Vector2(w, HP_BAR_FILL_SIZE.y)),
		Rect2(Vector2.ZERO, Vector2(w, HP_BAR_FILL_SIZE.y)))


## 兵器自己的动作：兵绕胯部挥砍，弓把箭射出去。
func _weapon_pose() -> Dictionary:
	var f := _frame
	if weapon == "spear":
		# 绕胯部（局部 6,7）转：先向下蓄力，再扫到前下方，最后收回
		var pivot := Vector2(6, 4)
		var rots := [0.40, -0.60, -0.25]
		var rot: float = rots[f]
		var c := cos(rot)
		var s := sin(rot)
		var origin := pivot - Vector2(pivot.x * c - pivot.y * s, pivot.x * s + pivot.y * c)
		return {"origin": origin, "rot": rot, "alpha": 1.0}
	if weapon == "bow":
		# 箭从弦上飞出：第 1 帧离弦，第 2 帧飞远并淡出
		var offs := [Vector2.ZERO, Vector2(22, -2), Vector2(56, -4)]
		var alphas := [1.0, 1.0, 0.25]
		return {"origin": offs[f], "rot": 0.0, "alpha": alphas[f]}
	return {"origin": Vector2.ZERO, "rot": 0.0, "alpha": 1.0}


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
			if weapon == "spear":
				var s_off := [Vector2(-1, 0), Vector2(3, 0), Vector2(1, 0)]
				var s_rot := [0.03, -0.06, 0.0]
				return {"offset": s_off[f], "rot": s_rot[f], "scale": 1.0, "alpha": 1.0}
			if weapon == "bow":
				var b_off := [Vector2(-3, 0), Vector2(2, -1), Vector2(0, 0)]
				var b_rot := [-0.05, 0.06, 0.0]
				return {"offset": b_off[f], "rot": b_rot[f], "scale": 1.0, "alpha": 1.0}
			var atk_off := [Vector2(-3, 0), Vector2(7, -1), Vector2(0, 0)]
			var atk_rot := [-0.09, 0.08, 0.0]
			var atk_scale := [1.0, 1.05, 1.0]
			return {"offset": atk_off[f], "rot": atk_rot[f], "scale": atk_scale[f], "alpha": 1.0}
		STATE_WORK:
			var work_off := [Vector2(0, 0), Vector2(0, 2), Vector2(0, 0)]
			var work_rot := [0.0, -0.09, 0.0]
			return {"offset": work_off[f], "rot": work_rot[f], "scale": 1.0, "alpha": 1.0}
		STATE_DEATH:
			var d_off := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 2), Vector2(2, 3)]
			var d_rot := [0.0, 0.16, 0.35, 0.56]
			var d_scale := [1.0, 0.99, 0.97, 0.94]
			var d_alpha := [1.0, 0.8, 0.5, 0.2]
			return {"offset": d_off[f], "rot": d_rot[f], "scale": d_scale[f], "alpha": d_alpha[f]}
	return {"offset": Vector2.ZERO, "rot": 0.0, "scale": 1.0, "alpha": 1.0}
