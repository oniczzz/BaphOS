// BaphOS: режимы тишины.
//   quiet — игровой режим (Mod+G) или окно во весь экран: сюжет молчит, нет углей, звуков и всплывашек.
//   calm  — «Спокойный режим» (Алтарь/Настройки): выключены сюжет, глитчи, угли, живые обои, мозаика
//           и эффекты окон niri (ссылка niri/fx.kdl -> fx-off.kdl), чтобы ничего не казалось багом.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

Singleton {
    readonly property bool fullscreen: ToplevelManager.activeToplevel?.fullscreen ?? false
    readonly property bool calm: !Store.data.effects
    readonly property bool quiet: calm || Store.data.gameMode || (Store.data.autoGameMode && fullscreen)

    // эффекты окон в niri: переключить ссылку niri/fx.kdl (niri перечитает конфиг сам).
    // У темы может быть свой файл: themes/<тема>/niri-fx-on.kdl (или -off); нет — общий niri/fx-on.kdl.
    function syncNiri() {
        Quickshell.execDetached(["sh", "-c",
            'r=$(dirname "$(readlink -f "$1")"); t="themes/$3/niri-fx-$2.kdl"; ' +
            'if [ -f "$r/$t" ]; then ln -sfn "../$t" "$r/niri/fx.kdl"; else ln -sfn "fx-$2.kdl" "$r/niri/fx.kdl"; fi',
            "sh", Quickshell.shellDir + "/assets", calm ? "off" : "on", Theme.id]);
    }
    onCalmChanged: syncNiri()
    property string themeId: Theme.id
    onThemeIdChanged: syncNiri()
}
