# 守望者·汤和 — game/

Godot 4.7.2 工程。设计文档在 `../.docs/DESIGN.md`，地图网格规格在 `../.docs/MAP_GRID.md`。

## 运行

```powershell
godot --path game
```

主场景一进来就切全屏（设置面板里可切回窗口，窗口默认 1280×720）；要窗口运行就加 `-- --windowed`。画面按 1920×1080 设计基准拉伸（`canvas_items` + `expand`）：窗口不是 16:9 时可见区域变宽或变高，HUD 贴着实际边缘，棋盘在上下 HUD 之间居中，改窗口大小时跟着平移（保留缩放与拖拽）。

## 截图（开发期）

```powershell
# 正常城防图
godot --path game --fullscreen -- --shot

# 东墙被打穿的对照图
godot --path game --fullscreen -- --shot --breach

# 城门血条规格图（各档剩余血量）
godot --path game --fullscreen res://scenes/hp_bar_proof.tscn -- --shot

# 兵的四态动画：帧序规格图
godot --path game --fullscreen res://scenes/bing_anim_proof.tscn -- --strip

# 兵的四态动画：抓 96 帧拼 GIF（960×540）
godot --path game --resolution 960x540 res://scenes/bing_anim_proof.tscn -- --gif

# 守方六字：静态阵容
godot --path game --fullscreen res://scenes/defender_proof.tscn -- --shot

# 守方六字：四态规格图
godot --path game --fullscreen res://scenes/defender_proof.tscn -- --states --shot

# 守方六字：抓 120 帧拼 GIF（960×540）
godot --path game --resolution 960x540 res://scenes/defender_proof.tscn -- --gif

# 敌方出生点：涂鸦贴纸实时预览
godot --path game res://scenes/spawn_mark_proof.tscn

# 敌方出生点：帧序规格图
godot --path game --fullscreen res://scenes/spawn_mark_proof.tscn -- --strip
```

输出到 `../.docs/preview/`：`map_grid_1920.png`、`map_grid_breach_1920.png`、`hp_bar_proof.png`、`bing_anim_strip.png`、`defender_lineup.png`、`defender_states.png`；GIF 帧在 `../_build/gif/` 与 `../_build/gif_defenders/`，由 PIL 拼成 `bing_anim.gif`、`defender_anim.gif`。
动画本身直接跑：`godot --path game res://scenes/defender_proof.tscn`（六字）或 `res://scenes/bing_anim_proof.tscn`（兵）。
截图要 1920×1080：1080p 屏上加 `--fullscreen`（窗口会被任务栏挤掉 19 px，`expand` 会改变画布尺寸）；屏幕比 1080p 大时反过来，把 `--fullscreen` 换成 `--resolution 1920x1080`，否则全屏按屏幕分辨率出图。

## 目录

| 路径 | 内容 |
|---|---|
| `scenes/main.tscn` | 主场景：棋盘 + 单位层 + 悬停层 + HUD（`--shot` 出的 `map_grid_1920.png` 里征兵栏填一组固定种子的字） |
| `scripts/map/grid_style.gd` | 五色板、格距 / 纸缝 / 圆角、圆角方格样式工厂 |
| `scripts/level/level_data.gd` | 关卡 JSON 解析；城郭、四门、12 段墙、十字街由数据生成 |
| `scripts/map/map_board.gd` | 棋盘自绘：一枚格子一枚纸片；缺口不画；城门 / 出生点贴纸 |
| `scripts/map/board_overlay.gd` | 悬停 / 选中 |
| `scripts/map/unit_token.gd` | 活字块（不画血条）+ 四态动画（待机 / 走路 / 攻击 / 死亡；民把攻击换成干活；六字都有兵器层：兵戳矛、弓拉弓射箭（字身形变 + 弦，读 `<字>_attack.png` 横条）、炮的火字旁拍包、包炸开（包读横条，5 帧、10 fps，帧数 / 帧率写在 `WEAPON_SPECS` 里）、士劈剑、将挥旗、民抡锄；死亡时字散成像素粒子飘走） |
| `scripts/map/demo_units.gd` | 守方六字各摆一枚，核对字块、格子与动画；正式单位层另做 |
| `scripts/map/hp_bar.gd` | `HpBar`：矮版像素血条，只给城门用 |
| `scripts/map/spawn_mark.gd` / `spawn_marks.gd` | 敌方出生点涂鸦传送阵 |
| `scripts/dev/hp_bar_proof.gd` | 城门血条规格图；`scenes/hp_bar_proof.tscn` |
| `scripts/dev/bing_anim_proof.gd` | 兵的四态动画演示 / 帧序图 / GIF 帧序列；`scenes/bing_anim_proof.tscn` |
| `scripts/dev/defender_proof.gd` | 守方六字的阵容 / 四态规格图 / GIF 帧序列；`scenes/defender_proof.tscn` |
| `scripts/ui/hud.gd` | HUD 根：顶部居中波次牌、右上设置钮、底部居中征兵栏、设置面板；`TOP_H` / `BOTTOM_H` 是给棋盘让出的上下高度 |
| `scripts/ui/ui_style.gd` | HUD 涂鸦皮：楷体 + 白描边字；`btn_paper` / `btn_zhu` / `panel_doodle` 贴纸九宫（`PrimaryButton` = 朱底） |
| `scripts/ui/wave_badge.gd` | 波次牌 |
| `scripts/ui/recruit_bar.gd` | 征兵栏：征兵钮 + 6 枚备战格；`show_batch()` 换上本次征兵的字 |
| `scripts/ui/recruit_slot.gd` | 备战格一枚 |
| `scripts/ui/settings_panel.gd` | 设置面板 |
| `scripts/army/recruit.gd` | 征兵：按权重随机抽 6 个（兵 35 · 弓 30 · 士 20 · 炮 15） |
| `data/level_01.json` | 宁村所：19×9 棋盘、7×7 城郭 |
| `art/tile/` | `tile_paper.png`（纸底）+ `mi_grid.png`（米字格，通用）+ `<字>_glyph.png` / `_body` / `_weapon` / 攻击横条；从仓库根 `art/tile/` 同步 |
| `art/ui/` | 血条 + HUD 涂鸦按钮 / 面板；从仓库根 `art/ui/` 同步 |
| `art/fx/` / `art/map/` | 出生点 / 城门涂鸦贴纸 |

## 约定

- 五色板之外只用纯白描边（见 `art/README.md`）；地图格不描白边，白边留给单位。
- 格子坐标一律 `Vector2i(col, row)`，左上角 `(0,0)`，正北朝上，海在右侧（东）。
- 一格 = 一个可点区（96 px ≥ 设计稿 §2.19 的 96 px 下限）。
- **字兵不画血条**；城门血条挂在城门贴纸下。
- 单位是棋盘之上的独立节点；棋盘只管「地」，不管「物」。
