# art/ — 文字兵像素资产

## 现行版本：米字格底 + 像素「兵」

字用黑体 50 px 阈值化成像素；外面套一个**圆角正方形米字格**当底座，字压在格线上。
这样它不再是一坨悬空的黑字，而是一枚可点选的"活字块"。

| 文件 | 说明 |
|---|---|
| `tile/tile_bing.aseprite` | **源文件**：64 × 64，内置项目 5 色板 |
| `tile/tile_paper.png` | **纸底**（通用素材）：64 圆角方块填纸色，透明背景 |
| `tile/mi_grid.png` | **米字格**（通用素材）：格口 + 米字线，透明背景；不含纸底、不含血条 |
| `tile/<字>_glyph.png` | **文字层**（民 / 兵 / 弓 / 弩 / 士 / 将）：字 + 1 px 白描边；兵 / 弓 只是字身 |
| `tile/<字>_weapon.png` | **兵器层**（兵 = 矛、弓 = 箭）：独立层，攻击时单独动；只有兵 / 弓有 |
| `tile/tile_bing.png` | 合成图（纸底 + 米字格 + 文字），留档 / 单图用途；游戏读上面三张 |
| `ui/hp_bar_bg.png` | **血条底**：60 × 9，外圆角 4；珊瑚红 `#c4574a` + 1 px 白内线 + 1 px 墨外廓 |
| `ui/hp_bar_fill.png` | **血条盖**：56 × 5，圆角 2；青玉绿 `#5fc08a`，游戏里按血量裁宽 |
| `tile/tile_qiu.aseprite` / `.png` | **已废弃**：原「丘 · 掉一格」。2026-11-28 取消拆字退化，血量改由横条显示（`DESIGN.md` §2.15），源文件留档 |
| `px/<字>.png` | 光字版（民 / 兵 / 弓 / 弩 / 士 / 将），48 × 56，不带格、不带白边 |
| `tile_preview.png` | 6× 大图 + 游戏内 2× + 1× 实际像素 |
| `pixel_bing_preview.png` | 上一版（只有字，没有格） |

**三层，各管各的**：`tile_paper.png`（纸底）+ `mi_grid.png`（米字格）+ `<字>_glyph.png`（文字）。前两张是所有字共用的通用素材，静止；**动画只动文字层**；**血条不画进任何一张素材**，是 `ui/` 下的两条独立素材，由 `UnitToken` 画在格子下部。

**方块规格**：画布 72 × 72；格子 64 × 64（边距 4）；圆角 5；格口 1 px 淡朱 `#c0766a`（朱 62% 混纸）；
米字 1 px 淡朱 `#d2a292`（朱 38% 混纸），竖中 / 横中 / 两斜，从格口内角到对角，实线。
纸底在 `tile_paper.png`，格口与米字在 `mi_grid.png`；文字层是透明的 72 × 72，只有字和白边。

**字规格**：六个字各自按「最大不超 44 × 44」挑字号（黑体 48–52 px 阈值化），
居中（每边留 10 px），墨 `#1f1b16`，外加 **1 px 纯白 `#ffffff` 外描边**（8 邻域外扩）。
字形尺寸：兵 48×46（含矛）· 民 44×44 · 弓 48×44（含箭）· 弩 43×44 · 士 44×43 · 将 44×44。

**兵器字（兵 / 弓）**：兵的右腿（捺）改成矛（刃伸出字外），弓的中横改成箭（杆穿弓、箭头出字）；只改这一笔，其余笔画不动。兵器**单独一层**：`px/<字>_body.png` 是字身、`px/<字>_weapon.png` 是兵器；游戏里 `bing_glyph.png` / `bing_weapon.png` 叠着画，攻击时兵器单独动（兵挥砍、弓射箭）。

> 纯白在 5 色主色板之外，是**按决定加入的描边/状态色**，不参与主色板推导。
> 后果要记住：地面单位白边之后，设计稿 §2.12「墙顶用米白描边」会比地面更暗——
> 上墙的靠色得改成「白边 2 px / 投影 / 字号大 1 档」，不能再用米白。

**血条不画进贴图**：纸底、米字格、文字三层都不含血条；血条是 `ui/hp_bar_bg.png`（珊瑚红底 + 白内线 + 墨外廓）叠 `hp_bar_fill.png`（青玉绿，按血量裁宽），由 `game/scripts/map/unit_token.gd` 画在格子下部（60 × 9）。米字格保持完整。

**动画（兵已接占位动作，正式帧待出）**：每个字一个 `.aseprite`，四个 tag —— `idle` / `walk` / `attack` / `death`（民把 `attack` 换成 `work`）。
帧数：待机 2 · 走路 4 · 攻击 3 · 死亡 4（民死亡 3）；72 × 72，米字格位置不动，只动字与笔触。见 `.docs/DESIGN.md` §2.24。
兵的四态已经在 `UnitToken` 里按这套帧数跑占位动作（静态文字层的位移 / 旋转 / 淡出），正式帧按同一帧数出，替换占位即可，不改状态机。实时演示：`godot --path game res://scenes/bing_anim_proof.tscn`。

**等级记号（朱菱）不归美术**：字块上沿 1–3 枚 5 px 朱色菱形由代码画，不需要为二级 / 三级出新的 tile 或新帧。见 `.docs/DESIGN.md` §2.25。

描边方案留档：`tile/tile_bing_plain.png`（无）、`tile_bing_zhe.png`（赭）、`tile_bing_paper.png`（米白）、`tile_bing_dian.png`（靛）。

`_v1/`（黑体公式填色）、`_v2/`（手排像素 + 宋刻/错版/朱缨）是前两轮，留档对照。

## 给 Godot 的镜像

`game/art/tile/` 是引擎真正读的那一份（`res://` 只能读工程内文件）。
`art/tile/` 改完执行一次：

```powershell
python art/tools/sync_to_game.py
```

> 地图格子的规格（72 px 字块放进 84 px 格）见 `.docs/MAP_GRID.md` §6。
> `sync_to_game.py` 会跳过已废弃的 `tile_qiu.png`。

## 重新生成

```powershell
# 1. 字：黑体阈值化 → px/ 下六个字（民 / 兵 / 弓 / 弩 / 士 / 将；丘留档）
python art/tools/pixelate.py

# 2. 纸底 + 米字格 + 六字文字层 + 合成图
#    → tile/tile_paper.png、tile/mi_grid.png、tile/<字>_glyph.png、tile/tile_bing.png（qiu 留档，不进工程）
python art/tools/build_tile.py

# 3. 血条素材 → ui/hp_bar_bg.png、ui/hp_bar_fill.png
python art/tools/build_hp_bar.py

# 4. 收进 Aseprite 文件（写入 5 色板）
& "G:\Study\Aseprite-v1.3.18.5-Source\build\bin\aseprite.exe" -b --script art/tools/package_tile.lua

# 5. 预览图
python art/tools/build_preview_tile.py

# 终端校对
python art/tools/dump_ascii.py px\bing.png
```

方块参数都在 `build_tile.py` 顶部：`TILE` / `R`（圆角）/ `FRAME_A` / `GUIDE_A`（线浓）；
描边色由 `build(..., outline=)` 决定：`ZHE`（赭，默认）/ `None`（不描）/ `PAPER`（米白）。
