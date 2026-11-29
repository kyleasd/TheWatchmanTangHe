"""把 .docx 转成 Markdown（标题 / 段落 / 简单列表 / 表格）。

用法：
    python .docs/tools/docx_to_md.py 输入1.docx [输入2.docx ...] -o 输出目录

只做文本结构转换：保留标题层级、段落、项目符号与表格；
图片、脚注、批注、页眉页脚不导出。
"""

import argparse
from pathlib import Path

from docx import Document
from docx.table import Table
from docx.text.paragraph import Paragraph


def iter_blocks(doc):
    """按文档顺序产出段落与表格。"""
    for child in doc.element.body.iterchildren():
        if child.tag.endswith("}p"):
            yield Paragraph(child, doc)
        elif child.tag.endswith("}tbl"):
            yield Table(child, doc)


def heading_level(style_name: str) -> int:
    name = (style_name or "").strip().lower()
    if name in ("title", "标题"):
        return 1
    if name.startswith("heading"):
        tail = name.split()[-1]
        return int(tail) if tail.isdigit() else 1
    if name.startswith("标题"):
        tail = name.split()[-1]
        return int(tail) if tail.isdigit() else 1
    return 0


def paragraph_to_md(paragraph: Paragraph) -> str:
    text = paragraph.text.strip()
    if not text:
        return ""
    level = heading_level(paragraph.style.name)
    if level:
        return "#" * min(level, 6) + " " + text
    style = (paragraph.style.name or "").lower()
    if "list bullet" in style or "列表段落" in style:
        return "- " + text
    if "list number" in style or "列表编号" in style:
        return "1. " + text
    return text


def table_to_md(table: Table) -> str:
    rows = []
    for row in table.rows:
        cells = [
            cell.text.strip().replace("\n", " ").replace("|", "\\|")
            for cell in row.cells
        ]
        rows.append(cells)
    if not rows:
        return ""
    width = max(len(row) for row in rows)
    rows = [row + [""] * (width - len(row)) for row in rows]
    out = ["| " + " | ".join(rows[0]) + " |", "|" + "---|" * width]
    for row in rows[1:]:
        out.append("| " + " | ".join(row) + " |")
    return "\n".join(out)


def convert(src: Path, out_dir: Path, out_name: str | None = None) -> Path:
    doc = Document(str(src))
    parts = []
    for block in iter_blocks(doc):
        md = paragraph_to_md(block) if isinstance(block, Paragraph) else table_to_md(block)
        if md:
            parts.append(md)
    body = "\n\n".join(parts)
    header = f"> 由 `{src.name}` 转换，仅作文案参考。\n\n"
    out = out_dir / (out_name or src.stem)
    out = out.with_suffix(".md")
    out.write_text(header + body + "\n", encoding="utf-8")
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("inputs", nargs="+", type=Path)
    parser.add_argument("-o", "--out-dir", type=Path, required=True)
    parser.add_argument("--rename", nargs="*", default=None, help="与 inputs 一一对应的输出名（不含 .md）")
    args = parser.parse_args()

    args.out_dir.mkdir(parents=True, exist_ok=True)
    names = args.rename or [None] * len(args.inputs)
    if len(names) != len(args.inputs):
        raise SystemExit("--rename 的数量必须与输入一致")
    for src, name in zip(args.inputs, names):
        out = convert(src, args.out_dir, name)
        print(f"{src.name} -> {out.name}")


if __name__ == "__main__":
    main()
