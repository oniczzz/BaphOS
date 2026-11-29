// Баннер на весь экран — крупная надпись (стиль mission) или тёмная полоса с наплывающей надписью (souls);
// наплывает, удар. Рисует BannerOverlay (по одному на экран).
//   Banner.show(текст, цвет)             — просто показать
//   Banner.leave("logout"|"reboot"|"poweroff") — показать и потом выполнить
// Вид — по теме: style("banner") = souls (полоса) или mission (крупная надпись с обводкой, без полосы).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property string text: ""
    property string sub: ""              // строка под надписью (mission: «заработано за сессию»)
    property color color: Theme.scarlet
    property int seq: 0                 // растёт с каждым показом — оверлеи перезапускают анимацию
    property var after: null
    readonly property int duration: 2600

    function enabled() { return Store.data.banners !== false; }
    function show(t, c) {
        if (!enabled()) return;
        root.text = t; root.color = c || Theme.scarlet;
        root.sub = Theme.cfg.hud && Theme.style("banner", "mission") === "mission" ? "ЗАРАБОТАНО: $" + Hud.session : "";
        root.seq++;
        Sfx.play("slam", 300, 0.7);
    }
    readonly property var leaving: ({
        logout:   [Theme.s("bannerLogout", "ДО ВСТРЕЧИ"), ["niri", "msg", "action", "quit", "--skip-confirmation"]],
        reboot:   [Theme.s("bannerReboot", "ПЕРЕЗАГРУЗКА"), ["systemctl", "reboot"]],
        poweroff: [Theme.s("bannerPoweroff", "ВЫКЛЮЧЕНИЕ"), ["systemctl", "poweroff"]],
    })
    function leave(kind) {
        const l = leaving[kind];
        if (!l) return;
        if (!enabled()) { Quickshell.execDetached(l[1]); return; }
        show(l[0], Theme.crimson);
        root.after = l[1];
        go.restart();
    }
    Timer { id: go; interval: 1900; onTriggered: { if (root.after) Quickshell.execDetached(root.after); root.after = null; } }
}
