import os
from PIL import Image, ImageDraw, ImageFont

ART = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\", "/") + "/"
OUT = os.path.join(ART, "px")
os.makedirs(OUT, exist_ok=True)

INK = (31, 27, 22)
FONT = r"C:\Windows\Fonts\simhei.ttf"   # 黑体：横竖齐宽，缩到 44 还站得住

CANVAS = (48, 56)
MAXW, MAXH = 44, 44
BASELINE = 47

# 守方六字（民 / 兵 / 弓 / 炮 / 士 / 将）；弩是备案，素材照出
CHARS = [
    ("bing", "兵"),
    ("min", "民"),
    ("gong", "弓"),
    ("pao", "炮"),
    ("nu", "弩"),
    ("shi", "士"),
    ("jiang", "将"),
]


def render(ch, size):
    f = ImageFont.truetype(FONT, size)
    img = Image.new("L", (size * 3, size * 3), 0)
    ImageDraw.Draw(img).text((size, size), ch, font=f, fill=255)
    bb = img.getbbox()
    return img.crop(bb) if bb else None


def binarize(im, t=128):
    return im.point(lambda v: 255 if v >= t else 0)


def pick(ch):
    best = None
    for s in range(36, 60):
        g = render(ch, s)
        if not g:
            continue
        g = binarize(g)
        bb = g.getbbox()
        w, h = bb[2] - bb[0], bb[3] - bb[1]
        if w <= MAXW and h <= MAXH:
            best = (s, g.crop(bb))
    return best


def despeckle(im):
    px = im.load()
    w, h = im.size
    out = im.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y] < 128:
                continue
            nb = 0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny] >= 128:
                    nb += 1
            if nb == 0:
                o[x, y] = 0
    return out


def squeeze_blank_rows(im):
    """删掉字内部整行空行：底横和「八」之间那 1 行缝会让腿飘起来"""
    w, h = im.size
    px = im.load()
    ink = [sum(1 for x in range(w) if px[x, y] >= 128) for y in range(h)]
    drop = {y for y in range(1, h - 1) if ink[y] == 0 and ink[y - 1] > 0 and ink[y + 1] > 0}
    if not drop:
        return im, 0
    out = Image.new("L", (w, h - len(drop)), 0)
    i = 0
    for y in range(h):
        if y in drop:
            continue
        out.paste(im.crop((0, y, w, y + 1)), (0, i))
        i += 1
    return out, len(drop)


def to_rgba(im, baseline=BASELINE, canvas=CANVAS, color=INK):
    w, h = im.size
    x = (canvas[0] - w) // 2
    y = baseline - h + 1
    out = Image.new("RGBA", canvas, (0, 0, 0, 0))
    px = im.load()
    o = out.load()
    for j in range(h):
        for i in range(w):
            if px[i, j] >= 128:
                o[x + i, y + j] = color + (255,)
    return out


def dump(im, title=""):
    px = im.load()
    w, h = im.size
    print(f"--- {title} {w}x{h} ---")
    for y in range(h):
        print("".join("#" if px[x, y] >= 128 else "." for x in range(w)))


# 兵：不用字体，逐像素手绘成一个横握长矛的兵。
# 「兵」= 丘 + 八：八是两条腿；最长的那一横就是矛——3 px 矛杆贴着两腿顶端横过整个字，
# 右端一个叶形矛头，长度和一笔一样、不出字。字身笔画统一 4 px。
BING_SIZE = (44, 42)
BING_S = 4
BING_LONG = 24                           # 长横（矛）顶行；八从下一笔接着往下
BING_HEAD = 35                           # 矛头起始列，往右是矛头


def draw_bing():
    """返回 (字身, 矛) 两张 L 图，同画布。"""
    o, S = 0, BING_S
    body = Image.new("L", BING_SIZE, 0)
    d = ImageDraw.Draw(body)
    # 顶撇：从左竖顶端斜向右上
    d.polygon([(4, o + 4), (36, o + 0), (37, o + 3), (4, o + 8)], fill=255)
    # 左竖、中横、中竖（中横到长横）
    d.rectangle((4, o + 4, 7, o + BING_LONG + S - 1), fill=255)
    d.rectangle((4, o + 12, 37, o + 15), fill=255)
    d.rectangle((20, o + 12, 23, o + BING_LONG), fill=255)
    # 八：左撇、右点
    d.line((14, o + 28, 3, o + 39), fill=255, width=S + 1)
    d.line((29, o + 28, 38, o + 39), fill=255, width=S + 1)

    spear = Image.new("L", BING_SIZE, 0)
    d = ImageDraw.Draw(spear)
    # 杆：长横的下 3 行，从字左缘到矛头
    cy = o + BING_LONG + 2
    d.rectangle((0, cy - 1, BING_HEAD, cy + 1), fill=255)
    # 叶形矛头，尖朝右
    h = BING_HEAD
    d.polygon([(h, cy), (h + 3, cy - 3), (BING_SIZE[0] - 1, cy), (h + 3, cy + 3)], fill=255)
    return body, spear


def build_bing():
    body, spear = draw_bing()
    body_px = to_rgba(body)
    weapon_px = to_rgba(spear)
    comp = body_px.copy()
    comp.alpha_composite(weapon_px)
    comp.save(os.path.join(OUT, "bing.png"))
    body_px.save(os.path.join(OUT, "bing_body.png"))
    weapon_px.save(os.path.join(OUT, "bing_weapon.png"))
    print(f"bing 兵: hand-drawn spearman -> glyph {BING_SIZE[0]}x{BING_SIZE[1]} (body / spear)")


ZHU = (164, 50, 42)


# 字体字的兵器：在 px 画布（48 × 56）坐标里圈出顶替的那一笔。
# take(x, y) 为真的墨点归兵器；cut(x, y) 为真的墨点从字身拿掉（和别的笔画交叉处不拿，两边都留）；
# extra(d) 在兵器层上补画部件（矛尖 / 箭头 / 令旗）。坐标对应 dump_ascii 的输出。
def _min_parts():
    # 民：右下斜钩就是一把锄头——斜杆是锄柄，末端上挑的钩是锄刃
    take = lambda x, y: x >= 22 and y >= 29
    return take, take, None


def _nu_parts():
    # 弩：下半「弓」的中横是一支粗弩箭，右端补箭头；两端拐角仍归字身
    take = lambda x, y: 31 <= y <= 33 and 12 <= x <= 37
    cut = lambda x, y: 31 <= y <= 33 and 12 <= x <= 34

    def extra(d):
        d.polygon([(38, 29), (43, 32), (38, 35)], fill=INK + (255,))
    return take, cut, extra


def _shi_parts():
    # 士：中间一竖是一把立着的剑，剑尖收窄；和上横的交叉处字身也留
    take = lambda x, y: 22 <= x <= 25 and 5 <= y <= 43 and not (y <= 7 and x in (22, 25))
    cut = lambda x, y: 22 <= x <= 25 and 5 <= y <= 43 and not 21 <= y <= 24
    return take, cut, None


def _jiang_parts():
    # 将：「丬」的长竖是旗杆，杆顶右侧挂一面朱红令旗
    take = lambda x, y: 12 <= x <= 14
    cut = lambda x, y: 12 <= x <= 14 or (x == 11 and y >= 40)

    def extra(d):
        d.polygon([(15, 5), (21, 8), (15, 11)], fill=ZHU + (255,))
    return take, cut, extra


FONT_WEAPONS = {"min": _min_parts, "nu": _nu_parts, "shi": _shi_parts, "jiang": _jiang_parts}


def split_font_weapon(name, im):
    """字体字拆成 (字身, 兵器)：两张同画布 RGBA。"""
    take, cut, extra = FONT_WEAPONS[name]()
    body = im.copy()
    weapon = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src, b, w = im.load(), body.load(), weapon.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3] == 0:
                continue
            if take(x, y):
                w[x, y] = src[x, y]
            if cut(x, y):
                b[x, y] = (0, 0, 0, 0)
    if extra is not None:
        extra(ImageDraw.Draw(weapon))
    return body, weapon


def build(name, ch):
    if name == "bing":
        return build_bing()
    size, g = pick(ch)
    if not g:
        raise SystemExit(f"找不到 {ch} 的字形")
    g = despeckle(g)
    g, dropped = squeeze_blank_rows(g)
    im = to_rgba(g)
    if name in FONT_WEAPONS:
        body, weapon = split_font_weapon(name, im)
        im = Image.alpha_composite(body, weapon)
        body.save(os.path.join(OUT, name + "_body.png"))
        weapon.save(os.path.join(OUT, name + "_weapon.png"))
    im.save(os.path.join(OUT, name + ".png"))
    print(f"{name} {ch}: font {size}px -> glyph {g.size[0]}x{g.size[1]} (blank rows removed {dropped})")
    return g


if __name__ == "__main__":
    for name, ch in CHARS:
        build(name, ch)
