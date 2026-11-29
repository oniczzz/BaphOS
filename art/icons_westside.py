"""Тема значков Westside (программы, папки, кнопки окна) — свои рисунки 16x16.
Улицы 90-х: ЭЛТ-монитор, картонная коробка вместо папки, кассета VHS, мыльница-полароид, бумбокс,
ящик, железный бак. Тёмная обводка ставится автоматически. Имена и псевдонимы программ — в NAMES;
всего, чего нет, ищется в Adwaita/hicolor.

Запуск: python3 art/icons_westside.py [папка]   (по умолчанию themes/westside/icons/Westside;
курсор туда кладёт art/cursor.py с темой westside)
"""
import sys
from pathlib import Path

from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))

ROOT = Path(__file__).resolve().parent.parent
C = {
    "o": "#E8892B", "O": "#F2B45A", "b": "#7A4A22", "B": "#3A2A1C", "g": "#6B8E3A", "G": "#8DB04E",
    "w": "#F2E2C4", "W": "#D8C8A8", "s": "#8A7560", "S": "#5A4636", "l": "#3A6EA5", "L": "#5E90C4",
    "r": "#C43A2F", "y": "#F2D08A", "n": "#1A120D", "c": "#9AAE6A", "C": "#1E2A12",
}
OUTLINE = (13, 9, 6, 255)
D = {}

# имена значков и псевдонимы программ (как ищут их приложения)
NAMES = [
    ['utilities-terminal', 'terminal', 'foot', 'kitty', 'Alacritty', 'org.gnome.Console', 'org.codeberg.dnkl.foot', 'java17-openjdk', 'java'],
    ['system-file-manager', 'org.gnome.Nautilus', 'nautilus', 'folder', 'inode-directory', 'folder-open'],
    ['web-browser', 'helium-browser', 'helium', 'firefox', 'chromium', 'google-chrome', 'internet-web-browser'],
    ['steam', 'applications-games', 'input-gaming', 'com.heroicgameslauncher.hgl', 'net.lutris.Lutris', 'io.github.Faugus.faugus-launcher', 'org.prismlauncher.PrismLauncher', 'wine', 'winetricks', 'lutris', 'heroic'],
    ['discord', 'com.discordapp.Discord', 'internet-chat'],
    ['org.telegram.desktop', 'telegram', 'telegram-desktop', 'mail-client', 'internet-mail'],
    ['preferences-system', 'preferences-desktop', 'org.gnome.Settings', 'qt6ct', 'qt5ct', 'nwg-displays', 'wdisplays', 'preferences-desktop-theme', 'preferences-desktop-display', 'systemsettings', 'applications-system', 'org.gnome.tweaks', 'btrfs-assistant', 'scx-manager', 'network.cycles.wdisplays', 'org.cachyos.KernelManager', 'org.cachyos.scx-manager', 'LimineSnapperSync', 'CMakeSetup'],
    ['utilities-system-monitor', 'btop', 'htop', 'org.gnome.SystemMonitor', 'io.missioncenter.MissionCenter', 'mission-center', 'hwloc', 'lstopo', 'nvtop', 'io.github.benjamimgois.goverlay'],
    ['accessories-text-editor', 'text-editor', 'nvim', 'micro', 'org.gnome.TextEditor', 'meld', 'org.gnome.Meld', 'text-x-generic', 'gvim', 'vim', 'text-plain', 'text-x-script', 'application-x-shellscript', 'text-x-shellscript', 'text-markdown', 'text-x-markdown', 'text-x-python', 'text-x-python3', 'application-json', 'text-x-log', 'text-x-csrc', 'text-x-chdr', 'text-x-c++src', 'application-javascript', 'text-x-javascript', 'text-html', 'text-css', 'text-x-qml', 'application-xml', 'text-xml', 'application-toml', 'text-x-makefile', 'text-x-readme', 'x-office-document', 'application-x-desktop', 'text-x-kotlin', 'text-x-java'],
    ['eog', 'org.gnome.eog', 'image-viewer', 'org.gnome.Loupe', 'image-x-generic', 'qview', 'com.interversehq.qView'],
    ['mpv', 'multimedia-video-player', 'vlc', 'video-x-generic', 'org.gnome.Totem', 'celluloid', 'scrcpy', 'qv4l2', 'qvidcap'],
    ['pavucontrol', 'org.pulseaudio.pavucontrol', 'multimedia-volume-control', 'helvum', 'org.pipewire.Helvum', 'audio-x-generic', 'audio-volume-high'],
    ['ark', 'org.kde.ark', 'file-roller', 'org.gnome.FileRoller', 'package-x-generic', 'application-x-archive', 'system-software-install', 'cachyos-pi', 'shelly'],
    ['com.obsproject.Studio', 'obs', 'media-record', 'gpu-screen-recorder'],
    ['application-x-executable', 'applications-other', 'cachyos-hello', 'org.cachyos.hello', 'system-run'],
    ['user-home', 'folder-home', 'user-home-symbolic'],
    ['folder-download', 'user-download', 'folder-downloads'],
    ['folder-documents', 'user-documents'],
    ['folder-pictures', 'user-pictures'],
    ['folder-music', 'user-music'],
    ['folder-videos', 'user-videos'],
    ['user-desktop', 'folder-desktop'],
    ['user-trash', 'user-trash-full', 'trash-empty', 'trash-full'],
    ['drive-harddisk', 'drive-harddisk-system', 'drive-removable-media', 'media-removable'],
    ['window-close-symbolic', 'window-close'],
    ['window-maximize-symbolic', 'window-maximize'],
    ['window-restore-symbolic', 'window-restore'],
    ['window-minimize-symbolic', 'window-minimize'],
]
SIZES = (16, 32, 48, 64)
CONTEXTS = {"apps": "Applications", "places": "Places", "mimetypes": "MimeTypes", "actions": "Actions"}


def context(names):
    n = names[0]
    if n.startswith("window-"):
        return "actions"
    if n.startswith(("folder", "user-", "inode", "drive", "trash")):
        return "places"
    if "-x-" in n or n.startswith(("text-", "image-x", "video-x", "audio-x", "package-")):
        return "mimetypes"
    return "apps"



def draw(key, rows):
    rows = [r.ljust(16, ".") for r in rows] + ["." * 16] * (16 - len(rows))
    assert all(len(r) == 16 for r in rows), key
    D[key] = rows


def over(rows, extra):
    extra = list(extra) + [""] * (16 - len(extra))
    return ["".join(e if e != "." else r for r, e in zip(a.ljust(16, "."), b.ljust(16, "."))) for a, b in zip(rows, extra)]


draw("terminal", [                    # ЭЛТ-монитор с зелёным экраном
    "",
    ".WWWWWWWWWWWWWW",
    ".WssssssssssssW",
    ".WsccccccccccsS",
    ".WscCcccccccsS",
    ".WsccCccccccsS",
    ".WscCcccccccsS",
    ".WsccccCCCccsS",
    ".WsccccccccccsS",
    ".WssssssssssssS",
    ".WWWWWWWWWWrWWS",
    ".SSSSSSSSSSSSSS",
    ".....WWWWWS",
    "...WWWWWWWWWS",
    "...SSSSSSSSSS",
])
BOX = [                               # картонная коробка
    "",
    "",
    ".O.........O",
    ".oO.......Oo",
    "..oOOOOOOOo",
    ".OOOOOOOOOOOOOO",
    ".oooooooooooooo",
    ".ooooyyyyyooooo",
    ".ooooooooooooob",
    ".ooooooooooooob",
    ".ooooooooooooob",
    ".ooooooooooooob",
    ".ooooooooooooob",
    ".bbbbbbbbbbbbbb",
]
draw("folder", BOX)
draw("browser", [                     # глобус на подставке
    "",
    ".....LLLLL",
    "...LLlggllLL",
    "..LlgggglllLl",
    "..lgggglllllll",
    ".Llggglllggglll",
    ".llllllllgggggl",
    ".lllllllgggggll",
    "..llgglllgggll",
    "..lgggglllllll",
    "...llggglllll",
    ".....lllll..s",
    "...........s",
    "......sssss",
    ".....SSSSSSS",
])
draw("games", [                       # аркадный джойстик
    "",
    "......rr",
    ".....rrrr",
    ".....rrrr",
    "......rr",
    ".......s",
    ".......s",
    ".......s",
    "..nnnnnsnnnnnn",
    ".nnnnnnnnnnnnnn",
    ".nnyynnnnnnrrnn",
    ".nnyynnnnnnrrnn",
    ".nnnnnnnnnnnnnn",
    ".SSSSSSSSSSSSSS",
])
draw("chat", [                        # рация
    "...s",
    "...s",
    "...s",
    "..nnnnnnnnn",
    "..nSSSSSSSn",
    "..nScccccSn",
    "..nSCcCccSn",
    "..nScccccSn",
    "..nSSSSSSSn",
    "..nsnsnsnsn",
    "..nnsnsnsnn",
    "..nsnsnsnsn",
    "..nnnrrnnnn",
    "..nnnnnnnnn",
])
draw("mail", [                        # конверт авиапочты
    "", "", "",
    ".wwwwwwwwwwwwww",
    ".wWwwwwwwwwwwWw",
    ".wwWwwwwwwwwWww",
    ".wwwWWwwwwWWwww",
    ".wwwwwWWWWwwwww",
    ".wwwwwwwwwwwwww",
    ".wwwwwwwwwwwwww",
    ".rlrlrlrlrlrlrl",
    ".WWWWWWWWWWWWWW",
])
draw("settings", [                    # гаечный ключ
    "",
    "..........ss",
    ".........s..s",
    ".........s.ss",
    "........sssS",
    ".......sssS",
    "......sssS",
    ".....sssS",
    "....sssS",
    "...sssS",
    "..ssSS",
    ".ss.S",
    ".s.s",
    "..s",
])
draw("monitor", [                     # спидометр
    "", "",
    "....nnnnnnn",
    "..nnwnnwnnwnn",
    ".nwnnnnnnnnnrn",
    ".nnnnnnnnnnrnn",
    "nwnnnnnnnnrnnwn",
    "nnnnnnnnnrnnnnn",
    "nnnnnnnnonnnnnn",
    "nwnnnnnnnnnnnwn",
    "nnnnnnnnnnnnnnn",
    ".SSSSSSSSSSSSS",
])
draw("editor", [                      # блокнот на пружине
    "",
    "..s.s.s.s.s.s",
    ".wswswswswswsw",
    ".wwwwwwwwwwwwW",
    ".wllllllllllwW",
    ".wwwwwwwwwwwwW",
    ".wllllllllwwwW",
    ".wwwwwwwwwwwwW",
    ".wllllllllllwW",
    ".wwwwwwwwwwwwW",
    ".wllllllwwwwwW",
    ".wwwwwwwwwwwwW",
    ".WWWWWWWWWWWWW",
])
draw("image", [                       # полароид с закатом
    "",
    ".wwwwwwwwwwwww",
    ".wwwwwwwwwwwww",
    ".wwrrrrrrrrrww",
    ".wwooooyyoooww",
    ".wwoooyyyyooww",
    ".wwOOOOyyOOOww",
    ".wwnngnnnngnww",
    ".wwnngnnnngnww",
    ".wwnnnnnnnnnww",
    ".wwwwwwwwwwwww",
    ".wwwwwwwwwwwww",
    ".wwwwwwwwwwwww",
    ".WWWWWWWWWWWWW",
])
draw("video", [                       # кассета VHS
    "", "", "",
    ".nnnnnnnnnnnnnn",
    ".nwwwwwwwwwwwwn",
    ".nwoooooooooown",
    ".nwwwwwwwwwwwwn",
    ".nnSSnnnnnnSSnn",
    ".nSssSnnnnSssSn",
    ".nnSSnnnnnnSSnn",
    ".nnnnnnnnnnnnnn",
    ".nnnnnnnnnnnnnn",
])
draw("audio", [                       # бумбокс
    "",
    "....SSSSSSSS",
    "...S........S",
    ".nnnnnnnnnnnnnn",
    ".nSSSnnnnnnSSSn",
    ".SsssSnccnSsssS",
    ".SsnsSnnnnSsnsS",
    ".SsssSnyrnSsssS",
    ".nSSSnnnnnnSSSn",
    ".nnnnnnnnnnnnnn",
    ".SSSSSSSSSSSSSS",
])
draw("archive", [                     # деревянный ящик
    "", "",
    ".bbbbbbbbbbbbbb",
    ".boooooooooooob",
    ".bbbbbbbbbbbbbb",
    ".bOb.......bOb",
    ".bobooooooobob",
    ".bob.ooooo.bob",
    ".bob..ooo..bob",
    ".bobooooooobob",
    ".bbbbbbbbbbbbbb",
    ".boooooooooooob",
    ".bbbbbbbbbbbbbb",
])
draw("record", [                      # видеокамера
    "", "", "",
    "..nnnnnnnnn",
    ".nnSSSSSSSnn.nn",
    ".nSSSSSSSSSnnnn",
    ".nSnnnSSSrSnnnn",
    ".nSnLnSSSSSnnnn",
    ".nSnnnSSSSSnnnn",
    ".nSSSSSSSSSnnnn",
    ".nnSSSSSSSnn.nn",
    "..nnnnnnnnn",
])
draw("generic", [                     # дискета
    "",
    ".nnnnnnnnnnnnn",
    ".nnnsssssssnnn",
    ".nnnssnSssnnnn",
    ".nnnssnSssnnnn",
    ".nnnsssssssnnn",
    ".nnnnnnnnnnnnn",
    ".nnwwwwwwwwwnn",
    ".nnwllllllwwnn",
    ".nnwwwwwwwwwnn",
    ".nnwllllwwwwnn",
    ".nnwwwwwwwwwnn",
    ".nnnnnnnnnnnnn",
])
draw("trash", [                       # железный бак
    "",
    "......sss",
    "..sssssssssss",
    "..SSSSSSSSSSS",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...sWsSsSsSs",
    "...SSSSSSSSS",
])
draw("drive", [
    "", "", "",
    ".ssssssssssssss",
    ".sWWWWWWWWWWWWS",
    ".sWnnnnnnnnnnWS",
    ".sWnnnnnnnnnnWS",
    ".sWWWWWWWWWWWWS",
    ".sWWWWWWWWWgWWS",
    ".SSSSSSSSSSSSSS",
])
# эмблемы на коробках-папках
EMBLEM = {
    "home": ["", "", "", "", "", "", "", "......n", ".....nwn", "....nwwwn", ".....wnw", ".....wnw"],
    "download": ["", "", "", "", "", "", "", "......nn", "......nn", "....nnnnnn", ".....nnnn", "......nn"],
    "documents": ["", "", "", "", "", "", "", ".....wwwww", ".....wnnnw", ".....wwwww", ".....wnnnw", ".....wwwww"],
    "pictures": ["", "", "", "", "", "", "", ".....wwwww", ".....wyyww", ".....wgggw", ".....wwwww"],
    "music": ["", "", "", "", "", "", "", ".......nnn", ".......n.n", ".....nnn.n", ".....nn.nn", "........nn"],
    "videos": ["", "", "", "", "", "", "", ".....nnnnn", ".....nwnwn", ".....nnnnn", ".....nwnwn", ".....nnnnn"],
    "desktop": ["", "", "", "", "", "", "", ".....nnnnnn", ".....nccccn", ".....nccccn", ".....nnnnnn", ".......nn"],
}
for k, e in EMBLEM.items():
    draw("folder-" + k, over(BOX, e))
# кнопки окна: символические (GTK перекрашивает), толстые и квадратные
draw("w-close", ["", "", "", "..ww.......ww", "..www.....www", "...www...www", "....wwwwwww", ".....wwwww",
                 ".....wwwww", "....wwwwwww", "...www...www", "..www.....www", "..ww.......ww"])
draw("w-max", ["", "", "", "..wwwwwwwwwww", "..wwwwwwwwwww", "..ww.......ww", "..ww.......ww", "..ww.......ww",
               "..ww.......ww", "..ww.......ww", "..wwwwwwwwwww", "..wwwwwwwwwww"])
draw("w-restore", ["", "", "", ".....wwwwwwww", ".....wwwwwwww", ".....w......w", "..wwwwwwww..w", "..wwwwwwww..w",
                   "..ww....wwwww", "..ww....ww", "..wwwwwwww", "..wwwwwwww"])
draw("w-min", ["", "", "", "", "", "", "", "", "", "", "..wwwwwwwwwww", "..wwwwwwwwwww"])

PICK = {
    "utilities-terminal": "terminal", "system-file-manager": "folder", "web-browser": "browser", "steam": "games",
    "discord": "chat", "org.telegram.desktop": "mail", "preferences-system": "settings",
    "utilities-system-monitor": "monitor", "accessories-text-editor": "editor", "eog": "image", "mpv": "video",
    "pavucontrol": "audio", "ark": "archive", "com.obsproject.Studio": "record", "application-x-executable": "generic",
    "user-home": "folder-home", "folder-download": "folder-download", "folder-documents": "folder-documents",
    "folder-pictures": "folder-pictures", "folder-music": "folder-music", "folder-videos": "folder-videos",
    "user-desktop": "folder-desktop", "user-trash": "trash", "drive-harddisk": "drive",
    "window-close-symbolic": "w-close", "window-maximize-symbolic": "w-max",
    "window-restore-symbolic": "w-restore", "window-minimize-symbolic": "w-min",
}


def rgba(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def render(rows):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in C:
                img.putpixel((x, y), rgba(C[ch]))
    alpha = img.getchannel("A").filter(ImageFilter.MaxFilter(3))
    out = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    out.paste(Image.new("RGBA", (16, 16), OUTLINE), (0, 0), alpha)
    out.alpha_composite(img)
    return out


def main(out):
    out = Path(out)
    dirs = []
    for size in SIZES:
        for ctx in CONTEXTS:
            (out / f"{size}x{size}" / ctx).mkdir(parents=True, exist_ok=True)
            dirs.append((size, ctx))
    for names in NAMES:
        rows = D[PICK[names[0]]]
        ctx = context(names)
        if names[0].endswith("-symbolic"):
            rects = "".join(f'<rect x="{x}" y="{y}" width="1" height="1"/>'
                            for y, row in enumerate(rows) for x, ch in enumerate(row) if ch != ".")
            for size in SIZES:
                d = out / f"{size}x{size}" / ctx
                (d / f"{names[0]}.svg").write_text(
                    f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 16 16" '
                    f'shape-rendering="crispEdges"><g fill="#bebebe">{rects}</g></svg>')
            # и обычные PNG для остальных имён (window-close.png и т.п. — их берёт gtk/gtk.css)
            img16 = render(rows)
            for size in SIZES:
                d = out / f"{size}x{size}" / ctx
                for alias in names[1:]:
                    img16.resize((size, size), Image.NEAREST).save(d / f"{alias}.png")
            continue
        img16 = render(rows)
        for size in SIZES:
            d = out / f"{size}x{size}" / ctx
            img16.resize((size, size), Image.NEAREST).save(d / f"{names[0]}.png")
            for alias in names[1:]:
                link = d / f"{alias}.png"
                if link.is_symlink() or link.exists():
                    link.unlink()
                link.symlink_to(f"{names[0]}.png")
    lines = ["[Icon Theme]", "Name=Westside", "Comment=Westside: значки улиц 90-х и курсор",
             "Inherits=Adwaita,hicolor", "Directories=" + ",".join(f"{s}x{s}/{c}" for s, c in dirs), ""]
    for s, c in dirs:
        lines += [f"[{s}x{s}/{c}]", f"Size={s}", f"Context={CONTEXTS[c]}", "Type=Fixed", ""]
    (out / "index.theme").write_text("\n".join(lines))
    keys = list(dict.fromkeys(PICK.values()))
    prev = Image.new("RGBA", (len(keys) * 68 + 4, 72), (43, 30, 22, 255))
    for i, k in enumerate(keys):
        im = render(D[k]).resize((64, 64), Image.NEAREST)
        prev.paste(im, (4 + i * 68, 4), im)
    prev.save(ROOT / "themes/westside/assets/preview-icons.png")
    print(f"westside icon theme: {len(NAMES)} значков -> {out}")
    # курсор Westside: оранжевая заливка, тёмная обводка (нужен xcursorgen)
    import shutil
    if shutil.which("xcursorgen"):
        import cursor
        cursor.FILL, cursor.EDGE = rgba(C["o"]), OUTLINE
        cursor.main(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else str(ROOT / "themes/westside/icons/Westside"))
