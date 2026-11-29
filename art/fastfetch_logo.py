"""Логотип fastfetch (ff): пальма из иконок темы на фоне закатного солнца, полублоками ▀ с цветом (24-бит ANSI).
Своя графика: рисунок пальмы — из art/ui_icons_westside.py (иконка «sparkles»).

Запуск: python3 art/fastfetch_logo.py [файл]   (по умолчанию fastfetch/logo.txt)
"""
import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("wsicons", ROOT / "art/ui_icons_westside.py")
ws = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ws)

PALM = ws.ICONS["sparkles"]
COL = {"a": (26, 18, 13), "h": (43, 30, 22), "d": (13, 9, 6)}      # силуэт пальмы
SUN = (242, 208, 138)
SKY = [(138, 80, 64), (176, 106, 40), (208, 120, 40), (232, 137, 43), (242, 160, 70), (242, 180, 90)]


def pixel(x, y):
    ch = PALM[y][x]
    if ch in COL:
        return COL[ch]
    if (x - 11) ** 2 + (y - 9) ** 2 <= 12:                         # солнце за пальмой
        return SUN
    return SKY[min(len(SKY) - 1, y * len(SKY) // 16)]


def main(out):
    lines = []
    for y in range(0, 16, 2):
        row = []
        for x in range(16):
            t, b = pixel(x, y), pixel(x, y + 1)
            row.append(f"\033[38;2;{t[0]};{t[1]};{t[2]}m\033[48;2;{b[0]};{b[1]};{b[2]}m▀")
        lines.append("".join(row) + "\033[0m")
    Path(out).write_text("\n".join(lines) + "\n")
    print(f"fastfetch logo -> {out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else str(ROOT / "fastfetch/logo.txt"))
