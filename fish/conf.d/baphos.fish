# BaphOS: цвета подсветки fish — из текущей темы (~/.local/state/baphos/theme — симлинк, его ставит baphos-theme).
# Приветствие (fastfetch) выключено — fastfetch по команде ff.
set -l __baphos_theme ~/.local/state/baphos/theme/fish.fish
test -f $__baphos_theme; and source $__baphos_theme
