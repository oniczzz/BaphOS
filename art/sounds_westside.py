"""Звуки темы Westside — синтез с нуля (numpy), никаких чужих сэмплов. 44.1 кГц, моно, 16 бит.
Имена — те же «слоты», что у BaphOS (оболочка зовёт Sfx.play("bell") и т.д.), звучание своё:

  bell.wav       уведомление: пейджер «бип-бип» (дважды)
  talk.wav       короткий писк кнопки пейджера
  open.wav       Пуск / Бумбокс / карта: щелчок крышки раскладушки и тон набора
  close.wav      закрыто: щелчок кассетника «стоп»
  tick.wav       клавиши кассетника и телефона: сухой пластиковый щелчок
  lock.wav       блокировка: трубку повесили — щелчок и короткие гудки
  login.wav      вход: тональный набор номера и бас
  slam.wav       баннер «МИССИЯ ВЫПОЛНЕНА»: короткий бас-грув с бочкой
  shutter.wav    скриншот: мыльница — щелчок и перемотка плёнки
  step.wav       карта района: «поворотник» тик-так
  portal-in.wav  окно ушло на другой монитор: баллончик «пшш» (затухает)
  portal-out.wav окно пришло: баллончик «пшш» (нарастает)
  glitch.wav     помехи магнитофона (зажёванная плёнка)
  whisper.wav    радиошум между станциями
  siren.wav      сирена (пять звёзд розыска)

Запуск: python3 art/sounds_westside.py [папка]   (по умолчанию themes/westside/assets/sounds)
"""
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
rng = np.random.default_rng(1996)


def t_of(dur):
    return np.arange(int(RATE * dur)) / RATE


def adsr(n, a=0.005, r=0.05):
    t = np.arange(n) / RATE
    dur = n / RATE
    return np.clip(np.minimum(t / max(a, 1e-6), (dur - t) / max(r, 1e-6)), 0, 1)


def sq(f, t, duty=0.5):
    return np.where((t * f) % 1.0 < duty, 1.0, -1.0)


def lowpass(x, k):
    """Простой однополюсный фильтр: k в (0, 1], меньше — темнее."""
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        y[i] = acc
    return y


def silence(d):
    return np.zeros(int(RATE * d))


def save(out, name, x, gain=0.5):
    x = np.asarray(x, dtype=float)
    peak = max(1e-9, np.abs(x).max())
    x = np.clip(x / peak * gain, -1, 1)
    with wave.open(str(out / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def beep(f, d, duty=0.5):
    t = t_of(d)
    return sq(f, t, duty) * adsr(len(t), 0.002, 0.01)


def click(d=0.012, f=2200):
    t = t_of(d)
    return (rng.uniform(-1, 1, len(t)) * 0.6 + np.sin(2 * np.pi * f * t)) * np.exp(-t / (d / 4))


def dtmf(lo, hi, d=0.09):
    t = t_of(d)
    return (np.sin(2 * np.pi * lo * t) + np.sin(2 * np.pi * hi * t)) * adsr(len(t), 0.004, 0.01)


def hiss(d, rise):
    n = int(RATE * d)
    x = rng.uniform(-1, 1, n)
    x = x - lowpass(x, 0.35)                         # убрать низ — остаётся «пшш»
    t = np.arange(n) / RATE
    e = (t / d) ** 0.6 if rise else (1 - t / d) ** 1.4
    rattle = 1 + 0.25 * np.sin(2 * np.pi * 31 * t)   # дребезг шарика в баллоне
    return x * e * rattle * adsr(n, 0.01, 0.03)


def kick(d=0.25):
    t = t_of(d)
    f = 55 + 90 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.09)


def bass(f, d):
    t = t_of(d)
    # «резиновый» синт-бас: квадрат + синус, фильтр раскрывается и закрывается
    x = 0.6 * np.sin(2 * np.pi * f * t) + 0.4 * sq(f, t, 0.35)
    return lowpass(x, 0.08) * adsr(len(t), 0.004, 0.05) * np.exp(-t / (d * 1.2))


def lead(f, d, bend=0.0):
    t = t_of(d)
    ff = f * (1 + bend * (1 - np.exp(-t / 0.05)))
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.15, 0, 1)
    return np.sin(2 * np.pi * np.cumsum(ff * vib) / RATE) * adsr(len(t), 0.01, 0.06)


def mix(*parts):
    n = max(len(p[1]) + int(RATE * p[0]) for p in parts)
    out = np.zeros(n)
    for start, x, g in parts:
        i = int(RATE * start)
        out[i:i + len(x)] += x * g
    return out


def main(out):
    out = Path(out)
    if out.is_symlink():
        raise SystemExit(f"{out} — симлинк; звукам темы нужна своя папка")
    out.mkdir(parents=True, exist_ok=True)

    # пейджер: бип-бип, пауза, бип-бип
    bb = np.concatenate([beep(2900, 0.07), silence(0.05), beep(2900, 0.07)])
    save(out, "bell.wav", np.concatenate([bb, silence(0.18), bb]), 0.2)
    save(out, "talk.wav", beep(3300, 0.025), 0.18)

    # раскладушка: щёлк-щёлк крышки и короткий тон набора
    save(out, "open.wav", mix((0, click(0.01, 1800), 1), (0.045, click(0.012, 1400), 0.8),
                              (0.09, dtmf(350, 440, 0.12), 0.35)), 0.4)
    save(out, "close.wav", mix((0, click(0.015, 900), 1), (0.03, click(0.02, 600), 0.6)), 0.38)
    save(out, "tick.wav", click(0.008, 2600), 0.25)

    # трубку повесили: клац и три коротких гудка
    busy = np.concatenate([np.concatenate([dtmf(480, 620, 0.12), silence(0.08)]) for _ in range(3)])
    save(out, "lock.wav", mix((0, click(0.02, 700), 1), (0.08, busy, 0.4)), 0.45)

    # вход: набор номера (DTMF), потом бас и аккорд
    keys = [(697, 1209), (770, 1336), (852, 1477), (941, 1336), (697, 1336)]
    dial = np.concatenate([np.concatenate([dtmf(lo, hi, 0.08), silence(0.04)]) for lo, hi in keys])
    save(out, "login.wav", mix((0, dial, 0.5), (0.65, kick(), 0.9), (0.65, bass(55, 0.6), 0.8),
                               (0.65, lead(220, 0.7), 0.25), (0.65, lead(277.2, 0.7), 0.2), (0.65, lead(329.6, 0.7), 0.2)), 0.5)

    # «МИССИЯ ВЫПОЛНЕНА»: два такта бас-грува с бочкой и «вжух» лида вверх
    beat = 60 / 92 / 2                                 # восьмая при 92 bpm
    line = [(0, 41.2, 1.5), (3, 41.2, 0.5), (4, 49.0, 1), (5, 55.0, 1), (6, 61.7, 1.5)]
    parts = [(beat * s, bass(f * 2, beat * d), 0.9) for s, f, d in line]
    parts += [(beat * s, kick(), 1.0) for s in (0, 3, 4)]
    parts += [(beat * 4, lead(659.3, beat * 4, bend=0.02), 0.22), (beat * 0, lead(493.9, beat * 3.5, bend=-0.03), 0.2)]
    save(out, "slam.wav", mix(*parts), 0.55)

    # мыльница: щелчок затвора и трещотка перемотки
    wind = np.concatenate([np.concatenate([click(0.006, 3000), silence(0.022)]) for _ in range(9)])
    save(out, "shutter.wav", mix((0, click(0.02, 1200), 1), (0.12, wind, 0.6)), 0.35)

    # поворотник: тик-так
    save(out, "step.wav", mix((0, click(0.01, 1700), 1), (0.16, click(0.01, 1300), 0.8)), 0.6)

    # баллончик
    save(out, "portal-in.wav", hiss(0.35, rise=False), 0.28)
    save(out, "portal-out.wav", hiss(0.35, rise=True), 0.28)

    # зажёванная плёнка: тон плавает и рвётся
    t = t_of(0.4)
    warble = np.sin(2 * np.pi * np.cumsum(330 * (1 + 0.15 * np.sin(2 * np.pi * 7 * t) - 0.5 * t)) / RATE)
    warble *= (rng.uniform(0, 1, len(t)) > 0.08) * adsr(len(t), 0.005, 0.05)
    save(out, "glitch.wav", warble, 0.25)

    # радиошум между станциями
    n = int(RATE * 0.9)
    st = rng.uniform(-1, 1, n)
    st = lowpass(st, 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * np.arange(n) / RATE)) * adsr(n, 0.1, 0.3)
    save(out, "whisper.wav", st, 0.2)

    # сирена: вой вверх-вниз, два цикла
    t = t_of(1.6)
    f = 650 + 450 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 0.8))
    siren = np.sin(2 * np.pi * np.cumsum(f) / RATE) * 0.7 + 0.3 * sq(f / 2, t)
    save(out, "siren.wav", lowpass(siren, 0.3) * adsr(len(t), 0.05, 0.2), 0.3)

    print(f"westside sounds -> {out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else str(Path(__file__).resolve().parent.parent / "themes/westside/assets/sounds"))
