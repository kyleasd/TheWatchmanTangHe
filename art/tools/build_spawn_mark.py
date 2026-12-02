"""敌方出生点：简单涂鸦传送阵（歪圆外扩渐隐）。

88 × 88 × 8 帧；两道环错相外扩，半径越大越淡，散尽无缝接上下一道。
用法：python art/tools/build_spawn_mark.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "fx"
DOCS = ROOT / ".docs" / "preview"
OUT.mkdir(parents=True, exist_ok=True)
DOCS.mkdir(parents=True, exist_ok=True)

INK = (31, 27, 22)
DIAN = (47, 72, 88)
PAPER = (239, 230, 210, 255)
WHITE = (255, 255, 255, 255)
BEACH = (232, 212, 193, 255)

CANVAS = 88
FRAMES = 8
CX = CY = 44.0
R_MIN = 8.0
R_MAX = 40.0  # 贴近画布边，看得见「散出去」


def blank() -> Image.Image:
    return Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))


def ring_points(cx: float, cy: float, radius: float, seed: int, n: int = 56) -> list[tuple[float, float]]:
    pts = []
    for i in range(n):
        ang = (i / n) * math.tau
        wob = 1.0 + 0.05 * math.sin(ang * 3.0 + seed) + 0.03 * math.cos(ang * 5.0 - seed * 0.4)
        rr = radius * wob
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    pts.append(pts[0])
    return pts


def outline_white(img: Image.Image, radius: int = 2) -> Image.Image:
    alpha = img.split()[-1]
    mask = alpha
    for _ in range(radius):
        mask = mask.filter(ImageFilter.MaxFilter(3))
    out = blank()
    out.paste(Image.new("RGBA", img.size, WHITE), (0, 0), mask)
    out.paste(img, (0, 0), img)
    return out


def mul_alpha(img: Image.Image, a: float) -> Image.Image:
    """整层乘透明度。"""
    if a >= 0.999:
        return img
    if a <= 0.001:
        return blank()
    out = img.copy()
    band = out.split()[3].point(lambda v: int(round(v * a)))
    out.putalpha(band)
    return out


def draw_ring_layer(radius: float, rgb: tuple[int, int, int], width: int, seed: int, alpha: float) -> Image.Image:
    if alpha <= 0.02 or radius < 3.0:
        return blank()
    layer = blank()
    draw = ImageDraw.Draw(layer)
    pts = ring_points(CX, CY, radius, seed)
    # 越淡线越细，更像散开
    w = max(1, int(round(width * (0.45 + 0.55 * alpha))))
    draw.line(pts, fill=rgb + (255,), width=w, joint="curve")
    # 淡到一定程度不再贴厚白边，否则渐隐看不出来
    if alpha >= 0.4:
        layer = outline_white(layer, 2)
    elif alpha >= 0.18:
        layer = outline_white(layer, 1)
    return mul_alpha(layer, alpha)


def outer_fade(phase: float) -> float:
    """外圈：前段实，扩散后半程渐隐到 0。"""
    if phase < 0.06:
        return phase / 0.06 * 0.9  # 淡入
    if phase < 0.32:
        return 1.0
    # 0.32 → 1.0 渐隐（越靠外越淡）
    return max(0.0, (1.0 - (phase - 0.32) / 0.68) ** 1.15)


def build_frame(i: int) -> Image.Image:
    img = blank()
    t = i / float(FRAMES)

    # 两道错相半周：一道散尽时另一道正起
    layers = (
        (0.0, INK, 3),
        (0.5, DIAN, 2),
    )
    for offset, rgb, width in layers:
        phase = (t + offset) % 1.0
        a = outer_fade(phase)
        if a <= 0.02:
            continue
        r = R_MIN + (R_MAX - R_MIN) * phase
        # 最外圈（主环）— 扩散渐隐
        ring = draw_ring_layer(r, rgb, width, seed=int(offset * 7) + 2, alpha=a)
        img.alpha_composite(ring)
        # 内圈稍跟一点，同样渐隐但更早淡
        if phase < 0.75:
            a_in = a * (1.0 - phase * 0.35)
            inner = draw_ring_layer(
                r * 0.55, rgb, max(1, width - 1),
                seed=8 + int(offset * 3), alpha=a_in,
            )
            img.alpha_composite(inner)

    return img


def build_preview(frames: list[Image.Image], scale: int = 3) -> Image.Image:
    gap, pad = 8, 14
    cell = CANVAS * scale
    n = len(frames)
    out = Image.new("RGBA", (pad * 2 + n * cell + (n - 1) * gap, pad * 2 + cell + 24), PAPER)
    d = ImageDraw.Draw(out)
    for i, fr in enumerate(frames):
        x = pad + i * (cell + gap)
        chk = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        cp = chk.load()
        for yy in range(cell):
            for xx in range(cell):
                cp[xx, yy] = (210, 210, 210, 255) if ((xx // 8) + (yy // 8)) % 2 == 0 else (245, 245, 245, 255)
        out.paste(chk, (x, pad))
        big = fr.resize((cell, cell), Image.NEAREST)
        out.paste(big, (x, pad), big)
        d.text((x + cell // 2 - 4, pad + cell + 4), str(i), fill=(31, 27, 22))
    return out


def build_gif(frames: list[Image.Image], path: Path, scale: int = 4) -> None:
    # GIF 不擅长半透明：叠在滩色上再量化
    cell = CANVAS * scale
    out_frames = []
    for fr in frames:
        bg = Image.new("RGBA", (cell, cell), BEACH)
        big = fr.resize((cell, cell), Image.NEAREST)
        bg.alpha_composite(big)
        # 转 RGB 后自适应，半透明会烘进滩色，观感接近游戏
        out_frames.append(bg.convert("RGB").convert("P", palette=Image.ADAPTIVE, colors=48))
    out_frames[0].save(
        path,
        save_all=True,
        append_images=out_frames[1:],
        duration=100,
        loop=0,
        disposal=2,
    )


def main() -> None:
    frames = [build_frame(i) for i in range(FRAMES)]
    strip = Image.new("RGBA", (CANVAS * FRAMES, CANVAS), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * CANVAS, 0), fr)
    strip.save(OUT / "spawn_mark.png")
    build_preview(frames).save(DOCS / "spawn_mark_strip.png")
    build_gif(frames, DOCS / "spawn_mark.gif")
    print(f"spawn_mark.png {strip.size}  expand + fade")


if __name__ == "__main__":
    main()
