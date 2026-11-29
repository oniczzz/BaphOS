"""Эмблема темы (файлы emblem-<размер>.png — логотип в оболочке: Пуск, Настройки, панель).

Westside: пиксельная пятиконечная звезда — как звезда розыска на HUD. Своя графика, сетка 16x16.
Запуск: python3 art/emblem.py westside   -> themes/westside/assets/emblem/
"""
from PIL import Image

from themeart import art, rgba

# левая половина 8x16, правая — зеркало; блик h ставится отдельно
HALF = [
    "........",
    ".......k",
    "......ks",
    "......ks",
    ".....kss",
    "kkkkkkss",
    "ksssssss",
    ".kssssss",
    "..ksssss",
    "...kssss",
    "...kssss",
    "..ksssk.",
    "..kssk..",
    ".ksskk..",
    ".kkk....",
    "........",
]
STAR = [row + row[::-1] for row in HALF]
STAR[6] = STAR[6][:6] + "hh" + STAR[6][8:]
STAR[7] = STAR[7][:6] + "h" + STAR[7][7:]


def main():
    c, assets = art({"k": "#000000", "s": "#ff1a1a", "h": "#ffffff"})
    out = assets / "emblem"
    out.mkdir(parents=True, exist_ok=True)
    pal = {"k": rgba(c["k"]), "s": rgba(c["s"]), "h": rgba(c["h"]), ".": (0, 0, 0, 0)}
    base = Image.new("RGBA", (16, 16), pal["."])
    for y, row in enumerate(STAR):
        for x, ch in enumerate(row):
            base.putpixel((x, y), pal[ch])
    for size in (16, 32, 64, 128):
        base.resize((size, size), Image.NEAREST).save(out / f"emblem-{size}.png")
    base.resize((256, 256), Image.NEAREST).save(out / "emblem-preview.png")
    print(f"emblem -> {out}")


if __name__ == "__main__":
    main()
