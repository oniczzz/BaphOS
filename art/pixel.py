"""Общее для генераторов: палитра и рисование пиксельных картинок из текстовых сеток.

Сетка — строки одинаковой длины, каждый символ — один пиксель; символ ищется в словаре цветов,
'.' — прозрачный. Увеличение только nearest-neighbor, чтобы пиксели оставались чёткими.
"""
from PIL import Image

# Палитра Westside (RGBA)
INK = (13, 9, 6, 255)
ASPHALT = (26, 18, 13, 255)
ORANGE = (232, 137, 43, 255)
GREEN = (107, 142, 58, 255)
PAPER = (242, 226, 196, 255)
CLEAR = (0, 0, 0, 0)

HEX = {"ink": "#0D0906", "asphalt": "#1A120D", "orange": "#E8892B", "green": "#6B8E3A", "paper": "#F2E2C4"}


def grid(rows, colors):
    """Текстовая сетка → RGBA-картинка 1:1."""
    h, w = len(rows), len(rows[0])
    assert all(len(r) == w for r in rows), "строки сетки разной длины"
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = colors[ch]
    return img


def scale(img, k):
    """Увеличение в k раз без сглаживания."""
    return img.resize((img.width * k, img.height * k), Image.NEAREST)
