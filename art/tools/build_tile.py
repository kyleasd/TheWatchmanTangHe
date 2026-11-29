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


def paper_plate():
    """纸底：62 圆角方块填纸色，透明背景。通用素材。"""
    img = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    px = img.load()
    mask = rounded_mask(TILE, R)
    for y in range(TILE):
        for x in range(TILE):
            if mask[y][x]:
                px[M + x, M + y] = PAPER + (255,)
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
    """字身与兵器同画布、同偏移；白描边只加在字身上（兵器是独立层）。"""
    body = Image.open(body_path).convert("RGBA")
    weapon = Image.open(weapon_path).convert("RGBA")
    comp = Image.alpha_composite(body, weapon)
    bb = comp.getbbox()
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    ox = (CANVAS - w) // 2 - bb[0]
    oy = (CANVAS - h) // 2 - bb[1]
    out_body = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    out_body.alpha_composite(body, (ox, oy))
    out_weapon = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    out_weapon.alpha_composite(weapon, (ox, oy))
    add_outline(out_body, WHITE)
    return out_body, out_weapon


WHITE = (255, 255, 255)

# 守方六字：文字层逐字出；兵 / 弓 拆成字身 + 兵器
GLYPHS = ["bing", "min", "gong", "nu", "shi", "jiang"]
SPLIT = {"bing", "gong"}

if __name__ == "__main__":
    bing = build(os.path.join(ART, "px", "bing.png"), "tile_bing", WHITE)
    dump(bing, "tile_bing")
    build(os.path.join(ART, "px", "qiu.png"), "tile_qiu", WHITE)

    # 通用素材：纸底 / 米字格 / 文字层，三者独立
    paper_plate().save(os.path.join(OUT, "tile_paper.png"))
    print("tile_paper.png: 纸底（通用）")
    mi_grid_layer().save(os.path.join(OUT, "mi_grid.png"))
    print("mi_grid.png: 格口 + 米字（通用，无纸底、无血条）")

    for gname in GLYPHS:
        if gname in SPLIT:
            body, weapon = split_tile(
                os.path.join(ART, "px", gname + "_body.png"),
                os.path.join(ART, "px", gname + "_weapon.png"))
            body.save(os.path.join(OUT, gname + "_glyph.png"))
            weapon.save(os.path.join(OUT, gname + "_weapon.png"))
            print(f"{gname}_glyph.png + {gname}_weapon.png: 字身 / 兵器拆层")
        else:
            layer, meta = glyph_layer(os.path.join(ART, "px", gname + ".png"), WHITE)
            layer.save(os.path.join(OUT, gname + "_glyph.png"))
            print(f"{gname}_glyph.png: 字 {meta[0]}x{meta[1]} @ ({meta[2]},{meta[3]})，白描边")

    # 留档：其他描边方案
    build(os.path.join(ART, "px", "bing.png"), "tile_bing_plain", None)
    build(os.path.join(ART, "px", "bing.png"), "tile_bing_zhe", ZHE)
    build(os.path.join(ART, "px", "bing.png"), "tile_bing_paper", PAPER)
    DIAN = (47, 72, 88)
    build(os.path.join(ART, "px", "bing.png"), "tile_bing_dian", DIAN)
