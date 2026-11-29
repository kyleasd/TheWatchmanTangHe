"""把 art/ 下已定稿的素材同步给 Godot 工程。

res:// 只能读工程内文件，所以引擎用的副本放在 game/art/。
用法：python art/tools/sync_to_game.py
"""

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# (源目录, 目标目录, 跳过名单)
SOURCES = [
    (ROOT / "art" / "tile", ROOT / "game" / "art" / "tile", {"tile_qiu.png"}),
    (ROOT / "art" / "ui", ROOT / "game" / "art" / "ui", set()),
]


def main() -> None:
    total = 0
    for src, dst, skip in SOURCES:
        if not src.is_dir():
            raise SystemExit(f"找不到 {src}")
        dst.mkdir(parents=True, exist_ok=True)
        count = 0
        for png in sorted(src.glob("*.png")):
            if png.name in skip:
                continue
            shutil.copy2(png, dst / png.name)
            print(f"同步 {png.name}")
            count += 1
        print(f"  {src.name} → {dst.name}: {count} 个")
        total += count
    print(f"共 {total} 个")


if __name__ == "__main__":
    main()
