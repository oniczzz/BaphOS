"""Пиксельные рамки BaphOS (9-slice для BorderImage): рисуются по сетке, увеличены x2.

  frame-panel.png        узорная рамка панелей: рог-шип в углу, контур, кровь, алая жилка, «цепь» по краю
  frame-btn*.png         кнопка со срезанными углами: обычная / наведение / нажата
  frame-well.png         вдавленное поле (поиск, список, трей)

Запуск: python3 art/frames.py [тема]   -> assets/ui/ (или themes/<тема>/assets/ui, см. art/themeart.py)
"""
from pathlib import Path

from PIL import Image

from themeart import art, rgba

K = 2
# k контур, b тёмный акцент, c средний акцент, s главный акцент, d тёмная заливка, f грань, n впадина, g наведение;
# page* — «пергамент», spine* — корешок, ants* — рамка скриншота, halftone — точки Пуска
_A, _ASSETS = art({
    "k": "#000000", "b": "#6b0000", "c": "#a00000", "s": "#ff1a1a", "d": "#3a0000", "f": "#0c0606", "n": "#060303", "g": "#1a0c0c",
    "page": "#0e0707", "page1": "#140909", "page2": "#180b0b", "page3": "#0a0505",
    "spine": "#280000", "spineHi": "#460000", "spineLo": "#160000", "stitch": "#a00000", "stitch2": "#6b0000",
    "ants": "#ff1a1a", "ants2": "#000000", "halftone": "#960000",
})
OUT = _ASSETS / "ui"
C = {k: rgba(v) for k, v in _A.items() if len(k) == 1}
C["."] = (0, 0, 0, 0)


def nine(corner, edge_top, center, period=None):
    """corner — сетка левого-верхнего угла (N x N); edge_top — столбец верхнего края (N символов,
    сверху вниз) или список таких столбцов для узора с периодом; center — символ заливки."""
    n = len(corner)
    cols = edge_top if isinstance(edge_top[0], str) and len(edge_top[0]) > 1 else [edge_top]
    p = len(cols)
    size = n * 2 + p
    img = Image.new("RGBA", (size, size), C["."])

    def put(x, y, ch):
        img.putpixel((x, y), C[ch])

    for y in range(n):
        for x in range(n):
            ch = corner[y][x]
            put(x, y, ch)                                  # ЛВ
            put(size - 1 - x, y, ch)                       # ПВ
            put(x, size - 1 - y, ch)                       # ЛН
            put(size - 1 - x, size - 1 - y, ch)            # ПН
    for i in range(p):
        col = cols[i]
        for y in range(n):
            put(n + i, y, col[y])                          # верх
            put(n + i, size - 1 - y, col[y])               # низ
            put(y, n + i, col[y])                          # лево
            put(size - 1 - y, n + i, col[y])               # право
    for y in range(n, n + p):
        for x in range(n, n + p):
            put(x, y, center)
    return img.resize((size * K, size * K), Image.NEAREST), n * K


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # панель: рог в углу, контур, кровь, алая жилка, засохшая, заливка; по краю «цепь» с периодом 4
    panel, b1 = nine([
        "s.......",
        ".skkkkkk",
        ".kbbbbbb",
        ".kbsssss",
        ".kbsdddd",
        ".kbsdfff",
        ".kbsdfff",
        ".kbsdfff",
    ], [".kbsdfff", ".kbcdfff", ".kbsdfff", ".kbbdfff"], "f")
    panel.save(OUT / "frame-panel.png")

    # кнопки 3x3 угол со срезом
    for name, edge, fill, corner in [
        ("frame-btn", "kbf", "f", ["..k", ".kb", "kbf"]),
        ("frame-btn-hover", "ksg", "g", ["..k", ".ks", "ksg"]),
        ("frame-btn-active", "ksd", "d", ["..k", ".ks", "ksd"]),
        ("frame-well", "knn", "n", ["..k", ".kd", "kdn"]),
    ]:
        img, b2 = nine(corner, edge, fill)
        img.save(OUT / f"{name}.png")
    # страница гримуара: тёмный «пергамент» с редкими пятнами (плитка 32x32, x2)
    import random
    rnd = random.Random("baphos-page")
    page = Image.new("RGBA", (32, 32), rgba(_A["page"]))
    for _ in range(70):
        page.putpixel((rnd.randrange(32), rnd.randrange(32)), rnd.choice([rgba(_A["page1"]), rgba(_A["page2"]), rgba(_A["page3"])]))
    page.resize((64, 64), Image.NEAREST).save(OUT / "page.png")
    # корешок: тёмно-красный с прошивкой (плитка 12x8, x2), по вертикали повторяется
    spine = Image.new("RGBA", (12, 8), rgba(_A["spine"]))
    for y in range(8):
        spine.putpixel((0, y), C["k"]); spine.putpixel((11, y), C["k"])
        spine.putpixel((1, y), rgba(_A["spineHi"])); spine.putpixel((10, y), rgba(_A["spineLo"]))
    for x in (4, 5, 6, 7):
        spine.putpixel((x, 2), rgba(_A["stitch"]))      # стежок
    spine.putpixel((5, 3), rgba(_A["stitch2"])); spine.putpixel((6, 3), rgba(_A["stitch2"]))
    spine.resize((24, 16), Image.NEAREST).save(OUT / "spine.png")
    # «бегущие муравьи» рамки скриншота: 8 px алого, 8 px чёрного; горизонтальная и вертикальная
    ants = Image.new("RGBA", (16, 2), rgba(_A["ants2"]))
    for x in range(8):
        for y in range(2):
            ants.putpixel((x, y), rgba(_A["ants"]))
    ants.save(OUT / "ants-h.png")
    ants.transpose(Image.Transpose.ROTATE_90).save(OUT / "ants-v.png")
    # полутоновые точки для алой полосы Пуска (плитка 8x8, x2): тёмно-алые точки на прозрачном
    ht = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    for (x, y) in [(1, 1), (2, 1), (1, 2), (2, 2), (5, 5), (6, 5), (5, 6), (6, 6), (5, 1), (1, 5)]:
        ht.putpixel((x, y), rgba(_A["halftone"]))
    ht.resize((16, 16), Image.NEAREST).save(OUT / "halftone.png")
    print(f"frames -> {OUT} (panel border {b1}px, buttons {b2}px)")


if __name__ == "__main__":
    main()
