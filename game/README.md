# 守望者·汤和 — game/

Godot 4.7.2 工程。设计文档在 `../.docs/DESIGN.md`，地图网格规格在 `../.docs/MAP_GRID.md`。

## 运行

```powershell
godot --path game
```

默认窗口 1280×720，画面按 1920×1080 设计基准拉伸（`canvas_items` + `expand`）。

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
```

输出到 `../.docs/preview/`：`map_grid_1920.png`、`map_grid_breach_1920.png`、`hp_bar_proof.png`、`bing_anim_strip.png`、`defender_lineup.png`、`defender_states.png`；GIF 帧在 `../_build/gif/` 与 `../_build/gif_defenders/`，由 PIL 拼成 `bing_anim.gif`、`defender_anim.gif`。
动画本身直接跑：`godot --path game res://scenes/defender_proof.tscn`（六字）或 `res://scenes/bing_anim_proof.tscn`（兵）。
截图要 1920×1080：1080p 屏上加 `--fullscreen`（窗口会被任务栏挤掉 19 px，`expand` 会改变画布尺寸）；屏幕比 1080p 大时反过来，把 `--fullscreen` 换成 `--resolution 1920x1080`，否则全屏按屏幕分辨率出图。

## 目录

| 路径 | 内容 |
|---|---|
| `scenes/main.tscn` | 主场景：棋盘 + 单位层 + 悬停层 + HUD |
| `scripts/map/grid_style.gd` | 五色板、格距 / 纸缝 / 圆角、圆角方格样式工厂 |
| `scripts/level/level_data.gd` | 关卡 JSON 解析；城郭、四门、12 段墙、十字街由数据生成 |
| `scripts/map/map_board.gd` | 棋盘自绘：一枚格子一枚纸片；缺口不画 |
| `scripts/map/board_overlay.gd` | 悬停 / 选中 |
| `scripts/map/unit_token.gd` | 活字块（不画血条）+ 四态动画（待机 / 走路 / 攻击 / 死亡；民把攻击换成干活；六字都有兵器层：兵戳矛、弓拉弓射箭（字身形变 + 弦，读 `<字>_attack.png` 横条）、炮的火字旁拍包、包炸开（包读横条，5 帧、10 fps，帧数 / 帧率写在 `WEAPON_SPECS` 里）、士劈剑、将挥旗、民抡锄；死亡时字散成像素粒子飘走） |
| `scripts/map/demo_units.gd` | 守方六字各摆一枚，核对字块、格子与动画；正式单位层另做 |
| `scripts/map/hp_bar.gd` | `HpBar`：圆角横条血条（珊瑚红底 / 青玉绿盖 / 白内线 + 墨外廓），只给城门用 |
| `scripts/dev/hp_bar_proof.gd` | 城门血条规格图；`scenes/hp_bar_proof.tscn` |
| `scripts/dev/bing_anim_proof.gd` | 兵的四态动画演示 / 帧序图 / GIF 帧序列；`scenes/bing_anim_proof.tscn` |
| `scripts/dev/defender_proof.gd` | 守方六字的阵容 / 四态规格图 / GIF 帧序列；`scenes/defender_proof.tscn` |
| `scripts/ui/game_hud.gd` | 顶栏 / 底栏 |
| `data/level_01.json` | 宁村所：19×9 棋盘、7×7 城郭 |
| `art/tile/` | `tile_paper.png`（纸底）+ `mi_grid.png`（米字格，通用）+ `<字>_glyph.png`（民 / 兵 / 弓 / 炮 / 士 / 将六字文字层，弩备案）；从仓库根 `art/tile/` 同步 |
| `art/ui/` | `hp_bar_bg.png`（珊瑚红底 + 白内线 + 墨外廓，外圆角 4）+ `hp_bar_fill.png`（青玉绿盖，圆角 2）；从仓库根 `art/ui/` 同步 |

## 约定

- 五色板之外只用纯白描边（见 `art/README.md`）；地图格不描白边，白边留给单位。
- 格子坐标一律 `Vector2i(col, row)`，左上角 `(0,0)`，正北朝上，海在右侧（东）。
- 一格 = 一个可点区（96 px ≥ 设计稿 §2.19 的 96 px 下限）。
- **字不换形**：血量由格子下部的圆角横条表示（珊瑚红底 / 青玉绿盖 / 白内线 + 墨外廓），掉血绿条变短；米字格是通用素材，保持完整。
- 单位是棋盘之上的独立节点；棋盘只管「地」，不管「物」。
