import math
import os
from PIL import Image

ART = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\", "/") + "/"
OUT = os.path.join(ART, "tile")
os.makedirs(OUT, exist_ok=True)

INK = (31, 27, 22)
PAPER = (239, 230, 210)
ZHU = (164, 50, 42)
ZHE = (138, 90, 59)

CANVAS = 72
TILE = 64
M = (CANVAS - TILE) // 2
R = 5

FRAME_A = 0.62
GUIDE_A = 0.38


def blend(c, paper, a):
    return tuple(int(round(c[i] * a + paper[i] * (1 - a))) for i in range(3))


FRAME = blend(ZHU, PAPER, FRAME_A)
GUIDE = blend(ZHU, PAPER, GUIDE_A)


def rounded_mask(size, radius):
    m = [[False] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            cx = min(max(x, radius), size - 1 - radius)
            cy = min(max(y, radius), size - 1 - radius)
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy <= radius * radius + radius:
                m[y][x] = True
    return m


def outline_pts(mask, size):
    pts = set()
    for y in range(size):
        xs = [x for x in range(size) if mask[y][x]]
        if xs:
            pts.add((xs[0], y))
            pts.add((xs[-1], y))
    for x in range(size):
        ys = [y for y in range(size) if mask[y][x]]
        if ys:
            pts.add((x, ys[0]))
            pts.add((x, ys[-1]))
    return pts


def bres(x0, y0, x1, y1):
    pts = []
    dx, dy = abs(x1 - x0), abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx - dy
    x, y = x0, y0
    while True:
        pts.append((x, y))
        if x == x1 and y == y1:
            break
        e2 = 2 * err
        if e2 > -dy:
            err -= dy
            x += sx
        if e2 < dx:
            err += dx
            y += sy
    return pts


# 字块纸底：白底 + 灰边 + 底部黑影（米字格另作备用，不叠在这张上）
PLATE_FILL = (255, 255, 255)
PLATE_LINE = (154, 154, 154)
PLATE_SHADOW = (0, 0, 0, 72)  # 黑 · 约 28% 透明
PLATE_SHADOW_DY = 3


def paper_plate():
    """纸底：白底灰边圆角方块 + 底部黑影，透明背景。通用素材。"""
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    px = img.load()
    mask = rounded_mask(TILE, R)
    # 先画底部阴影（下移），再铺白底与灰边
    for y in range(TILE):
        for x in range(TILE):
            if not mask[y][x]:
                continue
            sx, sy = M + x, M + y + PLATE_SHADOW_DY
            if 0 <= sx < CANVAS and 0 <= sy < CANVAS and px[sx, sy][3] == 0:
                px[sx, sy] = PLATE_SHADOW
    for y in range(TILE):
        for x in range(TILE):
            if mask[y][x]:
                px[M + x, M + y] = PLATE_FILL + (255,)
    for x, y in outline_pts(mask, TILE):
        px[M + x, M + y] = PLATE_LINE + (255,)
    return img


def mi_grid_layer():
    """米字格：格口 + 米字线，透明背景。通用素材，不画纸底、不带血条。"""
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    px = img.load()
    mask = rounded_mask(TILE, R)

    # 格口 1px
    for x, y in outline_pts(mask, TILE):
        px[M + x, M + y] = FRAME + (255,)

    # 米字 1px
    lo, hi = 1, TILE - 2
    mid = TILE // 2
    for pts in (
        bres(mid, lo, mid, hi),
        bres(lo, mid, hi, mid),
        bres(lo, lo, hi, hi),
        bres(hi, lo, lo, hi),
    ):
        for x, y in pts:
            if mask[y][x]:
                px[M + x, M + y] = GUIDE + (255,)
    return img


def glyph_layer(glyph_path, outline=None):
    """文字层：字 + 白描边，透明背景。动画只动这一层。"""
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    px = img.load()
    g = Image.open(glyph_path).convert("RGBA")
    g = g.crop(g.getbbox())
    gw, gh = g.size
    gp = g.load()
    gx = (CANVAS - gw) // 2
    gy = (CANVAS - gh) // 2

    def ink(x, y):
        return 0 <= x < gw and 0 <= y < gh and gp[x, y][3] > 128

    # 描边（8 邻域外扩 1px）
    if outline:
        for y in range(-1, gh + 1):
            for x in range(-1, gw + 1):
                if ink(x, y):
                    continue
                hit = False
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if ink(x + dx, y + dy):
                            hit = True
                if hit:
                    cx, cy = gx + x, gy + y
                    if 0 <= cx < CANVAS and 0 <= cy < CANVAS:
                        px[cx, cy] = outline + (255,)

    img.alpha_composite(g, (gx, gy))
    return img, (gw, gh, gx, gy)


def build(glyph_path, out_name, outline=None):
    """合成图：纸底 + 米字格 + 文字，留档 / 单图用途。"""
    img = paper_plate()
    img.alpha_composite(mi_grid_layer())
    layer, meta = glyph_layer(glyph_path, outline)
    img.alpha_composite(layer)
    print(f"{out_name}: 字 {meta[0]}x{meta[1]} @ ({meta[2]},{meta[3]})，描边 {outline}")
    img.save(os.path.join(OUT, out_name + ".png"))
    return img


def dump(img, title=""):
    px = img.load()
    w, h = img.size
    print(f"--- {title} {w}x{h} ---")
    for y in range(h):
        row = []
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 30:
                row.append(" ")
            elif (r, g, b) == INK:
                row.append("#")
            elif (r, g, b) == PAPER:
                row.append(".")
            elif (r, g, b) == ZHE:
                row.append("+")
            elif (r, g, b) == FRAME:
                row.append("o")
            elif (r, g, b) == GUIDE:
                row.append(":")
            else:
                row.append("?")
        print("".join(row))


def add_outline(img, color):
    px = img.load()
    edge = []
    for y in range(CANVAS):
        for x in range(CANVAS):
            if px[x, y][3] > 0:
                continue
            hit = False
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < CANVAS and 0 <= ny < CANVAS and px[nx, ny][3] > 128:
                        hit = True
            if hit:
                edge.append((x, y))
    for x, y in edge:
        px[x, y] = color + (255,)
    return img


def split_tile(body_path, weapon_path):
    """字身与兵器同画布、同偏移，按两者合起来居中。
    返回 (字身, 兵器, 合成)：字身 / 兵器各自加白描边（动作时分开画），
    合成是两者一起描边（平时画这张，兵器的白边不会切开别的笔画）。"""
    body = Image.open(body_path).convert("RGBA")
    weapon = Image.open(weapon_path).convert("RGBA")
    comp = Image.alpha_composite(body, weapon)
    bb = comp.getbbox()
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    ox = (CANVAS - w) // 2 - bb[0]
    oy = (CANVAS - h) // 2 - bb[1]
    out = []
    for im in (body, weapon, comp):
        layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        layer.alpha_composite(im, (ox, oy))
        add_outline(layer, WHITE)
        out.append(layer)
    return tuple(out)


WHITE = (255, 255, 255)

# 弓：平时就是黑体「弓」；攻击时字当弓用——顶横左端、钩尖是两个弓梢，右侧折笔是弓背。
# 攻击 3 帧（拉满 / 松弦 / 回正）预先画成横条 gong_attack.png：字身按帧形变，弦是 1 px 墨线、不加白边；
# 箭是 gong_weapon.png，搭在拉满的弦上，由 UnitToken 按 WEAPON_SPECS["bow"] 射出去。坐标都是 px 画布（48 × 56）。
BOW_TIPS = ((4, 5), (23, 45))   # 两个弓梢
BOW_CY, BOW_HY = 25.5, 21.0     # 形变的竖向中心 / 半高
BOW_ARROW_Y = 22                # 箭杆上沿那一行（2 px 粗），穿过左竖和弓背之间的空白
BOW_NOCK_X = -3                 # 拉满时弦被拉到的位置 = 箭尾
BOW_HEAD_X = 41                 # 箭头底边所在列
# 每帧：弓梢往弦那边弯 tip、弓背往外鼓 belly、竖向缩放 sy、弦是否拉成 V、弦的不透明度
BOW_FRAMES = [
    {"tip": 4.0, "belly": 2.0, "sy": 0.98, "drawn": True, "string_a": 255},
    {"tip": -1.5, "belly": -0.5, "sy": 1.0, "drawn": False, "string_a": 255},
    {"tip": 0.0, "belly": 0.0, "sy": 1.0, "drawn": False, "string_a": 110},
]


def _bow_dx(y, f, cy):
    """这一帧第 y 行的横移：弓梢往弦那边弯、弓背往外鼓。"""
    v = (y - cy) / BOW_HY
    return f["belly"] - (f["tip"] + f["belly"]) * v * v


def _bow_warp(src, f, cy):
    """字身按一帧的参数形变（反向取样，最近邻，像素不糊）。"""
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    sp, op = src.load(), out.load()
    for y in range(src.height):
        iy = int(round(cy + (y - cy) / f["sy"]))
        dx = _bow_dx(iy, f, cy)
        for x in range(src.width):
            ix = int(round(x - dx))
            if 0 <= ix < src.width and 0 <= iy < src.height and sp[ix, iy][3] > 128:
                op[x, y] = sp[ix, iy]
    return out


def build_bow(px_path):
    """弓：返回 (文字层, 攻击横条 3 × 72, 箭)。"""
    from PIL import ImageDraw
    src = Image.open(px_path).convert("RGBA")
    bb = src.getbbox()
    ox = (CANVAS - (bb[2] - bb[0])) // 2 - bb[0]
    oy = (CANVAS - (bb[3] - bb[1])) // 2 - bb[1]
    cy = BOW_CY + oy
    plain = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    plain.alpha_composite(src, (ox, oy))
    glyph = add_outline(plain.copy(), WHITE)

    strip = Image.new("RGBA", (CANVAS * len(BOW_FRAMES), CANVAS), (0, 0, 0, 0))
    for i, f in enumerate(BOW_FRAMES):
        frame = add_outline(_bow_warp(plain, f, cy), WHITE)
        tips = []
        for tx, ty in BOW_TIPS:
            y = ty + oy
            tips.append((round(tx + ox + _bow_dx(y, f, cy)), round(cy + (y - cy) * f["sy"])))
        pts = [tips[0], (BOW_NOCK_X + ox, BOW_ARROW_Y + oy), tips[1]] if f["drawn"] else tips
        px = frame.load()
        for a, b in zip(pts, pts[1:]):
            for x, y in bres(*a, *b):
                if 0 <= x < CANVAS and 0 <= y < CANVAS:
                    px[x, y] = INK + (f["string_a"],)
        strip.alpha_composite(frame, (i * CANVAS, 0))

    arrow = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    d = ImageDraw.Draw(arrow)
    ay, tail, head = BOW_ARROW_Y + oy, BOW_NOCK_X + ox, BOW_HEAD_X + ox
    d.rectangle((tail, ay, head - 1, ay + 1), fill=INK + (255,))
    d.polygon([(head, ay - 2), (head + 4, ay + 0.5), (head, ay + 3)], fill=INK + (255,))
    add_outline(arrow, WHITE)
    print(f"bow: offset ({ox},{oy})  arrow tail x={tail} head col={head} y={ay}..{ay + 1}")
    return glyph, strip, arrow


# 炮：平时就是黑体「炮」；攻击时「火」字旁拆出来当兵器（pao_weapon.png），往后一仰、甩过去拍在「包」上，
# 「包」被拍扁一下随即炸开、冒烟。「包」这边的帧预先画成横条 pao_attack.png（5 帧：蓄力 / 拍上 / 爆炸 / 冒烟 / 烟散），
# 「火」的摆动由 UnitToken 按 WEAPON_SPECS["fire"] 画。火 / 包按连通块分：块的中心在 tile 第 PAO_SPLIT 列左边的归火。
PAO_SPLIT = 30
# 每帧「包」的样子：缩放 sx / sy（以包的右下角为锚：被拍时往右挤扁）、爆炸、烟（0 / 1 / 2：浓 / 淡）
PAO_FRAMES = [
    {"sx": 1.0, "sy": 1.0},
    {"sx": 0.9, "sy": 1.04},
    {"sx": 1.06, "sy": 1.06, "blast": True},
    {"sx": 1.0, "sy": 1.0, "smoke": 1},
    {"sx": 1.0, "sy": 1.0, "smoke": 2},
]


def _scale_warp(src, sx, sy, ax, ay):
    """以 (ax, ay) 为锚缩放（反向取样，最近邻，像素不糊）。"""
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    sp, op = src.load(), out.load()
    for y in range(src.height):
        iy = int(round(ay + (y - ay) / sy))
        for x in range(src.width):
            ix = int(round(ax + (x - ax) / sx))
            if 0 <= ix < src.width and 0 <= iy < src.height and sp[ix, iy][3] > 128:
                op[x, y] = sp[ix, iy]
    return out


def _split_fire(img):
    """按连通块把字分成 (火, 包)。"""
    import numpy as np
    from scipy.ndimage import label
    a = np.array(img)
    lab, n = label(a[:, :, 3] > 128, structure=np.ones((3, 3)))
    fire = np.zeros_like(a)
    bao = np.zeros_like(a)
    for i in range(1, n + 1):
        m = lab == i
        dst = fire if np.nonzero(m)[1].mean() < PAO_SPLIT else bao
        dst[m] = a[m]
    return Image.fromarray(fire, "RGBA").copy(), Image.fromarray(bao, "RGBA").copy()


def build_pao(px_path):
    """炮：返回 (文字层, 包的攻击横条 5 × 72, 火)。"""
    from PIL import ImageDraw
    src = Image.open(px_path).convert("RGBA")
    bb = src.getbbox()
    ox = (CANVAS - (bb[2] - bb[0])) // 2 - bb[0]
    oy = (CANVAS - (bb[3] - bb[1])) // 2 - bb[1]
    plain = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    plain.alpha_composite(src, (ox, oy))
    glyph = add_outline(plain.copy(), WHITE)
    fire, bao = _split_fire(plain)

    bb2 = bao.getbbox()
    ax, ay = bb2[2] - 1, bb2[3] - 1
    cx, cy = (bb2[0] + bb2[2]) / 2, (bb2[1] + bb2[3]) / 2
    strip = Image.new("RGBA", (CANVAS * len(PAO_FRAMES), CANVAS), (0, 0, 0, 0))
    for i, f in enumerate(PAO_FRAMES):
        frame = _scale_warp(bao, f["sx"], f["sy"], ax, ay)
        d = ImageDraw.Draw(frame)
        if f.get("blast"):
            # 朱色爆炸：10 角星盖在包上，中间一点白芯，外圈崩出几粒墨渣
            star = []
            for k in range(20):
                a = math.pi * k / 10 + 0.13
                rr = (22 if k % 4 == 0 else 17) if k % 2 == 0 else 10
                star.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
            d.polygon(star, fill=ZHU + (255,))
            d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=WHITE + (255,))
            for k in range(7):
                a = 2 * math.pi * k / 7 + 0.4
                px_, py_ = cx + 25 * math.cos(a), cy + 25 * math.sin(a)
                d.rectangle((px_ - 1, py_ - 1, px_, py_), fill=INK + (255,))
        add_outline(frame, WHITE)
        if f.get("smoke"):
            smoke = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
            sd = ImageDraw.Draw(smoke)
            lift, alpha = (0, 170) if f["smoke"] == 1 else (-6, 90)
            for dx, dy, r in ((-8, -12, 4), (2, -16, 5), (11, -11, 4), (14, -2, 3)):
                x, y = cx + dx, cy + dy + lift
                sd.ellipse((x - r, y - r, x + r, y + r), fill=ZHE + (alpha,))
            frame.alpha_composite(smoke)
        strip.alpha_composite(frame, (i * CANVAS, 0))

    fire = add_outline(fire, WHITE)
    fb = fire.getbbox()
    print(f"pao: fire bbox {fb}  pivot(bottom-left) local ({fb[0] + 2 - 36},{fb[3] - 2 - 36})  bao bbox {bb2}")
    return glyph, strip, fire

# 守方六字（民 / 兵 / 弓 / 炮 / 士 / 将）+ 备案的弩：文字层逐字出；除弓、炮以外都拆成字身 + 兵器（民的是锄头），兵器收在字里当一笔：
# <字>_glyph.png = 字身 + 兵器一起描边（平时画），<字>_body.png = 不含兵器的字身（攻击 / 干活时画），
# <字>_weapon.png = 兵器（动作时单独动）
GLYPHS = ["bing", "min", "gong", "pao", "shi", "jiang", "nu"]

if __name__ == "__main__":
    # 通用素材：纸底 / 米字格 / 文字层，三者独立
    paper_plate().save(os.path.join(OUT, "tile_paper.png"))
    print("tile_paper.png: 纸底（通用）")
    mi_grid_layer().save(os.path.join(OUT, "mi_grid.png"))
    print("mi_grid.png: 格口 + 米字（通用，无纸底、无血条）")

    for gname in GLYPHS:
        if gname == "gong":
            glyph, strip, arrow = build_bow(os.path.join(ART, "px", "gong.png"))
            glyph.save(os.path.join(OUT, "gong_glyph.png"))
            strip.save(os.path.join(OUT, "gong_attack.png"))
            arrow.save(os.path.join(OUT, "gong_weapon.png"))
            print("gong_glyph.png（平时：光字）+ gong_attack.png（攻击 3 帧：形变 + 弦）+ gong_weapon.png（箭）")
            continue
        if gname == "pao":
            glyph, strip, fire = build_pao(os.path.join(ART, "px", "pao.png"))
            glyph.save(os.path.join(OUT, "pao_glyph.png"))
            strip.save(os.path.join(OUT, "pao_attack.png"))
            fire.save(os.path.join(OUT, "pao_weapon.png"))
            print("pao_glyph.png（平时：光字）+ pao_attack.png（包 5 帧：蓄力 / 拍上 / 爆炸 / 冒烟 / 烟散）+ pao_weapon.png（火）")
            continue
        body, weapon, comp = split_tile(
            os.path.join(ART, "px", gname + "_body.png"),
            os.path.join(ART, "px", gname + "_weapon.png"))
        comp.save(os.path.join(OUT, gname + "_glyph.png"))
        body.save(os.path.join(OUT, gname + "_body.png"))
        weapon.save(os.path.join(OUT, gname + "_weapon.png"))
        print(f"{gname}_glyph.png（含兵器）+ {gname}_body.png + {gname}_weapon.png")
        if gname == "bing":
            # 合成图留档：平时的样子
            tile = paper_plate()
            tile.alpha_composite(mi_grid_layer())
            tile.alpha_composite(comp)
            tile.save(os.path.join(OUT, "tile_bing.png"))
            dump(tile, "tile_bing")
