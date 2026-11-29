"""Палитра генераторов графики для темы.

Генераторы (frames.py, emblem.py) берут цвета из themes/<имя>/theme.json, раздел "art",
и пишут в themes/<имя>/assets/. Имя темы — первый аргумент, по умолчанию westside.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def theme_name():
    return sys.argv[1] if len(sys.argv) > 1 else None


def art(defaults):
    """defaults — цвета по умолчанию; возвращает (цвета, папка assets) для выбранной темы."""
    name = theme_name() or "westside"
    cfg = json.loads((ROOT / "themes" / name / "theme.json").read_text())
    colors = dict(defaults)
    colors.update(cfg.get("art", {}))
    return colors, ROOT / "themes" / name / "assets"


def rgba(hexc, a=255):
    hexc = hexc.lstrip("#")
    return tuple(int(hexc[i:i + 2], 16) for i in (0, 2, 4)) + (a,)
