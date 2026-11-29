"""Иконки интерфейса из Pixelarticons (MIT, assets/ui/pixelarticons) в цветах BaphOS.
SVG нарисованы по сетке 24x24, поэтому рендер 24 и 48 px остаётся пиксельно чётким.
Плюс текстура 2x2 «шахматка» для нажатых кнопок в стиле Win98.

Запуск: python3 art/ui_icons.py [тема]   (нужен rsvg-convert из librsvg; тема — см. art/themeart.py)
"""
import subprocess
from pathlib import Path

from PIL import Image

from themeart import art

SRC = Path(__file__).resolve().parent.parent / "assets/ui/pixelarticons"
# имена цветов — «слоты»: у другой темы scarlet = её главный акцент и т.д.
_C, _ASSETS = art({"scarlet": "#ff1a1a", "bone": "#d8d8d8", "dim": "#787070", "blood": "#6b0000", "black": "#000000",
                   "checker1": "#140808", "checker2": "#3a0000"})
COLORS = {k: _C[k] for k in ("scarlet", "bone", "dim", "blood", "black")}
OUT = _ASSETS / "ui"


CUSTOM = {
    "bluetooth": [
        "......#.....",
        "......##....",
        "......#.#...",
        "...#..#..#..",
        "....#.#.#...",
        ".....###....",
        ".....###....",
        "....#.#.#...",
        "...#..#..#..",
        "......#.#...",
        "......##....",
        "......#.....",
    ],
    "candle": [
        ".....#......",
        "....###.....",
        "....###.....",
        ".....#......",
        "....###.....",
        "....###.....",
        "....###.....",
        "....###.....",
        "....###.....",
        "....###.....",
        "...#####....",
        "..#######...",
    ],
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    n = 0
    for svg in sorted(SRC.glob("*.svg")):
        text = svg.read_text()
        for cname, hexc in COLORS.items():
            colored = text.replace('fill="currentColor"', f'fill="{hexc}"')
            for size in (24, 48):
                out = OUT / f"{svg.stem}-{cname}-{size}.png"
                subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(out)],
                               input=colored.encode(), check=True)
                n += 1
    # свои иконки по сетке 12x12 (x2 = 24, x4 = 48) — то, чего нет в Pixelarticons
    for name, rows in CUSTOM.items():
        for cname, hexc in COLORS.items():
            rgb = tuple(int(hexc[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
            base = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
            for y, row in enumerate(rows):
                for x, ch in enumerate(row):
                    if ch == "#":
                        base.putpixel((x, y), rgb)
            for size in (24, 48):
                base.resize((size, size), Image.NEAREST).save(OUT / f"{name}-{cname}-{size}.png")
                n += 1
    # шахматка для нажатой кнопки: тёмно-красный и почти чёрный через пиксель
    c1 = tuple(int(_C["checker1"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    c2 = tuple(int(_C["checker2"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    t = Image.new("RGBA", (2, 2), c1)
    t.putpixel((0, 0), c2)
    t.putpixel((1, 1), c2)
    t.save(OUT / "checker.png")
    print(f"ui icons: {n} PNG -> {OUT}")


if __name__ == "__main__":
    main()
