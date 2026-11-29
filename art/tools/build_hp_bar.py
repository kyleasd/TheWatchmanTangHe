"""血条素材：两端圆角的横条，珊瑚红打底、青玉绿覆盖、白内线 + 墨外廓。

输出：
    art/ui/hp_bar_bg.png    60 × 9   底条：1 px 墨外廓 + 1 px 白内线 + 珊瑚红芯
    art/ui/hp_bar_fill.png  56 × 5   覆盖条（青玉绿），圆角 R=2，游戏里按血量裁宽

用法：python art/tools/build_hp_bar.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "ui"
OUT.mkdir(parents=True, exist_ok=True)

INK = (31, 27, 22)        # 墨：外廓
WHITE = (255, 255, 255)   # 纯白：内线
RED = (196, 87, 74)       # 珊瑚红：空血底
GREEN = (95, 192, 138)    # 青玉绿：满血盖

W, H, R = 60, 9, 4        # 外廓圆角 4
FW, FH, FR = W - 4, H - 4, 2


def rounded_mask(w, h, radius):
    m = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            cx = min(max(x, radius), w - 1 - radius)
            cy = min(max(y, radius), h - 1 - radius)
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy <= radius * radius + radius:
                m[y][x] = True
    return m


def boundary(mask):
    h, w = len(mask), len(mask[0])
    pts = set()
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

    # 白内线：外廓内缩 1 px 的圆角(3)外形
    inner = rounded_mask(W - 2, H - 2, 3)
    white_edge = boundary(inner)

    bg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = bg.load()
    for y in range(H):
        for x in range(W):
            if not outer[y][x]:
                continue
            px[x, y] = (INK if (x, y) in ink_edge else RED) + (255,)
    for y in range(H - 2):
        for x in range(W - 2):
            if inner[y][x] and (x, y) in white_edge:
                px[1 + x, 1 + y] = WHITE + (255,)
    bg.save(OUT / "hp_bar_bg.png")

    # 覆盖条：圆角石绿，游戏里按血量裁宽
    fmask = rounded_mask(FW, FH, FR)
    fill = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    fp = fill.load()
    for y in range(FH):
        for x in range(FW):
            if fmask[y][x]:
                fp[x, y] = GREEN + (255,)
    fill.save(OUT / "hp_bar_fill.png")

    print(f"hp_bar_bg.png   {bg.size}  外圆角 {R}：1px 墨外廓 + 1px 白内线，底 {RED}")
    print(f"hp_bar_fill.png {fill.size}  圆角 {FR}，覆盖色 {GREEN}")


if __name__ == "__main__":
    main()
