# art/ — 文字兵像素资产

## 现行版本：米字格底 + 像素「兵」

字用黑体 50 px 阈值化成像素（兵 逐像素手绘）；外面套一个**圆角正方形米字格**当底座，字压在格线上。
这样它不再是一坨悬空的黑字，而是一枚可点选的"活字块"。

| 文件 | 说明 |
|---|---|
| `tile/tile_bing.aseprite` | **源文件**：64 × 64，内置项目 5 色板 |
| `tile/tile_paper.png` | **纸底**（通用素材）：64 圆角方块填纸色，透明背景 |
| `tile/mi_grid.png` | **米字格**（通用素材）：格口 + 米字线，透明背景；不含纸底、不含血条 |
| `tile/<字>_glyph.png` | **文字层**（民 / 兵 / 弓 / 炮 / 士 / 将，另有备案的弩）：字 + 兵器 + 1 px 白描边（平时画这张）；弓、炮只有字 |
| `tile/<字>_body.png` | **字身层**：不含兵器的字，只在动作时画（弓、炮没有） |
| `tile/gong_attack.png` | **弓的攻击横条**：216 × 72，3 帧并排（拉满 / 松弦 / 回正），字身形变 + 弦，攻击时代替文字层 |
| `tile/pao_attack.png` | **炮的攻击横条**：360 × 72，5 帧并排，只有「包」（蓄力 / 被拍 / 爆炸 / 冒烟 / 烟散），攻击时代替文字层 |
| `tile/<字>_weapon.png` | **兵器层**（民 = 锄头、兵 = 矛、弓 = 箭、炮 = 火字旁、士 = 剑、将 = 令旗），备案的弩 = 弩箭：带 1 px 白描边，动作时单独动 |
| `tile/tile_bing.png` | 合成图（纸底 + 米字格 + 文字），留档 / 单图用途；游戏读上面三张 |
| `ui/hp_bar_bg.png` | **血条底**：52 × 7，硬边像素圆角 3；珊瑚红 `#c4574a` + 1 px 白内线 + 1 px 墨外廓 |
| `ui/hp_bar_fill.png` | **血条盖**：48 × 3，圆角 1；青玉绿 `#5fc08a`，游戏里按血量裁宽 |
| `ui/btn_paper*.png` | **普通按钮贴纸**：96 × 64 圆润歪边；`_hover` 描朱、`_pressed` 压深。九宫 margin 20 |
| `ui/btn_zhu*.png` | **主按钮贴纸**：同上，朱底（征兵 / 继续） |
| `ui/panel_doodle.png` | **面板贴纸**：128 × 96 半透纸色歪边，波次牌 / 设置面板 / 征兵栏外壳 |
| `px/<字>.png` | 光字版（民 / 兵 / 弓 / 炮 / 士 / 将 + 备案的弩），48 × 56，不带格、不带白边 |
| `tile_preview.png` | 6× 大图 |

**三层，各管各的**：`tile_paper.png`（纸底）+ `mi_grid.png`（米字格）+ `<字>_glyph.png`（文字）。前两张是所有字共用的通用素材，静止；**动画只动文字层**；**血条不画进任何一张素材**；字兵不画血条，`ui/` 下的两条血条素材只给城门用。

**方块规格**：画布 72 × 72；格子 64 × 64（边距 4）；圆角 5；格口 1 px 淡朱 `#c0766a`（朱 62% 混纸）；
米字 1 px 淡朱 `#d2a292`（朱 38% 混纸），竖中 / 横中 / 两斜，从格口内角到对角，实线。
纸底在 `tile_paper.png`，格口与米字在 `mi_grid.png`；文字层是透明的 72 × 72，只有字和白边。

**字规格**：民 / 弓 / 炮 / 弩 / 士 / 将 各自按「最大不超 44 × 44」挑字号（黑体 48–52 px 阈值化）；兵是手绘（见下）。
居中（每边留 10 px），墨 `#1f1b16`，外加 **1 px 纯白 `#ffffff` 外描边**（8 邻域外扩）。
字形尺寸：兵 44×42（矛在字里）· 民 44×44 · 弓 37×44 · 炮 44×43 · 弩 43×44（备案） · 士 44×43 · 将 44×44。

**六个字都有兵器层**（`tile/<字>_weapon.png`，民的是锄头），兵器带 1 px 白描边，攻击（民：干活）时单独动。
除弓、炮以外，`px/<字>_body.png` 是字身、`px/<字>_weapon.png` 是兵器，兵器收在字里当一笔，所以多一张：`tile/<字>_glyph.png` 是字身 + 兵器一起描边（平时画这张，兵器的白边不会切开别的笔画），`tile/<字>_body.png` 是不含兵器的字身，只在动作时和 `<字>_weapon.png` 一起画。`UnitToken` 看到 `<字>_glyph.png` 旁边有 `<字>_body.png` 就按这套走。
每种兵器怎么转、推、伸长写在 `UnitToken.WEAPON_SPECS`（转轴 pivot、伸长时头 / 杆分界 head）；在 `pixelate.py` 里挪了兵器的位置，这张表要跟着改。

**民 / 士 / 将 / 弩（备案）：字体字里圈一笔当兵器**（`pixelate.py` 的 `FONT_WEAPONS`，坐标是 px 画布 48 × 56，对应 `dump_ascii.py` 的输出）：
民的右下斜钩 = 锄头；弩下半「弓」的中横 = 弩箭（右端补箭头）；士的中间一竖 = 剑（剑尖收窄）；将「丬」的长竖 = 旗杆（杆顶补一面朱 `#a4322a` 令旗）。
圈到的墨点归兵器；兵器和别的笔画交叉的地方（士的上横、弩中横两端的拐角）字身也留一份，兵器拆走后字身不缺口。

**弓平时只是字，攻击时整个字拉成弓**（`build_tile.py` 的 `build_bow()`，参数在 `BOW_*`）：顶横左端、钩尖是两个弓梢，右侧折笔是弓背。`gong_attack.png` 三帧——拉满：弓梢往左弯 4 px、弓背往右鼓 2 px，弦从两个弓梢拉成 V 形、拉到字左边；松弦：弓身回弹过头一点，弦绷直；回正：弦变淡。字身形变是逐行横移 + 竖向微缩、最近邻取样，像素不糊；弦是 1 px 墨线、不加白边。`gong_weapon.png` 是箭：2 px 箭杆从拉满的弦一直搭到弓背外，右端箭头，带白描边，由 `WEAPON_SPECS["bow"]` 射出去。

**炮：火字旁拍包，包炸开**（`build_tile.py` 的 `build_pao()`，参数在 `PAO_*`）：平时就是光字。字按连通块拆成（numpy + scipy）「火」（块中心在 tile 第 `PAO_SPLIT` 列左边）和「包」。`pao_weapon.png` 是火（带白边），攻击时由 `WEAPON_SPECS["fire"]` 绕火的脚后仰 → 甩过去拍在包上 → 弹回；`pao_attack.png` 是包的 5 帧，按 `PAO_FRAMES`：原样 → 被拍时以右下角为锚挤扁（×0.9 / ×1.04）→ 炸开（略放大，朱色十角星 + 白芯 + 七粒墨渣，带白边）→ 半透明赭烟 → 烟上移变淡。炮的攻击在 `WEAPON_SPECS` 里自带 `frames: 5`、`fps: 10`，规格图取第 2 帧（爆炸，`key`）。

**兵是手绘的象形字**（`pixelate.py` 的 `draw_bing()`，不走字体）：「兵」= 丘 + 八，八是两条腿；最长的那一横就是矛：3 px 矛杆贴着两腿顶端横过整个字，右端一个叶形矛头（`BING_HEAD` 列往右），长度和一笔一样、不出字；丘中间那一竖还是普通笔画。字身笔画统一 4 px。攻击是平刺：矛整杆往右，回抽 4 px 蓄力 → 捅出 4 px 且矛杆伸长 18 px → 收回到 1 px、伸长 6 px。伸长只拉矛杆（以矛尾为原点），矛头（`tile/bing_weapon.png` 第 49 列往右）原样外推。

> 纯白在 5 色主色板之外，是**按决定加入的描边/状态色**，不参与主色板推导。
> 后果要记住：地面单位白边之后，设计稿 §2.12「墙顶用米白描边」会比地面更暗——
> 上墙的靠色得改成「白边 2 px / 投影 / 字号大 1 档」，不能再用米白。

**血条只给城门**：字兵不画血条；城门血条是 `ui/hp_bar_bg.png`（珊瑚红底 + 白内线 + 墨外廓）叠 `hp_bar_fill.png`（青玉绿，按血量裁宽），由 `game/scripts/map/hp_bar.gd`（`HpBar`）按整数倍放大绘制。

**动画（兵已接占位动作，正式帧待出）**：每个字一个 `.aseprite`，四个 tag —— `idle` / `walk` / `attack` / `death`（民把 `attack` 换成 `work`）。
帧数：待机 2 · 走路 4 · 攻击 3（炮 5）· 死亡 6；72 × 72，米字格位置不动，只动字与笔触。见 `.docs/DESIGN.md` §2.24。
兵的四态已经在 `UnitToken` 里按这套帧数跑占位动作（静态文字层的位移 / 旋转 / 淡出），正式帧按同一帧数出，替换占位即可，不改状态机。
**死亡不出帧**：`UnitToken` 直接读文字层（已含兵器）的像素，每个不透明像素当一粒粒子，逐粒错开起飞、往上飘散、由墨褪成赭再淡出，不需要额外素材。实时演示：`godot --path game res://scenes/bing_anim_proof.tscn`。

**等级记号（朱菱）不归美术**：字块上沿 1–3 枚 5 px 朱色菱形由代码画，不需要为二级 / 三级出新的 tile 或新帧。见 `.docs/DESIGN.md` §2.25。

## 特效帧

| 文件 | 说明 |
|---|---|
| `fx/spawn_mark.png` | **敌方出生点**：704 × 88，8 帧简单涂鸦传送阵（同心歪圆脉冲）；白描边；**不垫白底格**；10 fps。生成：`python art/tools/build_spawn_mark.py` |

## 地图装饰

| 文件 | 说明 |
|---|---|
| `map/gate_source_*.png` | **城门 AI 涂鸦源图**（完好 / 裂纹 / 破损），透明底 |
| `map/gate.png` | **城门贴纸**：264 × 88，3 帧；AI 生图抠透明后缩到 88；**不垫白底格**，边长 ≤ 格面；血条在贴纸正下方。生成：`python art/tools/build_gate.py` |

## 给 Godot 的镜像

`game/art/tile/` 是引擎真正读的那一份（`res://` 只能读工程内文件）。
`art/tile/` 改完执行一次：

```powershell
python art/tools/sync_to_game.py
```

> 地图格子的规格（72 px 字块放进 84 px 格）见 `.docs/MAP_GRID.md` §6。

## 重新生成

```powershell
# 1. 字：黑体阈值化（兵 手绘）→ px/ 下六个字（民 / 兵 / 弓 / 炮 / 士 / 将）+ 备案的弩
python art/tools/pixelate.py

# 2. 纸底 + 米字格 + 六字文字层 + 合成图
#    → tile/tile_paper.png、tile/mi_grid.png、tile/<字>_glyph.png、tile/tile_bing.png
python art/tools/build_tile.py

# 3. 城门血条素材 → ui/hp_bar_bg.png、ui/hp_bar_fill.png
python art/tools/build_hp_bar.py

# 3b. HUD 涂鸦按钮 / 面板
python art/tools/build_ui_doodle.py

# 3c. 敌方出生点涂鸦动画 → fx/spawn_mark.png
python art/tools/build_spawn_mark.py

# 3d. 城门三档 → map/gate.png
python art/tools/build_gate.py


# 4. 收进 Aseprite 文件（写入 5 色板）
& "G:\Study\Aseprite-v1.3.18.5-Source\build\bin\aseprite.exe" -b --script art/tools/package_tile.lua

# 5. 预览图
python art/tools/build_preview_tile.py

# 终端校对
python art/tools/dump_ascii.py px\bing.png
```

方块参数都在 `build_tile.py` 顶部：`TILE` / `R`（圆角）/ `FRAME_A` / `GUIDE_A`（线浓）；
描边色由 `build(..., outline=)` 决定：`ZHE`（赭，默认）/ `None`（不描）/ `PAPER`（米白）。
