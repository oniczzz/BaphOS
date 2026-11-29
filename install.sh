#!/usr/bin/env bash
# BaphOS: собирает графику и подключает райс к niri.
#   ./install.sh            пользовательская часть
#   ./install.sh --system   плюс экран входа SDDM и курсор для него (через sudo)
# Что делает (только в ~/.config и ~/.local/share):
#   ~/.config/niri/config.kdl      — короткий файл: include BaphOS + include "monitor.kdl" (твои мониторы)
#   ~/.config/quickshell/baphos    — симлинк на оболочку из репозитория
#   ~/.local/share/icons/BaphOS    — симлинк на тему значков и курсор
#   foot, fastfetch, fish (prompt и цвета) — симлинки на файлы репозитория
# Чужой файл на месте не удаляется: он переименовывается в <имя>.bak.<дата>.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
H="${HOME:?HOME не задан}"
STAMP="$(date +%Y%m%d-%H%M%S)"

say() { printf '\033[1;31m[BaphOS]\033[0m %s\n' "$*"; }

backup() { # backup <путь>: убирает с дороги, не удаляя
  local p="$1"
  if [[ -L "$p" ]]; then
    rm -- "$p"                      # симлинк: убираем только сам симлинк
  elif [[ -e "$p" ]]; then
    mv -- "$p" "$p.bak.$STAMP"
    say "бэкап: $p.bak.$STAMP"
  fi
}

link() { # link <в репо> <куда>
  local src="$REPO/$1" dst="$2"
  [[ -e "$src" ]] || { say "нет $src"; exit 1; }
  [[ -L "$dst" && "$(readlink -- "$dst")" == "$src" ]] && return 0
  mkdir -p -- "$(dirname -- "$dst")"
  backup "$dst"
  ln -s -- "$src" "$dst"
  say "$dst -> $src"
}

say "рисую графику (Pillow, nearest-neighbor)"
cd "$REPO"
python3 art/cursor.py assets/icons/BaphOS
python3 art/icons.py assets/icons/BaphOS          # после курсора: пишет общий index.theme
[[ -f art/sigil.py ]] && python3 art/sigil.py assets/sigil
[[ -f art/wallpapers.py ]] && python3 art/wallpapers.py assets/wallpapers
python3 art/fastfetch_logo.py fastfetch/logo.txt
command -v rsvg-convert >/dev/null && python3 art/ui_icons.py   # иконки интерфейса (Pixelarticons, MIT)
python3 art/frames.py                        # пиксельные рамки (9-slice)
python3 art/sounds.py                        # звуки (синтез): колокол, шёпот, вход...
# графика других тем (у темы в theme.json есть раздел "art") -> themes/<имя>/assets
for t in "$REPO"/themes/*/theme.json; do
  name="$(basename -- "$(dirname -- "$t")")"
  grep -q '"art"' "$t" || continue
  command -v rsvg-convert >/dev/null && python3 art/ui_icons.py "$name"
  [[ -f "art/ui_icons_$name.py" ]] && python3 "art/ui_icons_$name.py"     # свои иконки интерфейса темы
  [[ -f "art/icons_$name.py" ]] && python3 "art/icons_$name.py"           # своя тема значков и курсор
  python3 art/frames.py "$name"
  python3 art/emblem.py "$name"
  [[ -f "art/wallpapers_$name.py" ]] && python3 "art/wallpapers_$name.py"   # свои живые обои темы
  [[ -f "art/sounds_$name.py" ]] && python3 "art/sounds_$name.py"           # свои звуки темы
done

link assets/icons/BaphOS     "$H/.local/share/icons/BaphOS"
link fonts                   "$H/.local/share/fonts/BaphOS"     # Monocraft, Jacquard 24 (OFL)
link fontconfig/50-baphos-monocraft.conf "$H/.config/fontconfig/conf.d/50-baphos-monocraft.conf"   # Monocraft без сглаживания
command -v fc-cache >/dev/null && fc-cache -f "$H/.local/share/fonts" >/dev/null
mkdir -p -- "$H/.local/state/baphos"          # настройки оболочки (обои, сюжет)
link quickshell/baphos       "$H/.config/quickshell/baphos"
link bin/niri-window-switch   "$H/.local/bin/niri-window-switch"   # Mod+Tab: список окон
link bin/baphos-shot          "$H/.local/bin/baphos-shot"          # Mod+Shift+S: вырезать, сохранить, скопировать
link bin/baphos-save-monitors "$H/.local/bin/baphos-save-monitors" # Настройки → Экран → Сохранить
link bin/baphos-theme         "$H/.local/bin/baphos-theme"         # тема оформления: цвета kitty и fish (Настройки → Вид)
link kitty                   "$H/.config/kitty"                  # терминал по умолчанию
# тема оформления (Store: ~/.local/state/baphos/settings.json → theme; по умолчанию baphos)
THEME_NAME="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("theme") or "baphos")' "$H/.local/state/baphos/settings.json" 2>/dev/null || echo baphos)"
"$REPO/bin/baphos-theme" "$THEME_NAME" --no-restart || "$REPO/bin/baphos-theme" baphos --no-restart
# терминал по умолчанию для xdg-terminal-exec (Nautilus «Открыть в терминале» и т.п.)
printf 'kitty.desktop\n' >"$H/.config/xdg-terminals.list"
link foot/foot.ini            "$H/.config/foot/foot.ini"          # запасной терминал
link fastfetch               "$H/.config/fastfetch"
link fish/functions/fish_prompt.fish "$H/.config/fish/functions/fish_prompt.fish"
link fish/conf.d/baphos.fish "$H/.config/fish/conf.d/baphos.fish"
link fish/functions/ff.fish   "$H/.config/fish/functions/ff.fish"   # ff — fastfetch по команде
# приветствие CachyOS (fastfetch при каждом открытии терминала) — выключить; fastfetch только по ff
FISHCFG="$H/.config/fish/config.fish"
if [[ -f "$FISHCFG" ]] && ! grep -qF "BaphOS: без приветствия" "$FISHCFG"; then
  printf '\n# BaphOS: без приветствия — fastfetch по команде ff\nfunction fish_greeting\nend\n' >>"$FISHCFG"
  say "$FISHCFG: приветствие выключено (fastfetch — по команде ff)"
fi
link gtk/gtk.css              "$H/.config/gtk-3.0/gtk.css"
link gtk/gtk.css              "$H/.config/gtk-4.0/gtk.css"
link qt/BaphOS.conf           "$H/.config/qt6ct/colors/BaphOS.conf"
link gtk/settings-gtk3.ini     "$H/.config/gtk-3.0/settings.ini"
link gtk/settings-gtk4.ini     "$H/.config/gtk-4.0/settings.ini"
link kde/kdeglobals           "$H/.config/kdeglobals"              # Qt/KDE: тёмная схема, палитра, шрифт, иконки

# qt6ct: стиль Fusion + палитра BaphOS (файл с абсолютным путём — пишется здесь, не симлинк)
QT="$H/.config/qt6ct/qt6ct.conf"
if ! grep -qF "colors/BaphOS.conf" "$QT" 2>/dev/null; then
  backup "$QT"
  cat >"$QT" <<QTCONF
[Appearance]
color_scheme_path=$H/.config/qt6ct/colors/BaphOS.conf
custom_palette=true
icon_theme=BaphOS
standard_dialogs=default
style=Fusion

[Fonts]
fixed="Monocraft,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="Monocraft,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

[Interface]
activate_item_on_single_click=1
menus_have_icons=true
show_shortcuts_in_context_menus=true
QTCONF
  say "$QT: палитра BaphOS"
fi

# эффекты окон niri: ссылка fx.kdl (её переключает «Спокойный режим»); по умолчанию — вкл
[[ -e "$REPO/niri/fx.kdl" ]] || ln -s fx-on.kdl "$REPO/niri/fx.kdl"

# niri: свой config.kdl с include BaphOS; мониторы остаются в monitor.kdl
NIRI="$H/.config/niri/config.kdl"
WANT="include \"$REPO/niri/baphos.kdl\""
if ! grep -qxF -- "$WANT" "$NIRI" 2>/dev/null; then
  mkdir -p -- "$H/.config/niri"
  backup "$NIRI"
  [[ -e "$H/.config/niri/monitor.kdl" ]] || printf '// Мониторы: этот файл пишет nwg-displays.\n' >"$H/.config/niri/monitor.kdl"
  cat >"$NIRI" <<EOF
// Конфиг niri. BaphOS подключён первым, мониторы — вторыми.
// Свои настройки (клавиши, правила окон) пиши НИЖЕ — они перекроют BaphOS.
$WANT
include "monitor.kdl"
EOF
  say "$NIRI: подключён BaphOS"
fi
# клавиатура, тачпад и мышь: ~/.config/niri/input.kdl — пишут Настройки BaphOS; по умолчанию как раньше
INPUT="$H/.config/niri/input.kdl"
if [[ ! -e "$INPUT" ]]; then
  cat >"$INPUT" <<'KDL'
// BaphOS: клавиатура, тачпад, мышь. Этот файл пишут Настройки BaphOS (раздел «Клавиатура и мышь»).
input {
    keyboard {
        xkb {
            layout "us,ru"
            options "grp:alt_shift_toggle"
        }
    }
    touchpad {
        tap
        natural-scroll
    }
}
KDL
fi
grep -qxF 'include "input.kdl"' "$NIRI" || printf 'include "input.kdl"\n' >>"$NIRI"

niri validate -c "$NIRI" >/dev/null 2>&1 && say "niri validate: ok" || { say "niri validate: ОШИБКА"; niri validate -c "$NIRI"; exit 1; }

if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface cursor-theme BaphOS || true
  gsettings set org.gnome.desktop.interface cursor-size 16 || true
  gsettings set org.gnome.desktop.interface icon-theme BaphOS || true
  gsettings set org.gnome.desktop.default-applications.terminal exec kitty 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark || true
  # кнопки заголовка: на весь экран и закрыть («свернуть» в niri нет — сворачивает панель задач)
  gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:maximize,close' || true
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
  gsettings set org.gnome.desktop.interface accent-color red 2>/dev/null || true
  gsettings set org.gnome.desktop.interface font-name 'Monocraft 12' || true
  gsettings set org.gnome.desktop.interface document-font-name 'Monocraft 12' || true
  gsettings set org.gnome.desktop.interface monospace-font-name 'Monocraft 12' || true
fi

# ── системная часть (--system): экран входа SDDM и курсор для него ──
if [[ "${1:-}" == --system ]]; then
  say "экран входа SDDM: тема BaphOS"
  THEME_SRC="$("$REPO/sddm/build.sh")"
  sudo rm -rf -- /usr/share/sddm/themes/BaphOS
  sudo cp -r -- "$THEME_SRC" /usr/share/sddm/themes/BaphOS
  sudo rm -rf -- /usr/share/icons/BaphOS
  sudo cp -a -- "$REPO/assets/icons/BaphOS" /usr/share/icons/BaphOS
  sudo mkdir -p -- /etc/sddm.conf.d
  printf '[Theme]\nCurrent=BaphOS\nCursorTheme=BaphOS\nCursorSize=16\n' | sudo tee /etc/sddm.conf.d/baphos.conf >/dev/null
  say "SDDM: /etc/sddm.conf.d/baphos.conf (убрать — удалить этот файл)"
fi

say "готово. niri перечитает конфиг сам; оболочка: qs -c baphos (стартует с niri)"
