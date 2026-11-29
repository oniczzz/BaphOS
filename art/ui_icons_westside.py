"""Иконки интерфейса темы Westside — свой набор. Сетка 16x16, x1.5 и x3 (24 / 48 px),
без сглаживания. Стиль улиц 90-х: толстая тёмная обводка (ставится автоматически), объём из трёх тонов
(a — основной цвет, h — блик, d — тень). Имена файлов — «слоты», которые зовёт оболочка
(<имя>-<цвет>-<размер>.png); у некоторых имя историческое: skull = пейджер (сюжет), sparkles = пальма (обои),
fire = бочка с огнём, candle = баллончик.

Цвета слотов (scarlet, bone, dim, blood, black) берутся из раздела "art" в themes/westside/theme.json.
Запуск: python3 art/ui_icons_westside.py   -> themes/westside/assets/ui/
"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "themes/westside/assets/ui"
ICONS = {}


def icon(name, rows):
    rows = [r.ljust(16, ".") for r in rows] + ["." * 16] * (16 - len(rows))
    assert len(rows) == 16 and all(len(r) == 16 for r in rows), name
    ICONS[name] = rows


def over(rows, extra):
    """Наложить второй рисунок (не-точки поверх)."""
    out = []
    extra = list(extra) + [""] * (16 - len(extra))
    for r, e in zip(rows, extra):
        out.append("".join(ec if ec != "." else rc for rc, ec in zip(r.ljust(16, "."), e.ljust(16, "."))))
    return out


SLASH = ["." * 16] * 1 + [("." * (14 - i) + "hh" + "." * i)[:16] for i in range(14)] + ["." * 16]


# ── звук ────────────────────────────────────────────────────────────────────
SPEAKER = [
    "",
    "",
    "......h",
    ".....ha",
    "....haa",
    ".hhhaaa",
    ".haaaaa",
    ".haaaad",
    ".haaaad",
    ".haaadd",
    ".dddadd",
    "....ddd",
    ".....dd",
    "......d",
]
icon("volume", SPEAKER)
icon("volume-1", over(SPEAKER, ["", "", "", "", "", "", "........h", ".........a", ".........a", "........d"]))
icon("volume-2", over(SPEAKER, ["", "", "", "", "..........h", "...........a", "........h..a", ".........a.a",
                                ".........a.a", "........d..a", "...........d", "..........d"]))
icon("volume-3", over(SPEAKER, ["", "", "............h", ".............a", "..........h...a", "...........a..a",
                                "........h..a..a", ".........a.a..a", ".........a.a..a", "........d..a..a",
                                "...........d..d", "..........d..d", ".............d", "............d"]))
icon("volume-x", over(SPEAKER, ["", "", "", "", "", "..........h...h", "...........h.h", "............h",
                                "...........h.h", "..........h...h"]))

icon("mic", [
    "",
    ".....hhhh",
    "....haaaad",
    "....hahada",
    "....haaaad",
    "....hahada",
    "....haaaad",
    "..h.dddddd.d",
    "..h.........d",
    "...h.......d",
    "....dddaddd",
    ".......a",
    ".......a",
    ".....haaad",
    "",
])
icon("mic-off", over(ICONS["mic"], SLASH))

# ── уведомления и сюжет ─────────────────────────────────────────────────────
icon("bell", [
    "",
    ".......h",
    "......haa",
    ".....haaad",
    "....haaaaad",
    "....haaaaad",
    "....haaaaad",
    "...haaaaaaad",
    "...haaaaaaad",
    "..haaaaaaaaad",
    "..ddddddddddd",
    "......had",
    ".......d",
])
icon("bell-off", over(ICONS["bell"], SLASH))
# skull = пейджер (вкладка «Сюжет», плитка сюжета)
icon("skull", [
    "",
    "",
    "..hhhhhhhhhhh",
    "..haaaaaaaaaad",
    "..ha.......aad",
    "..ha.h.hh..aad",
    "..ha.......aad",
    "..haaaaaaaaaad",
    "..hahhaahhaaad",
    "..haaaaaaaaaad",
    "..dddddddddddd",
    "........dd",
])

# ── система ─────────────────────────────────────────────────────────────────
for lvl, name in ((10, "battery-full"), (6, "battery-medium"), (2, "battery-low"), (0, "battery")):
    rows = ["", "", "", "",
            ".hhhhhhhhhhhh",
            ".h" + "." * 11 + "a",
            ".h" + "a" * lvl + "." * (11 - lvl) + "ahh",
            ".h" + "a" * lvl + "." * (11 - lvl) + "aaa",
            ".h" + "a" * lvl + "." * (11 - lvl) + "aaa",
            ".h" + "d" * lvl + "." * (11 - lvl) + "add",
            ".h" + "." * 11 + "a",
            ".dddddddddddd"]
    icon(name, rows)
icon("zap", [
    "",
    "........hhh",
    ".......haad",
    "......haad",
    ".....haad",
    "....haaaaaaa",
    "....ddddaad",
    ".......aad",
    "......aad",
    ".....aad",
    "....aad",
    "....dd",
])
icon("cpu", [
    "",
    "....a.a.a.a.a",
    "...hhhhhhhhhhh",
    "..ahaaaaaaaaad",
    "...ha.......ad",
    "..aha.hhhh..ada",
    "...ha.hdda..ad",
    "..aha.hdda..ada",
    "...ha.aaaa..ad",
    "..aha.......ada",
    "...haaaaaaaaad",
    "...ddddddddddd",
    "....a.a.a.a.a",
])
icon("memory-stick", [
    "", "", "",
    ".hhhhhhhhhhhhh",
    ".haaaaaaaaaaaad",
    ".ha.hh.hh.hh.ad",
    ".ha.dd.dd.dd.ad",
    ".haaaaaaaaaaaad",
    ".hddddddddddddd",
    ".a.a.a.a.a.a.a",
])
icon("thermometer", [
    "",
    "......hh",
    ".....ha.d",
    ".....ha.d",
    ".....ha.d.h",
    ".....hahd",
    ".....hahd.h",
    ".....hahd",
    ".....hahd.h",
    "....haaaad",
    "...haaaaaad",
    "...haaaaaad",
    "....dddddd",
])
icon("monitor", [
    "",
    "..hhhhhhhhhhhh",
    ".haaaaaaaaaaaaa",
    ".ha..........ad",
    ".ha.h........ad",
    ".ha..........ad",
    ".ha..........ad",
    ".ha..........ad",
    ".haaaaaaaaahaad",
    ".ddddddddddddd",
    ".....haaad",
    "...haaaaaaad",
    "...ddddddddd",
])
icon("terminal", over(ICONS["monitor"], ["", "", "", "", "...h", "....h", "...h", "......hhh"]))
icon("keyboard", [
    "", "", "", "",
    "hhhhhhhhhhhhhhh",
    "haaaaaaaaaaaaad",
    "ha.a.a.a.a.a.ad",
    "haaaaaaaaaaaaad",
    "haa.a.a.a.a.aad",
    "haaaaaaaaaaaaad",
    "haaa.......aaad",
    "hdddddddddddddd",
])
icon("wifi", [
    "",
    "......h",
    ".......h...h",
    "........h.h",
    ".........a",
    "..hhh....a....hh",
    ".h...h...a...h",
    "h..h..h..a..h",
    "..h.h....a",
    "........haad",
    ".......haaaad",
    "......haaaaaad",
    "......dddddddd",
])
icon("bluetooth", [
    "",
    "......hh",
    "......haa",
    "..h...ha.a",
    "...h..ha..a",
    "....h.ha.a",
    ".....hhaa",
    ".....haa",
    "....h.ha.a",
    "...h..ha..a",
    "..h...ha.a",
    "......haa",
    "......dd",
])
icon("power", [
    "",
    ".......hh",
    "....h..ha..h",
    "...ha..ha..ad",
    "..ha...ha...ad",
    "..ha...ha...ad",
    "..ha...dd...ad",
    "..ha........ad",
    "...ha......ad",
    "....haaaaaad",
    ".....dddddd",
])
icon("lock", [
    "",
    ".....hhhh",
    "....ha..ad",
    "...ha....ad",
    "...ha....ad",
    "..hhhhhhhhhd",
    "..haaaaaaaad",
    "..haaahdaaad",
    "..haaahdaaad",
    "..haaaadaaad",
    "..haaaaaaaad",
    "..ddddddddddd",
])
icon("logout", [
    "",
    ".hhhhhhh",
    ".haaaaad",
    ".haaaaad",
    ".haaaaad......h",
    ".haaaaad.hhhhhaa",
    ".haaaha..aaaaaaa",
    ".haaaaad.ddddddd",
    ".haaaaad......d",
    ".haaaaad",
    ".haaaaad",
    ".ddddddd",
])
icon("reload", [
    "",
    "......hhhh",
    "....hha...aa.h",
    "...ha......aha",
    "..ha.......aaa",
    "..ha......aaaa",
    "..ha",
    "..ha........ad",
    "..ha........ad",
    "...ha......ad",
    "....dda..add",
    "......dddd",
])
icon("settings-cog", [
    "",
    "......hh",
    "...h..ha..h",
    "..haahaaaaad",
    "...haaaaaad",
    "..haaa..aaad",
    ".hhaa....aadd",
    "..haaa..aaad",
    "...haaaaaad",
    "..haaaaaaaad",
    "...d..dd..d",
    "......dd",
])
icon("sliders", [
    "",
    "..h....h....h",
    "..a....a....a",
    ".hhh...a....a",
    ".aad...a....a",
    "..a....a...hhh",
    "..a...hhh..aad",
    "..a...aad...a",
    "..a....a....a",
    "..a....a....a",
    "..d....d....d",
])
icon("eye", [
    "", "", "", "",
    ".....hhhhhh",
    "...hha....aah",
    "..ha...hh...ad",
    ".ha...haad...ad",
    "..ha...dd...ad",
    "...dda....add",
    ".....dddddd",
])
icon("eye-off", over(ICONS["eye"], SLASH))
icon("gamepad", [
    "", "", "",
    "..hhhhhhhhhhhh",
    ".haaaaaaaaaaaad",
    "haahaaaaaaaahaad",
    "hahhhaaaaaahahad",
    "haahaaa..aaaahad",
    "haaaaaaaaaaaaaad",
    "haaaddddddddaaad",
    ".hdd........ddd",
])
icon("camera", [
    "", "", "",
    "...hhh.....h",
    ".hhhhhhhhhhhhhh",
    ".haaaaahhhaaaad",
    ".haaaah...daaad",
    ".haaah.hh..daad",
    ".haaah.hd..daad",
    ".haaaah...daaad",
    ".haaaaadddaaaad",
    ".ddddddddddddd",
])
icon("music", [  # кассета
    "", "", "",
    ".hhhhhhhhhhhhhh",
    ".haaaaaaaaaaaad",
    ".ha.hhhhhhhh.ad",
    ".ha.h.d..h.d.ad",
    ".ha.hdd..hdd.ad",
    ".ha.aaaaaaaa.ad",
    ".haaahhhhhaaaad",
    ".haahaaaaadaaad",
    ".ddddddddddddd",
])
icon("play", ["", "", "...h", "...hah", "...haah", "...haaah", "...haaaah", "...haaaaa", "...haaaad",
              "...haaad", "...haad", "...had", "...dd"])
icon("pause", ["", "", "", "...hhh..hhh", "...had..had", "...had..had", "...had..had", "...had..had",
               "...had..had", "...had..had", "...had..had", "...ddd..ddd"])
icon("forward", ["", "", "", "..h.....h", "..hah...hah", "..haah..haah", "..haaah.haaah", "..haaad.haaad",
                 "..haad..haad", "..had...had", "..dd....dd"])
icon("chevron-right", ["", "", "....hh", "....haa", ".....haa", "......haa", ".......haa", "......daa",
                       ".....daa", "....daa", "....dd"])
icon("chevron-left", [r[::-1] for r in ICONS["chevron-right"]])
icon("close", ["", "", "..hh......hh", "..haa....haa", "...haa..haa", "....haahaa", ".....haaa",
               "....haadaa", "...haa..daa", "..haa....daa", "..dd......dd"])
icon("search", [
    "",
    "...hhhhh",
    "..ha...ad",
    ".ha.h...ad",
    ".ha.h...ad",
    ".ha.....ad",
    "..ha...ad",
    "...dddddha",
    "........haa",
    ".........haa",
    "..........haa",
    "...........dd",
])
icon("save", [  # дискета
    "",
    ".hhhhhhhhhhhh",
    ".haa.hhhh.aaad",
    ".haa.hh.d.aaaad",
    ".haa.hh.d.aaaad",
    ".haaaaaaaaaaaad",
    ".haahhhhhhhhaad",
    ".haah......daad",
    ".haah......daad",
    ".haah......daad",
    ".ddddddddddddd",
])
icon("copy", [
    "",
    "....hhhhhhhh",
    "....haaaaaad",
    "....ha....ad",
    ".hhhhhhhh.ad",
    ".haaaaaad.ad",
    ".ha....ad.ad",
    ".ha....adaad",
    ".ha....adddd",
    ".ha....ad",
    ".haaaaaad",
    ".dddddddd",
])
icon("crop", ["", "...h", "...h", ".hhhhhhhhhh", "...h......a", "...h......a", "...h......a", "...h......a",
              "...h......a", "...hdddddda", "..........a", "..........aaaa", "..........a"])
icon("scale", ["", ".hhhh", ".haa", ".h.a", ".h..a", "......", "", "", "", "", "..........d..d", "...........d.d",
               "............dd", ".........dddd"])
icon("calendar", [
    "",
    "...h....h",
    ".hhahhhhahhhh",
    ".haaaaaaaaaaad",
    ".hddddddddddd",
    ".h.a.a.a.a.ad",
    ".h..........d",
    ".h.a.a.h.a.ad",
    ".h..........d",
    ".h.a.a.a.a.ad",
    ".ddddddddddd",
])
icon("clock", [
    "",
    "....hhhhhh",
    "...ha....ad",
    "..ha..h...ad",
    ".ha...h....ad",
    ".ha...h....ad",
    ".ha...hhh..ad",
    ".ha........ad",
    "..ha......ad",
    "...dd....dd",
    ".....dddd",
])
icon("trash", [  # железный мусорный бак
    "",
    "......hhh",
    "..hhhhhhhhhhh",
    "..ddddddddddd",
    "...ha.a.a.ad",
    "...ha.a.a.ad",
    "...ha.a.a.ad",
    "...ha.a.a.ad",
    "...ha.a.a.ad",
    "...ha.a.a.ad",
    "...ddddddddd",
])
icon("sun", [
    "",
    ".......h",
    "..h....h....h",
    "...h.......h",
    ".....hhhh",
    "....haaaad",
    ".hh.haaaad.dd",
    "....haaaad",
    ".....dddd",
    "...d.......d",
    "..d....d....d",
    ".......d",
])
icon("moon", ["", ".....hhh", "...hha", "..ha", "..ha", ".ha", ".ha", ".ha", "..ha", "..ha.......d",
              "...dda...dd", ".....dddd"])
# sparkles = пальма (живые обои)
icon("sparkles", [
    "...hh....hh",
    ".hhaah..haahh",
    "h....hhh....h",
    "...hhaahaah",
    "..h...ha...h",
    "......ha",
    ".......a",
    ".......a",
    "......ha",
    "......ha",
    "......ha",
    ".....haad",
    "....dddddd",
])
# fire = бочка с огнём
icon("fire", [
    "......h",
    ".....hah..h",
    "...h.haah.ah",
    "...hahaaahaa",
    "..haaaaaaaaa",
    "..hhhhhhhhhhh",
    "..haaaaaaaaad",
    "..hddddddddd",
    "..haaaaaaaaad",
    "..haaaaaaaaad",
    "..hddddddddd",
    "..haaaaaaaaad",
    "..ddddddddddd",
])
# candle = баллончик
icon("candle", [
    "",
    "......hh..h.h",
    "......dd...h",
    ".....hhhh",
    "....haaaad",
    "....hhhhhd",
    "....haaaad",
    "....hahaad",
    "....hahaad",
    "....hahaad",
    "....haaaad",
    "....dddddd",
])


# ── рендер ──────────────────────────────────────────────────────────────────

def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def shade(c, k):
    return tuple(max(0, min(255, int(v + (255 - v) * k if k > 0 else v * (1 + k)))) for v in c)


def render(rows, main, outline):
    pal = {"a": main + (255,), "h": shade(main, 0.35) + (255,), "d": shade(main, -0.35) + (255,)}
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    filled = set()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in pal:
                img.putpixel((x, y), pal[ch])
                filled.add((x, y))
    # обводка: все пустые соседи (8 направлений)
    for (x, y) in list(filled):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (x + dx, y + dy)
                if 0 <= p[0] < 16 and 0 <= p[1] < 16 and p not in filled:
                    img.putpixel(p, outline + (255,))
    return img


def main():
    cfg = json.loads((ROOT / "themes/westside/theme.json").read_text())["art"]
    outline = rgb(cfg.get("k", "#0D0906"))
    slots = {k: rgb(cfg[k]) for k in ("scarlet", "bone", "dim", "blood", "black")}
    OUT.mkdir(parents=True, exist_ok=True)
    n = 0
    for name, rows in ICONS.items():
        for cname, col in slots.items():
            # на «чёрном» обводка светлая, иначе иконку не видно
            img = render(rows, col, rgb(cfg["bone"]) if cname == "black" else outline)
            img.resize((24, 24), Image.NEAREST).save(OUT / f"{name}-{cname}-24.png")
            img.resize((48, 48), Image.NEAREST).save(OUT / f"{name}-{cname}-48.png")
            n += 2
    # шахматка для нажатой кнопки (Bevel)
    t = Image.new("RGBA", (2, 2), rgb(cfg.get("checker1", "#2B1E16")) + (255,))
    t.putpixel((0, 0), rgb(cfg.get("checker2", "#5A3E26")) + (255,))
    t.putpixel((1, 1), rgb(cfg.get("checker2", "#5A3E26")) + (255,))
    t.save(OUT / "checker.png")
    # лист для просмотра
    sheet = Image.new("RGBA", (len(ICONS) * 52 + 4, 56), rgb("#2B1E16") + (255,))
    for i, rows in enumerate(ICONS.values()):
        im = render(rows, slots["scarlet"], outline).resize((48, 48), Image.NEAREST)
        sheet.paste(im, (4 + i * 52, 4), im)
    sheet.save(ROOT / "themes/westside/assets/preview-ui-icons.png")
    print(f"westside ui icons: {len(ICONS)} x {len(slots)} цветов x 2 размера = {n} PNG -> {OUT}")


if __name__ == "__main__":
    main()
