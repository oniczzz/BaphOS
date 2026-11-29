#!/usr/bin/env bash
# Westside: собирает графику и подключает райс к niri.
#   ./install.sh            пользовательская часть
#   ./install.sh --system   плюс экран входа SDDM и курсор для него (через sudo)
# Что делает (только в ~/.config и ~/.local/share):
#   ~/.config/niri/config.kdl      — короткий файл: include оболочки + include "monitor.kdl" (твои мониторы)
#   ~/.config/quickshell/baphos    — симлинк на оболочку из репозитория
#   ~/.local/share/icons/Westside  — симлинк на тему значков и курсор (ставит bin/baphos-theme)
#   foot, fastfetch, fish (prompt и цвета) — симлинки на файлы репозитория
# Чужой файл на месте не удаляется: он переименовывается в <имя>.bak.<дата>.
set -euo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
H="${HOME:?HOME не задан}"
STAMP="$(date +%Y%m%d-%H%M%S)"

say() { printf '\033[1;33m[Westside]\033[0m %s\n' "$*"; }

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

unlink_stale() { # unlink_stale <путь>: убрать наш старый симлинк (он указывает в репозиторий)
  local p="$1"
  if [[ -L "$p" && "$(readlink -- "$p")" == "$REPO"/* ]]; then rm -- "$p"; say "убран старый $p"; fi
}

say "рисую графику (Pillow, nearest-neighbor)"
cd "$REPO"
python3 art/fastfetch_logo.py fastfetch/logo.txt
# графика тем (у темы в theme.json есть раздел "art") -> themes/<имя>/assets
for t in "$REPO"/themes/*/theme.json; do
  name="$(basename -- "$(dirname -- "$t")")"
  grep -q '"art"' "$t" || continue
  [[ -f "art/ui_icons_$name.py" ]] && python3 "art/ui_icons_$name.py"     # свои иконки интерфейса темы
  [[ -f "art/icons_$name.py" ]] && python3 "art/icons_$name.py"           # своя тема значков и курсор
  python3 art/frames.py "$name"
  python3 art/emblem.py "$name"
  [[ -f "art/wallpapers_$name.py" ]] && python3 "art/wallpapers_$name.py"   # свои живые обои темы
  [[ -f "art/sounds_$name.py" ]] && python3 "art/sounds_$name.py"           # свои звуки темы
done

# остатки прежней темы BaphOS (если стояла): значки, шрифты, правило fontconfig, палитра qt6ct
unlink_stale "$H/.local/share/icons/BaphOS"
unlink_stale "$H/.local/share/fonts/BaphOS"
unlink_stale "$H/.config/fontconfig/conf.d/50-baphos-monocraft.conf"
unlink_stale "$H/.config/qt6ct/colors/BaphOS.conf"
link fonts                   "$H/.local/share/fonts/Westside"   # PT Mono, Oswald, Rubik Spray Paint (OFL)
command -v fc-cache >/dev/null && fc-cache -f "$H/.local/share/fonts" >/dev/null
mkdir -p -- "$H/.local/state/baphos"          # настройки оболочки (обои, сюжет)
link quickshell/baphos       "$H/.config/quickshell/baphos"
link bin/niri-window-switch   "$H/.local/bin/niri-window-switch"   # Mod+Tab: список окон
link bin/baphos-shot          "$H/.local/bin/baphos-shot"          # Mod+Shift+S: вырезать, сохранить, скопировать
link bin/baphos-save-monitors "$H/.local/bin/baphos-save-monitors" # Настройки → Экран → Сохранить
link bin/baphos-theme         "$H/.local/bin/baphos-theme"         # тема оформления: терминал, значки, курсор (Настройки → Вид)
link kitty                   "$H/.config/kitty"                  # терминал по умолчанию
# тема оформления (Store: ~/.local/state/baphos/settings.json → theme; по умолчанию westside)
THEME_NAME="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("theme") or "westside")' "$H/.local/state/baphos/settings.json" 2>/dev/null || echo westside)"
[[ -f "$REPO/themes/$THEME_NAME/theme.json" ]] || THEME_NAME=westside
"$REPO/bin/baphos-theme" "$THEME_NAME" --no-restart
# терминал по умолчанию для xdg-terminal-exec (Nautilus «Открыть в терминале» и т.п.)
printf 'kitty.desktop\n' >"$H/.config/xdg-terminals.list"
link foot/foot.ini            "$H/.config/foot/foot.ini"          # запасной терминал
link fastfetch               "$H/.config/fastfetch"
link fish/functions/fish_prompt.fish "$H/.config/fish/functions/fish_prompt.fish"
link fish/conf.d/baphos.fish "$H/.config/fish/conf.d/baphos.fish"
link fish/functions/ff.fish   "$H/.config/fish/functions/ff.fish"   # ff — fastfetch по команде
# приветствие CachyOS (fastfetch при каждом открытии терминала) — выключить; fastfetch только по ff
FISHCFG="$H/.config/fish/config.fish"
[[ -f "$FISHCFG" ]] && sed -i 's/^# BaphOS: без приветствия/# Westside: без приветствия/' "$FISHCFG"
if [[ -f "$FISHCFG" ]] && ! grep -qF "Westside: без приветствия" "$FISHCFG"; then
  printf '\n# Westside: без приветствия — fastfetch по команде ff\nfunction fish_greeting\nend\n' >>"$FISHCFG"
  say "$FISHCFG: приветствие выключено (fastfetch — по команде ff)"
fi
link gtk/gtk.css              "$H/.config/gtk-3.0/gtk.css"
link gtk/gtk.css              "$H/.config/gtk-4.0/gtk.css"
link qt/Westside.conf         "$H/.config/qt6ct/colors/Westside.conf"
link gtk/settings-gtk3.ini     "$H/.config/gtk-3.0/settings.ini"
link gtk/settings-gtk4.ini     "$H/.config/gtk-4.0/settings.ini"
link kde/kdeglobals           "$H/.config/kdeglobals"              # Qt/KDE: тёмная схема, палитра, шрифт, иконки

# qt6ct: стиль Fusion + палитра Westside (файл с абсолютным путём — пишется здесь, не симлинк)
QT="$H/.config/qt6ct/qt6ct.conf"
if ! grep -qF "colors/Westside.conf" "$QT" 2>/dev/null; then
  backup "$QT"
  cat >"$QT" <<QTCONF
[Appearance]
color_scheme_path=$H/.config/qt6ct/colors/Westside.conf
custom_palette=true
icon_theme=Westside
standard_dialogs=default
style=Fusion

[Fonts]
fixed="PT Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="PT Mono,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

[Interface]
activate_item_on_single_click=1
menus_have_icons=true
show_shortcuts_in_context_menus=true
QTCONF
  say "$QT: палитра Westside"
fi

# эффекты окон niri: ссылка fx.kdl (её переключает «Спокойный режим»); по умолчанию — вкл
[[ -e "$REPO/niri/fx.kdl" ]] || ln -s fx-on.kdl "$REPO/niri/fx.kdl"

# niri: свой config.kdl с include оболочки; мониторы остаются в monitor.kdl
NIRI="$H/.config/niri/config.kdl"
WANT="include \"$REPO/niri/baphos.kdl\""
if ! grep -qxF -- "$WANT" "$NIRI" 2>/dev/null; then
  mkdir -p -- "$H/.config/niri"
  backup "$NIRI"
  [[ -e "$H/.config/niri/monitor.kdl" ]] || printf '// Мониторы: этот файл пишет nwg-displays.\n' >"$H/.config/niri/monitor.kdl"
  cat >"$NIRI" <<EOF
// Конфиг niri. Оболочка подключена первой, мониторы — вторыми.
// Свои настройки (клавиши, правила окон) пиши НИЖЕ — они перекроют настройки оболочки.
$WANT
include "monitor.kdl"
EOF
  say "$NIRI: подключена оболочка"
fi
# старые комментарии про BaphOS в config.kdl и input.kdl
sed -i 's|^// Конфиг niri. BaphOS подключён первым, мониторы — вторыми.|// Конфиг niri. Оболочка подключена первой, мониторы — вторыми.|; s|они перекроют BaphOS.|они перекроют настройки оболочки.|' "$NIRI"
[[ -f "$H/.config/niri/input.kdl" ]] && sed -i '1s|^// BaphOS: клавиатура, тачпад, мышь. Этот файл пишут Настройки BaphOS|// Клавиатура, тачпад, мышь. Этот файл пишут Настройки оболочки|' "$H/.config/niri/input.kdl"
# клавиатура, тачпад и мышь: ~/.config/niri/input.kdl — пишут Настройки оболочки; по умолчанию как раньше
INPUT="$H/.config/niri/input.kdl"
if [[ ! -e "$INPUT" ]]; then
  cat >"$INPUT" <<'KDL'
// Клавиатура, тачпад, мышь. Этот файл пишут Настройки оболочки (раздел «Клавиатура и мышь»).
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
  gsettings set org.gnome.desktop.interface cursor-size 16 || true      # тема значков и курсора — bin/baphos-theme
  gsettings set org.gnome.desktop.default-applications.terminal exec kitty 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark || true
  # кнопки заголовка: на весь экран и закрыть («свернуть» в niri нет — сворачивает панель задач)
  gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:maximize,close' || true
  gsettings set org.gnome.desktop.interface color-scheme prefer-dark || true
  gsettings set org.gnome.desktop.interface accent-color orange 2>/dev/null || true
  gsettings set org.gnome.desktop.interface font-name 'PT Mono 11' || true
  gsettings set org.gnome.desktop.interface document-font-name 'PT Mono 11' || true
  gsettings set org.gnome.desktop.interface monospace-font-name 'PT Mono 11' || true
fi

# ── системная часть (--system): экран входа SDDM и курсор для него ──
if [[ "${1:-}" == --system ]]; then
  say "экран входа SDDM: тема Westside"
  THEME_SRC="$("$REPO/sddm/build.sh")"
  # прежняя тема BaphOS, если стояла
  sudo rm -rf -- /usr/share/sddm/themes/BaphOS /usr/share/icons/BaphOS
  sudo rm -f -- /etc/sddm.conf.d/baphos.conf
  sudo rm -rf -- /usr/share/sddm/themes/Westside
  sudo cp -r -- "$THEME_SRC" /usr/share/sddm/themes/Westside
  sudo rm -rf -- /usr/share/icons/Westside
  sudo cp -aL -- "$REPO/themes/westside/icons/Westside" /usr/share/icons/Westside
  sudo mkdir -p -- /etc/sddm.conf.d
  printf '[Theme]\nCurrent=Westside\nCursorTheme=Westside\nCursorSize=16\n' | sudo tee /etc/sddm.conf.d/westside.conf >/dev/null
  say "SDDM: /etc/sddm.conf.d/westside.conf (убрать — удалить этот файл)"
fi

say "готово. niri перечитает конфиг сам; оболочка: qs -c baphos (стартует с niri)"
