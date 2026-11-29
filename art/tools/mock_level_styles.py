"""等级美术方案对照图（设计用）。

把四种「等级怎么看出来」的方案画在真实的 72 px 字兵 tile 上，
每案 1–3 级，分别给 3× 放大、1× 实际大小、墨色城墙格三种视图。

用法：python art/tools/mock_level_styles.py
输出：.docs/preview/level_styles.png
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
TILE_PATH = ROOT / "art" / "tile" / "tile_bing.png"
GLYPH_PATH = ROOT / "art" / "px" / "bing.png"
OUT = ROOT / ".docs" / "preview" / "level_styles.png"

PAPER = (239, 230, 210)
INK = (31, 27, 22)
ZHU = (164, 50, 42)
FRAME = (222, 190, 173)

CELL = 84
TILE = 72
OFF = (CELL - TILE) // 2

FONT = ImageFont.truetype("C:/Windows/Fonts/simsun.ttc", 10)


def dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    out = mask.copy()
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            if dx * dx + dy * dy > radius * radius:
                continue
            out |= np.roll(np.roll(mask, dy, axis=0), dx, axis=1)
    return out


def base_cell(kind: str) -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if kind == "paper":
        d.rounded_rectangle((1, 1, CELL - 2, CELL - 2), radius=12, fill=PAPER, outline=FRAME, width=2)
    else:
        d.rounded_rectangle((1, 1, CELL - 2, CELL - 2), radius=12, fill=INK, outline=INK, width=2)
    return img


def shadow(img: Image.Image, offset: int = 3) -> None:
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        (OFF + 1, OFF + offset + 1, OFF + TILE, OFF + offset + TILE),
        radius=5, fill=(INK[0], INK[1], INK[2], 34))


def tile_with_halo(tile: Image.Image, level: int) -> Image.Image:
    if level <= 1:
        return tile
    radius = 3 if level == 2 else 4
    glyph = Image.open(GLYPH_PATH).convert("RGBA").crop((2, 6, 46, 48))
    mask = np.zeros((TILE, TILE), dtype=bool)
    g = np.array(glyph)[:, :, 3] > 128
    mask[15:15 + g.shape[0], 14:14 + g.shape[1]] = g
    ring = dilate(mask, radius) & ~dilate(mask, 1)
    arr = np.array(tile)
    arr[ring] = (*ZHU, 255)
    return Image.fromarray(arr)


def draw_diamonds(cell: Image.Image, level: int) -> None:
    d = ImageDraw.Draw(cell)
    cx = CELL / 2
    for i in range(level):
        x = cx + (i - (level - 1) / 2) * 9
        y = OFF + 10
        d.polygon([(x, y - 2.5), (x + 2.5, y), (x, y + 2.5), (x - 2.5, y)], fill=ZHU)


def draw_numeral(cell: Image.Image, level: int) -> None:
    d = ImageDraw.Draw(cell)
    text = str(level)
    box = d.textbbox((0, 0), text, font=FONT)
    w = box[2] - box[0]
    h = box[3] - box[1]
    d.text((OFF + 50 - w / 2, OFF + 5 - box[1]), text, font=FONT, fill=ZHU)


def compose(variant: str, level: int, kind: str) -> Image.Image:
    tile = Image.open(TILE_PATH).convert("RGBA")
    cell = base_cell(kind)

    if variant == "stack":
        d = ImageDraw.Draw(cell)
        shadow(cell, offset=5)
        dark = tuple(int(PAPER[i] * 0.94 + INK[i] * 0.06) for i in range(3))
        for i in range(level - 1, 0, -1):
            off = i * 2
            d.rounded_rectangle(
                (OFF + off, OFF + off, OFF + off + TILE - 1, OFF + off + TILE - 1),
                radius=5, fill=dark, outline=(120, 100, 84), width=1)
    else:
        shadow(cell)

    if variant == "halo":
        tile = tile_with_halo(tile, level)

    cell.alpha_composite(tile, (OFF, OFF))

    if variant == "diamond":
        draw_diamonds(cell, level)
    elif variant == "numeral":
        draw_numeral(cell, level)
    return cell


VARIANTS = [
    ("A", "diamond", "朱菱", "字块上沿 1–3 枚朱色菱形，像军衔"),
    ("B", "stack", "叠纸", "每级多垫一张纸，右下露出 2 px 纸边"),
    ("C", "halo", "描朱", "字的白边外再压 1–2 px 朱边"),
    ("D", "numeral", "数字", "右上角 1 / 2 / 3，最直白"),
]


def main() -> None:
    W, H = 1920, 1400
    sheet = Image.new("RGBA", (W, H), PAPER + (255,))
    d = ImageDraw.Draw(sheet)
    font_path = "C:/Windows/Fonts/simsun.ttc"
    f_title = ImageFont.truetype(font_path, 44)
    f_sub = ImageFont.truetype(font_path, 22)
    f_label = ImageFont.truetype(font_path, 30)
    f_desc = ImageFont.truetype(font_path, 19)
    f_small = ImageFont.truetype(font_path, 20)

    d.text((60, 54), "等级的美术表达 · 四案", font=f_title, fill=INK)
    d.text((60, 116),
           "每案三级；左为 3× 放大，中为 1×（游戏实际大小），右为放在墨色城墙格上的样子。"
           "字兵原图 72 × 72，格面 84。",
           font=f_sub, fill=(90, 80, 66))
    d.line((60, 168, W - 60, 168), fill=(200, 180, 160), width=1)

    for row, (code, key, name, desc) in enumerate(VARIANTS):
        y = 210 + row * 292
        d.text((60, y + 10), f"{code} · {name}", font=f_label, fill=INK)
        d.text((60, y + 56), desc, font=f_desc, fill=(100, 88, 72))

        for level in (1, 2, 3):
            big = compose(key, level, "paper").resize((CELL * 3, CELL * 3), Image.NEAREST)
            sheet.alpha_composite(big, (420 + (level - 1) * 285, y - 20))
            small = compose(key, level, "paper")
            sheet.alpha_composite(small, (1300 + (level - 1) * 96, y + 62))
            wall = compose(key, level, "ink")
            sheet.alpha_composite(wall, (1600 + (level - 1) * 96, y + 62))

        d.text((420, y + 240), "3×", font=f_small, fill=(120, 105, 86))
        d.text((1300, y + 240), "1×", font=f_small, fill=(120, 105, 86))
        d.text((1600, y + 240), "城墙格", font=f_small, fill=(120, 105, 86))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    # 定稿 A 案的单行规格图（3× / 1× / 城墙格）
    a_spec = OUT.with_name("level_style_a.png")
    sheet.crop((40, 178, 1900, 496)).convert("RGB").save(a_spec)
    print(OUT)
    print(a_spec)


if __name__ == "__main__":
    main()
