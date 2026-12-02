"""UI 涂鸦皮：圆润贴纸（轻抖 + 软描边），给 StyleBoxTexture 九宫用。

输出 art/ui/：
  btn_paper.png / btn_paper_hover.png / btn_paper_pressed.png
  btn_zhu.png   / btn_zhu_hover.png   / btn_zhu_pressed.png
  panel_doodle.png

用法：python art/tools/build_ui_doodle.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "ui"
OUT.mkdir(parents=True, exist_ok=True)

# 软边：接近棋盘灰边，不要硬黑圈
INK_SOFT = (120, 105, 92, 200)
ZHU_LINE = (180, 110, 100, 190)
ZHU = (164, 50, 42, 255)
PAPER = (239, 230, 210, 255)
CREAM = (255, 252, 245, 255)  # 奶油白描边，比纯白柔
CELL = (252, 248, 240, 255)
ZHU_HOVER = (178, 68, 58, 255)
ZHU_PRESS = (138, 44, 38, 255)
PAPER_PRESS = (232, 222, 204, 255)

# 九宫：四周 margin 20，中间可拉（圆角更大后边要留够）
W, H = 96, 64
MARGIN = 20
RADIUS = 18.0
SCALE = 3  # 高分辨率画完再缩，抗锯齿更软


def blank(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def soft_round_poly(
    w: int, h: int, inset: float, radius: float, seed: float, amp: float = 0.55
) -> list[tuple[float, float]]:
    """圆角矩形外廓，边上只有极轻正弦抖，角用四分之一圆弧。"""
    x0, y0 = inset, inset
    x1, y1 = w - 1 - inset, h - 1 - inset
    r = min(radius, (x1 - x0) * 0.45, (y1 - y0) * 0.45)
    pts: list[tuple[float, float]] = []

    def push_arc(cx: float, cy: float, a0: float, a1: float, n: int = 10) -> None:
        for i in range(n + 1):
            t = i / n
            a = a0 + (a1 - a0) * t
            # 角上几乎不抖，避免尖刺
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    def push_edge(a: tuple[float, float], b: tuple[float, float], n: int, phase: float) -> None:
        for i in range(1, n):
            t = i / n
            x = a[0] + (b[0] - a[0]) * t
            y = a[1] + (b[1] - a[1]) * t
            nx, ny = -(b[1] - a[1]), (b[0] - a[0])
            ln = math.hypot(nx, ny) or 1.0
            nx, ny = nx / ln, ny / ln
            # 两端衰减，中段轻抖
            envelope = math.sin(t * math.pi)
            wob = amp * envelope * math.sin(t * math.tau + seed + phase)
            pts.append((x + nx * wob, y + ny * wob))

    # 顺时针：顶边 → 右上角 → 右边 → …
    push_edge((x0 + r, y0), (x1 - r, y0), 8, 0.0)
    push_arc(x1 - r, y0 + r, -math.pi / 2, 0.0)
    push_edge((x1, y0 + r), (x1, y1 - r), 5, 1.1)
    push_arc(x1 - r, y1 - r, 0.0, math.pi / 2)
    push_edge((x1 - r, y1), (x0 + r, y1), 8, 2.2)
    push_arc(x0 + r, y1 - r, math.pi / 2, math.pi)
    push_edge((x0, y1 - r), (x0, y0 + r), 5, 3.3)
    push_arc(x0 + r, y0 + r, math.pi, math.pi * 1.5)
    pts.append(pts[0])
    return pts


def soften(img: Image.Image, blur: float = 0.7) -> Image.Image:
    """边缘略糊一点，去掉硬像素锯齿。"""
    if blur <= 0:
        return img
    return img.filter(ImageFilter.GaussianBlur(radius=blur))


def outline_cream(img: Image.Image, radius: int = 1) -> Image.Image:
    alpha = img.split()[-1]
    mask = alpha
    for _ in range(radius):
        mask = mask.filter(ImageFilter.MaxFilter(3))
    # 再轻微模糊描边，避免硬白圈
    mask = mask.filter(ImageFilter.GaussianBlur(radius=0.6))
    out = blank(*img.size)
    cream = Image.new("RGBA", img.size, CREAM)
    out.paste(cream, (0, 0), mask)
    out.alpha_composite(img)
    return out


def plate(fill, line=INK_SOFT, seed: float = 1.0, border: float = 2.2) -> Image.Image:
    sw, sh = W * SCALE, H * SCALE
    img = blank(sw, sh)
    draw = ImageDraw.Draw(img)
    poly = soft_round_poly(sw, sh, (4 + border) * SCALE, RADIUS * SCALE, seed, amp=0.55 * SCALE)
    draw.polygon(poly[:-1], fill=fill)
    draw.line(poly, fill=line, width=max(2, int(round(border * SCALE))), joint="curve")
    img = soften(img, 0.85)
    img = outline_cream(img, 1)
    img = soften(img, 0.35)
    return img.resize((W, H), Image.Resampling.LANCZOS)


def panel(w: int = 128, h: int = 96, seed: float = 5.0) -> Image.Image:
    sw, sh = w * SCALE, h * SCALE
    img = blank(sw, sh)
    draw = ImageDraw.Draw(img)
    poly = soft_round_poly(sw, sh, 6 * SCALE, 22 * SCALE, seed, amp=0.5 * SCALE)
    fill = (int(PAPER[0]), int(PAPER[1]), int(PAPER[2]), 230)
    draw.polygon(poly[:-1], fill=fill)
    draw.line(poly, fill=INK_SOFT, width=max(2, int(round(2.0 * SCALE))), joint="curve")
    img = soften(img, 0.9)
    img = outline_cream(img, 1)
    img = soften(img, 0.4)
    return img.resize((w, h), Image.Resampling.LANCZOS)


def main() -> None:
    plates = {
        "btn_paper.png": plate(CELL, INK_SOFT, seed=1.0),
        "btn_paper_hover.png": plate(CELL, ZHU_LINE, seed=1.0),
        "btn_paper_pressed.png": plate(PAPER_PRESS, ZHU_LINE, seed=2.0),
        "btn_zhu.png": plate(ZHU, INK_SOFT, seed=3.0),
        "btn_zhu_hover.png": plate(ZHU_HOVER, INK_SOFT, seed=3.0),
        "btn_zhu_pressed.png": plate(ZHU_PRESS, INK_SOFT, seed=4.0),
        "panel_doodle.png": panel(128, 96, seed=5.0),
    }
    for name, img in plates.items():
        img.save(OUT / name)
        print(f"{name} {img.size}")


if __name__ == "__main__":
    main()
