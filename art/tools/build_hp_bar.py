"""城门血条：硬边像素圆角横条（矮版，收进格内）。

输出：
    art/ui/hp_bar_bg.png    52 × 7   珊瑚红底 + 1 px 白内线 + 1 px 墨外廓
    art/ui/hp_bar_fill.png  48 × 3   青玉绿盖，圆角 1，游戏里按血量裁宽

用法：python art/tools/build_hp_bar.py
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "ui"
DOCS = ROOT / ".docs" / "preview"
OUT.mkdir(parents=True, exist_ok=True)
DOCS.mkdir(parents=True, exist_ok=True)

INK = (31, 27, 22, 255)
WHITE = (255, 255, 255, 255)
RED = (196, 87, 74, 255)
GREEN = (95, 192, 138, 255)
PAPER = (239, 230, 210, 255)

W, H, R = 52, 7, 3
FW, FH, FR = W - 4, H - 4, 1  # 48 × 3


def rounded_mask(w: int, h: int, radius: int) -> list[list[bool]]:
    m = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            cx = min(max(x, radius), w - 1 - radius)
            cy = min(max(y, radius), h - 1 - radius)
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy <= radius * radius + radius:
                m[y][x] = True
    return m


def boundary(mask: list[list[bool]]) -> set[tuple[int, int]]:
    h, w = len(mask), len(mask[0])
    pts: set[tuple[int, int]] = set()
    for y in range(h):
        for x in range(w):
            if not mask[y][x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or ny < 0 or nx >= w or ny >= h or not mask[ny][nx]:
                    pts.add((x, y))
                    break
    return pts


def main() -> None:
    outer = rounded_mask(W, H, R)
    ink_edge = boundary(outer)
    inner = rounded_mask(W - 2, H - 2, max(1, R - 1))
    white_edge = boundary(inner)

    bg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = bg.load()
    for y in range(H):
        for x in range(W):
            if not outer[y][x]:
                continue
            px[x, y] = INK if (x, y) in ink_edge else RED
    for y in range(H - 2):
        for x in range(W - 2):
            if inner[y][x] and (x, y) in white_edge:
                px[1 + x, 1 + y] = WHITE

    fmask = rounded_mask(FW, FH, FR)
    fill = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    fp = fill.load()
    for y in range(FH):
        for x in range(FW):
            if fmask[y][x]:
                fp[x, y] = GREEN

    bg.save(OUT / "hp_bar_bg.png")
    fill.save(OUT / "hp_bar_fill.png")

    scale = 8
    fracs = [1.0, 0.75, 0.5, 0.3, 0.1, 0.0]
    gap, pad = 16, 20
    cell_w = W * scale + gap
    sheet = Image.new(
        "RGBA",
        (pad * 2 + cell_w * len(fracs) - gap, pad * 2 + H * scale + 36),
        PAPER,
    )
    draw = ImageDraw.Draw(sheet)
    big_bg = bg.resize((W * scale, H * scale), Image.NEAREST)
    big_fill = fill.resize((FW * scale, FH * scale), Image.NEAREST)
    for i, f in enumerate(fracs):
        x = pad + i * cell_w
        y = pad
        sheet.paste(big_bg, (x, y), big_bg)
        w = max(0, int(round(FW * f)))
        if w > 0:
            crop = big_fill.crop((0, 0, w * scale, FH * scale))
            sheet.paste(crop, (x + 2 * scale, y + 2 * scale), crop)
        draw.text((x + W * scale // 2 - 12, y + H * scale + 10), f"{int(f * 100)}%", fill=INK[:3])
    sheet.save(DOCS / "hp_bar_pixel.png")

    print(f"hp_bar_bg.png   {bg.size}  compact pixel capsule")
    print(f"hp_bar_fill.png {fill.size}  green cover")


if __name__ == "__main__":
    main()
