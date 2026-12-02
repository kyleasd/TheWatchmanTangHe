"""城门：把 AI 涂鸦生图抠成透明 PNG 三档横条（不做像素手绘）。

读 assets 或 art/map/gate_source_*.png；出 art/map/gate.png（264 × 88）。
用法：
  python art/tools/build_gate.py
  python art/tools/build_gate.py --from path/to/intact.jpg path/to/cracked.jpg path/to/damaged.jpg
"""

from __future__ import annotations

import argparse
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "map"
DOCS = ROOT / ".docs" / "preview"
ASSETS = Path.home() / ".cursor" / "projects" / "g-Study-The-Watchman-TangHe" / "assets"

GAME = 88
FRAMES = 3

DEFAULT_SRCS = [
    ASSETS / "gate_doodle_transparent.jpg",
    ASSETS / "gate_doodle_cracked.jpg",
    ASSETS / "gate_doodle_damaged.jpg",
]


def is_bg(r: int, g: int, b: int) -> bool:
    mx, mn = max(r, g, b), min(r, g, b)
    sat = mx - mn
    lum = (r + g + b) / 3
    if lum >= 230 and sat <= 30:
        return True
    if lum >= 175 and sat <= 18:
        return True
    if lum >= 155 and sat <= 10:
        return True
    if lum >= 185 and sat <= 25:
        return True
    return False


def cutout(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    px = im.load()
    vis = [[False] * w for _ in range(h)]
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        q.append((x, 0))
        q.append((x, h - 1))
    for y in range(h):
        q.append((0, y))
        q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if not (0 <= x < w and 0 <= y < h) or vis[y][x]:
            continue
        r, g, b, _a = px[x, y]
        if not is_bg(r, g, b):
            continue
        vis[y][x] = True
        px[x, y] = (0, 0, 0, 0)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    for _ in range(3):
        kill: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0 or not is_bg(r, g, b):
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                        kill.append((x, y))
                        break
        for x, y in kill:
            px[x, y] = (0, 0, 0, 0)
    bbox = im.getbbox()
    if bbox is None:
        raise RuntimeError(f"抠图后为空：{path}")
    im = im.crop(bbox)
    bw, bh = im.size
    side = max(bw, bh)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - bw) // 2, (side - bh) // 2), im)
    return sq


def to_game(sq: Image.Image) -> Image.Image:
    g = sq.resize((GAME, GAME), Image.Resampling.LANCZOS)
    px = g.load()
    for y in range(GAME):
        for x in range(GAME):
            r, gc, b, a = px[x, y]
            if a < 16:
                px[x, y] = (0, 0, 0, 0)
            elif a < 210 and is_bg(r, gc, b):
                px[x, y] = (0, 0, 0, 0)
    return g


def build_preview(frames: list[Image.Image]) -> None:
    DOCS.mkdir(parents=True, exist_ok=True)
    # 棋盘格证明透明
    prev = Image.new("RGBA", (GAME * 2 + 40, GAME * 2 + 40), (239, 230, 210, 255))
    chk = Image.new("RGBA", (GAME * 2, GAME * 2), (0, 0, 0, 0))
    cp = chk.load()
    for y in range(GAME * 2):
        for x in range(GAME * 2):
            cp[x, y] = (220, 220, 220, 255) if ((x // 8) + (y // 8)) % 2 == 0 else (250, 250, 250, 255)
    prev.paste(chk, (20, 20))
    big = frames[0].resize((GAME * 2, GAME * 2), Image.Resampling.LANCZOS)
    prev.paste(big, (20, 20), big)
    prev.save(DOCS / "gate_in_cell.png")

    strip = Image.new("RGBA", (GAME * FRAMES, GAME), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * GAME, 0), fr)
    paper = Image.new("RGBA", (GAME * FRAMES * 2 + 48, GAME * 2 + 48), (239, 230, 210, 255))
    paper.paste(strip.resize((GAME * FRAMES * 2, GAME * 2), Image.Resampling.LANCZOS), (24, 24),
                strip.resize((GAME * FRAMES * 2, GAME * 2), Image.Resampling.LANCZOS))
    paper.save(DOCS / "gate_strip.png")


def main(argv: list[str] | None = None) -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--from", dest="sources", nargs="+", type=Path, help="1–3 张生图路径")
    args = ap.parse_args(argv)

    OUT.mkdir(parents=True, exist_ok=True)
    srcs = list(args.sources) if args.sources else list(DEFAULT_SRCS)
    # 也接受仓库内已抠好的 source
    local = [OUT / f"gate_source_{i}.png" for i in range(FRAMES)]
    if args.sources is None and all(p.exists() for p in local):
        # 优先用本地已抠 PNG 重打包
        frames = [to_game(Image.open(p).convert("RGBA")) for p in local]
    else:
        frames = []
        for i, src in enumerate(srcs[:FRAMES]):
            if not src.exists():
                print(f"缺源图：{src}", file=sys.stderr)
                continue
            sq = cutout(src)
            sq.save(OUT / f"gate_source_{i}.png")
            frames.append(to_game(sq))
            print(f"cutout {src.name} → gate_source_{i}.png")
        while len(frames) < FRAMES:
            frames.append(frames[-1].copy())

    strip = Image.new("RGBA", (GAME * FRAMES, GAME), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * GAME, 0), fr)
    strip.save(OUT / "gate.png")
    frames[0].resize((512, 512), Image.Resampling.LANCZOS).save(OUT / "gate_source.png")
    build_preview(frames)
    print(f"gate.png {strip.size} RGBA transparent")


if __name__ == "__main__":
    main()
