"""Живые обои темы Westside: улица 90-х, вид с крыльца. Своя графика, никаких чужих картинок.

Стиль «как на PS1»: сцена рисуется в низком разрешении (экран / 4) плоскими гранями без сглаживания,
переходы — упорядоченным дизерингом (Байер 4x4), потом увеличение x4 nearest-neighbor.
Геометрия одна, палитр две: «Закат» (sunset) и «Ночь» (night) — те же индексы, другие цвета.

Что оживает (данные для quickshell/baphos/WallpaperAnim.qml, <сцена>-<ШxВ>.json):
  patches  — кроны пальм качаются: готовые кусочки сцены (кадр 0 = как на картинке, кадр 1 = ветки сдвинуты)
  blinks   — окна домов изредка гаснут и зажигаются
  flicker  — фонарь подмигивает
  drivers  — по двум полосам изредка проезжают машины (в разные стороны)
  fliers   — высоко пролетает вертолёт с мигалкой

Запуск: python3 art/wallpapers_westside.py [папка] [ШxВ ...]
        (по умолчанию themes/westside/assets/wallpapers, 1920x1080 1366x768 2560x1440)
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image

K = 4
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# индексы палитры (имена — по роли в сцене, цвета — в PALETTES)
(INK, ASPH, ASPH2, CURB, WALK, WALK2, SKY0, SKY1, SKY2, SKY3, SKY4, SKY5, SUN, SUNRIM, CITY, CITYLIT,
 ROOF, ROOF2, WALL_A, WALL_A2, WALL_B, WALL_B2, WIN, WINLIT, LAWN, LAWN2, PALM, PALM2, TRUNK,
 CAR, CAR2, CHROME, LAMP, GLOW, WOOD, WOOD2, SMOG) = range(37)

PALETTES = {
    "sunset": {
        INK: "#0D0906", ASPH: "#1A120D", ASPH2: "#2B1E16", CURB: "#5A4636", WALK: "#8A7560", WALK2: "#6E5C48",
        SKY0: "#3A2A3A", SKY1: "#5A3A40", SKY2: "#8A5040", SKY3: "#B06A28", SKY4: "#E8892B", SKY5: "#F2B45A",
        SUN: "#F2D08A", SUNRIM: "#F2B45A", CITY: "#6A4A44", CITYLIT: "#8A5A48",
        ROOF: "#3A2A1C", ROOF2: "#5A3E26", WALL_A: "#D8B888", WALL_A2: "#A88A64", WALL_B: "#B87A5A", WALL_B2: "#8A5A44",
        WIN: "#2B1E16", WINLIT: "#F2B45A", LAWN: "#4E6A2A", LAWN2: "#6B8E3A", PALM: "#22170F", PALM2: "#3A2A1C",
        TRUNK: "#2B1E16", CAR: "#6B8E3A", CAR2: "#4E6A2A", CHROME: "#F2E2C4", LAMP: "#5A4636", GLOW: "#F2B45A",
        WOOD: "#5A3E26", WOOD2: "#3A2A1C", SMOG: "#B07850",
    },
    "night": {
        INK: "#05070C", ASPH: "#0D1018", ASPH2: "#171B26", CURB: "#2A2C34", WALK: "#3A3A40", WALK2: "#2E2E36",
        SKY0: "#070A16", SKY1: "#0D1220", SKY2: "#141A30", SKY3: "#1C2440", SKY4: "#2A2C48", SKY5: "#3A3450",
        SUN: "#E6E1D3", SUNRIM: "#9A9AB0", CITY: "#1C2030", CITYLIT: "#F2B45A",
        ROOF: "#0D1018", ROOF2: "#171B26", WALL_A: "#3A3A48", WALL_A2: "#2A2A36", WALL_B: "#3A2E36", WALL_B2: "#2A222A",
        WIN: "#10131C", WINLIT: "#F2C46A", LAWN: "#101A10", LAWN2: "#1A2A16", PALM: "#05070C", PALM2: "#0D1018",
        TRUNK: "#0D1018", CAR: "#2E4A22", CAR2: "#1E3016", CHROME: "#9AA0B0", LAMP: "#2A2C34", GLOW: "#F2A93B",
        WOOD: "#1E1A18", WOOD2: "#141210", SMOG: "#1C2236",
    },
}
TITLES = {"sunset": "Закат на районе", "night": "Ночь на районе"}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def thr(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16


class Scene:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[SKY0] * w for _ in range(h)]

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(max(0, int(y0)), min(self.h, int(y1))):
            row = self.px[y]
            for x in range(max(0, int(x0)), min(self.w, int(x1))):
                row[x] = c

    def dith(self, x, y, t, a, b):
        """t в [0,1]: доля цвета b против a, упорядоченный дизеринг."""
        self.set(x, y, b if t > thr(x, y) else a)

    def ramp(self, y0, y1, colors):
        n = len(colors) - 1
        for y in range(max(0, y0), min(self.h, y1)):
            t = (y - y0) / max(1, y1 - y0 - 1) * n
            i = min(int(t), n - 1)
            for x in range(self.w):
                self.dith(x, y, t - i, colors[i], colors[i + 1])

    def poly(self, pts, c):
        """Плоская грань (выпуклая или нет — заливка по чётности), без сглаживания."""
        ys = [p[1] for p in pts]
        for y in range(max(0, int(min(ys))), min(self.h, int(max(ys)) + 1)):
            xs = []
            for i in range(len(pts)):
                (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % len(pts)]
                if (y1 <= y < y2) or (y2 <= y < y1):
                    xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for a, b in zip(xs[::2], xs[1::2]):
                for x in range(int(round(a)), int(round(b))):
                    self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            self.set(int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t)), c)

    def image(self, pal):
        img = Image.new("RGB", (self.w, self.h))
        lut = {k: rgb(v) for k, v in pal.items()}
        img.putdata([lut[c] for row in self.px for c in row])
        return img


# ── элементы ────────────────────────────────────────────────────────────────

def sky(s, horizon):
    s.ramp(0, horizon, [SKY0, SKY1, SKY2, SKY3, SKY4, SKY5])
    # полоса смога: редкий дизеринг поверх неба
    for y in range(int(horizon * 0.62), horizon):
        t = 0.35 * math.sin((y - horizon * 0.62) / (horizon * 0.38) * math.pi)
        for x in range(s.w):
            if t > thr(x, y) + 0.02 * math.sin(x / 9):
                s.set(x, y, SMOG)


def sun(s, cx, cy, r):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            d = math.hypot(x - cx, y - cy)
            if d <= r - 1:
                s.set(x, y, SUN)
            elif d <= r:
                s.set(x, y, SUNRIM)


def skyline(s, rnd, x0, x1, base):
    x = x0
    while x < x1:
        bw = rnd.randint(6, 16)
        bh = rnd.randint(int(s.h * 0.08), int(s.h * 0.26))
        s.rect(x, base - bh, x + bw, base, CITY)
        if rnd.random() < 0.4:                                    # шпиль / антенна
            s.rect(x + bw // 2, base - bh - rnd.randint(3, 8), x + bw // 2 + 1, base - bh, CITY)
        for wy in range(base - bh + 3, base - 2, 3):              # редкие огни
            for wx in range(x + 2, x + bw - 1, 3):
                if rnd.random() < 0.12:
                    s.set(wx, wy, CITYLIT)
        x += bw + rnd.randint(0, 3)


def house(s, rnd, x, base, w, wall, wall2, blinks):
    hgt = int(s.h * rnd.uniform(0.07, 0.09))
    side = max(3, w // 6)
    top = base - hgt
    s.rect(x, top, x + w, base, wall)                             # фасад, освещён закатом
    s.poly([(x + w, top), (x + w + side, top - 2), (x + w + side, base - 2), (x + w, base)], wall2)   # бок в тени
    # низкая вальмовая крыша: две грани
    eave = 2
    peak = top - max(4, hgt // 2)
    s.poly([(x - eave, top), (x + w // 2, peak), (x + w + eave, top)], ROOF2)
    s.poly([(x + w // 2, peak), (x + w + side + eave, top - 2), (x + w + eave, top)], ROOF)
    s.line(x - eave, top, x + w + eave, top, INK)
    # окна и дверь
    door = x + w // 2 - 2 + rnd.choice([-w // 4, w // 4])
    s.rect(door, base - 8, door + 4, base, INK)
    for wx in (x + 3, x + w - 9):
        if abs(wx - door) < 7:
            continue
        lit = rnd.random() < 0.5
        s.rect(wx, top + 3, wx + 6, top + 8, WINLIT if lit else WIN)
        s.rect(wx, top + 5, wx + 6, top + 6, INK)                 # переплёт
        if lit:
            blinks.append([wx, top + 3, 6, 5, WIN])
    # газон перед домом
    for yy in range(base, base + 3):
        for xx in range(x - 2, x + w + side):
            s.dith(xx, yy, 0.5, LAWN, LAWN2)


def palm_trunk(s, x, ground, top, lean):
    n = ground - top
    for i in range(n):
        t = i / n
        xx = x + lean * t * t
        c = TRUNK if (i // 2) % 2 else INK
        s.set(int(xx), ground - i, c)
        s.set(int(xx) + 1, ground - i, TRUNK)
    return int(x + lean), top


def palm_crown(s, cx, cy, size, phase):
    """Крона: восемь ветвей-дуг, свисают; phase сдвигает концы на пиксель (качание)."""
    for k in range(8):
        a = -math.pi + k * math.pi / 7 + (0.06 if phase else 0)
        length = size * (0.8 + 0.25 * ((k * 37) % 5) / 4)
        for i in range(int(length)):
            t = i / length
            x = cx + math.cos(a) * i
            y = cy + math.sin(a) * i * 0.55 + (t * t) * size * 0.55 + (1 if phase and t > 0.6 else 0)
            s.set(int(x), int(y), PALM)
            if t < 0.8:
                s.set(int(x), int(y) + 1, PALM2 if (i % 3) else PALM)
                s.set(int(x), int(y) - 1, PALM)
            if t > 0.25 and i % 2 == 0:                           # листочки
                s.set(int(x), int(y) + 2, PALM)
                s.set(int(x) + (1 if math.cos(a) > 0 else -1), int(y) + 3, PALM)
    s.rect(cx - 1, cy - 1, cx + 2, cy + 2, PALM)


def pole(s, x, ground, top):
    s.rect(x, top, x + 2, ground, INK)
    s.rect(x - 6, top + 3, x + 8, top + 4, INK)                   # перекладина
    return [(x - 5, top + 3), (x + 7, top + 3)]


def wire(s, a, b, sag):
    (x0, y0), (x1, y1) = a, b
    for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1):
        t = (x - x0) / (x1 - x0) if x1 != x0 else 0
        y = y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
        s.set(x, int(y), INK)


def lamp(s, x, ground, top, flicker):
    s.rect(x, top, x + 1, ground, LAMP)
    s.rect(x, top, x + 6, top + 1, LAMP)                          # кронштейн
    s.rect(x + 5, top + 1, x + 9, top + 3, GLOW)                  # плафон
    flicker.append([x + 5, top + 1, 4, 2, LAMP])
    # пятно света на асфальте под фонарём — эллипс с дизерингом
    cx, cy, rx, ry = x + 7, ground - 3, 16, 5
    for y in range(cy - ry, cy + ry + 1):
        for xx in range(cx - rx, cx + rx + 1):
            d = math.hypot((xx - cx) / rx, (y - cy) / ry)
            if d < 1 and 0.45 * (1 - d) > thr(xx, y) and 0 <= y < s.h and 0 <= xx < s.w:
                if s.px[y][xx] in (ASPH, ASPH2, WALK, WALK2, CURB):
                    s.set(xx, y, GLOW)


LOWRIDER = [
    "......################.........",
    ".....#CCCCCCCCCCCCCCCC#........",
    "....#CW...C......C..WCC##......",
    "..##CC....C......C....CCCC####.",
    ".#CCCCCCCCCCCCCCCCCCCCCCCCCCCC#",
    "#HHHHHHHHHHHHHHHHHHHHHHHHHHHHH#",
    "#DDDD###DDDDDDDDDDDDDD###DDDDD#",
    ".####RWR##############RWR#####.",
    ".....###..............###......",
]


def car_sprite(s, x, y, rows, colors, k=2):
    """Машина у ближнего бордюра — крупнее (ближе к зрителю): каждый пиксель k x k."""
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch in colors:
                s.rect(x + dx * k, y + dy * k, x + dx * k + k, y + dy * k + k, colors[ch])


def porch(s, top):
    for y in range(top, s.h):
        for x in range(s.w):
            s.set(x, y, WOOD2 if (y - top) % 4 == 0 else (WOOD if (x + (y - top) // 4 * 7) % 23 else WOOD2))
    # столбик перил слева, обрезан краем экрана
    s.rect(0, int(s.h * 0.55), 4, top, WOOD)
    s.rect(4, int(s.h * 0.55), 5, top, WOOD2)
    s.rect(0, int(s.h * 0.55) - 2, 7, int(s.h * 0.55), WOOD)


# ── сцена ───────────────────────────────────────────────────────────────────

def street(w, h, phase=0):
    """Вся сцена. rnd создаётся заново, так что кадры качания отличаются только кронами."""
    rnd = random.Random("westside-street")
    s = Scene(w, h)
    anim = {"blinks": [], "flicker": [], "palms": []}
    horizon = int(h * 0.64)
    sky(s, horizon)
    sun(s, w * 0.70, h * 0.50, h * 0.085)
    skyline(s, rnd, int(w * 0.04), int(w * 0.58), horizon)
    # провода: опоры через улицу
    p1 = pole(s, int(w * 0.33), horizon + 4, int(h * 0.22))
    p2 = pole(s, int(w * 0.86), horizon + 4, int(h * 0.24))
    for a, b in zip(p1, p2):
        wire(s, a, b, h * 0.03)
        wire(s, (-5, a[1] + 8), a, h * 0.02)
        wire(s, b, (w + 5, b[1] + 6), h * 0.02)
    # дома на той стороне улицы; за ними — дворы и живые изгороди
    houses_base = int(h * 0.70)
    for y in range(horizon, houses_base + 1):
        for x in range(w):
            t = 0.3 + 0.25 * math.sin(x * 0.31) * math.sin(y * 0.9 + x * 0.05)
            s.dith(x, y, t, PALM2, LAWN)
    x = int(w * 0.02)
    i = 0
    while x < w:
        hw = int(w * rnd.uniform(0.10, 0.15))
        wall, wall2 = (WALL_A, WALL_A2) if i % 2 == 0 else (WALL_B, WALL_B2)
        house(s, rnd, x, houses_base, hw, wall, wall2, anim["blinks"])
        x += hw + int(w * rnd.uniform(0.04, 0.07))
        i += 1
    # пальмы: стволы за тротуаром, кроны на фоне неба
    palms = [(0.12, 0.16, 6), (0.47, 0.10, -5), (0.56, 0.20, 4), (0.95, 0.13, -7)]
    for px_, top_, lean in palms:
        cx, cy = palm_trunk(s, int(w * px_), houses_base + 2, int(h * top_), lean)
        size = int(h * 0.095)
        palm_crown(s, cx, cy, size, phase)
        anim["palms"].append([cx - size - 2, cy - size // 2 - 2, size * 2 + 5, int(size * 1.3) + 6])
    # тротуар той стороны, бордюр, асфальт, ближний тротуар
    s.rect(0, houses_base + 3, w, houses_base + 6, WALK2)
    s.rect(0, houses_base + 6, w, houses_base + 7, CURB)
    road0, road1 = houses_base + 7, int(h * 0.90)
    for y in range(road0, road1):
        for x in range(w):
            s.dith(x, y, 0.18 + 0.1 * math.sin(x * 0.7 + y * 1.3), ASPH, ASPH2)
    for x in range(0, w, 14):                                     # стёртая разметка
        s.rect(x, (road0 + road1) // 2, x + 6, (road0 + road1) // 2 + 1, CURB)
    s.rect(0, road1, w, road1 + 1, CURB)
    s.rect(0, road1 + 1, w, int(h * 0.945), WALK)
    for x in range(0, w, 19):
        s.rect(x, road1 + 1, x + 1, int(h * 0.945), WALK2)        # швы плит
    # фонари
    lamp(s, int(w * 0.24), road1, int(h * 0.42), anim["flicker"])
    lamp(s, int(w * 0.74), road1, int(h * 0.44), [])
    # лоурайдер у ближнего бордюра
    car_sprite(s, int(w * 0.40), road1 - len(LOWRIDER) * 2 + 1, LOWRIDER,
               {"#": INK, "C": CAR, "H": CHROME, "D": CAR2, "W": SKY5, "R": WALK})
    # крыльцо
    porch(s, int(h * 0.945))
    # полосы: нижний край машины (дальняя — едет влево, ближняя — вправо)
    mid = (road0 + road1) // 2
    anim["lanes"] = [[mid - 2, -1], [road1 - 16, 1]]
    anim["heli"] = [int(h * 0.05), int(h * 0.25)]
    return s, anim


# ── спрайты: машины, вертолёт, огонёк (для панели задач) ────────────────────

def sprite(rows, colors, k=1):
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in colors:
                img.putpixel((x, y), colors[ch] + (255,))
    return img.resize((img.width * K * k, img.height * K * k), Image.NEAREST)


CAR_ROWS = [
    [
        ".....########.......",
        "....#BBBBBBBB#......",
        "...#BW..B...WB#.....",
        ".##BBBBBBBBBBBBB###.",
        "#BBBBBBBBBBBBBBBBBBY",
        "#HHHHHHHHHHHHHHHHHH#",
        ".##SQS########SQS##.",
        "...###........###...",
    ],
    [
        ".....########.......",
        "....#BBBBBBBB#......",
        "...#BW..B...WB#.....",
        ".##BBBBBBBBBBBBB###.",
        "#BBBBBBBBBBBBBBBBBBY",
        "#HHHHHHHHHHHHHHHHHH#",
        ".##QSQ########QSQ##.",
        "...###........###...",
    ],
]
HELI_ROWS = [
    ["##########.....", "....#.........", "..#####....#..", ".#WW####R###..", "..#####......", "...#..#......", ".########...."],
    ["...######.....", "....#.........", "..#####....#..", ".#WW####.###..", "..#####......", "...#..#......", ".########...."],
]
FLAME_ROWS = [[".F.", "FWF", ".F."], ["F..", "FWF", ".F."], ["..F", "FWF", ".F."], [".F.", ".W.", ".F."]]


def write_sprites(out, pal):
    d = out / "anim"
    d.mkdir(parents=True, exist_ok=True)
    for ci, body in enumerate(["#C43A2F", "#3A6EA5", "#D8C8A8"]):
        for f, rows in enumerate(CAR_ROWS):
            sprite(rows, {"#": rgb("#0D0906"), "B": rgb(body), "W": rgb("#5A7A9A"), "H": rgb("#F2E2C4"),
                          "S": rgb("#8A7560"), "Q": rgb("#2B1E16"), "Y": rgb("#F2D08A")}, k=2).save(d / f"car{ci}-{f}.png")
    for f, rows in enumerate(HELI_ROWS):
        sprite([r.ljust(15, ".")[::-1] for r in rows], {"#": rgb("#0D0906"), "W": rgb("#5A7A9A"), "R": rgb("#C43A2F")}).save(d / f"heli-{f}.png")
    for f, rows in enumerate(FLAME_ROWS):                         # огонёк в бочке — для панели задач и OSD
        sprite(rows, {"F": rgb("#E8892B"), "W": rgb("#F2E2C4")}).save(d / f"flame-{f}.png")


# ── сборка ──────────────────────────────────────────────────────────────────

def render(variant, W, H, out=None):
    w, h = -(-W // K), -(-H // K)
    ox, oy = (w * K - W) // 2, (h * K - H) // 2
    pal = PALETTES[variant]
    s0, a = street(w, h, 0)
    up = lambda im: im.resize((w * K, h * K), Image.NEAREST).crop((ox, oy, ox + W, oy + H))
    img = up(s0.image(pal))
    if out is None:
        return img, None
    pt = lambda x, y: [x * K - ox, y * K - oy]
    name = f"{variant}-{W}x{H}"
    # кадры крон: кусочки сцены с качнувшимися ветками
    s1, _ = street(w, h, 1)
    img1 = up(s1.image(pal))
    patches = []
    for i, (x, y, pw, ph) in enumerate(a["palms"]):
        X, Y = pt(x, y)
        box = (max(0, X), max(0, Y), min(W, X + pw * K), min(H, Y + ph * K))
        if box[2] <= box[0] or box[3] <= box[1]:
            continue
        for f, im in enumerate((img, img1)):
            im.crop(box).save(out / "anim" / f"{name}-palm{i}-{f}.png", optimize=True)
        patches.append([box[0], box[1], f"{name}-palm{i}", 2])
    hexc = lambda c: pal[c]
    anim = {
        "scale": K, "stars": [], "flames": [], "eyes": [], "pulse": [], "glitch": False,
        "fliers": ["heli", a["heli"][0] * K - oy, a["heli"][1] * K - oy],
        "patches": patches,
        "blinks": [pt(x, y) + [ww * K, hh * K, hexc(c)] for x, y, ww, hh, c in a["blinks"]],
        "flicker": [pt(x, y) + [ww * K, hh * K, hexc(c)] for x, y, ww, hh, c in a["flicker"]],
        "drivers": {"lanes": [[(y - len(CAR_ROWS[0]) * 2) * K - oy, d] for y, d in a["lanes"]], "sprites": ["car0", "car1", "car2"]},
    }
    return img, anim


def main(out, sizes):
    out = Path(out)
    if out.is_symlink():
        raise SystemExit(f"{out} — симлинк; обоям темы нужна своя папка")
    (out / "anim").mkdir(parents=True, exist_ok=True)
    write_sprites(out, PALETTES["sunset"])
    for variant in PALETTES:
        for W, H in sizes:
            img, anim = render(variant, W, H, out)
            img.save(out / f"{variant}-{W}x{H}.png", optimize=True)
            (out / f"{variant}-{W}x{H}.json").write_text(json.dumps(anim))
        img, _ = render(variant, 1920, 1080)
        img.resize((960, 540), Image.NEAREST).save(out / f"preview-{variant}.png")
        img.resize((480, 270), Image.NEAREST).save(out / f"thumb-{variant}.png")
    print(f"westside wallpapers: {len(PALETTES)} сцены x {len(sizes)} размеров -> {out}")


if __name__ == "__main__":
    args = sys.argv[1:]
    out = args[0] if args else str(Path(__file__).resolve().parent.parent / "themes/westside/assets/wallpapers")
    sizes = [tuple(map(int, a.split("x"))) for a in args[1:]] or [(1920, 1080), (1366, 768), (2560, 1440)]
    main(out, sizes)
