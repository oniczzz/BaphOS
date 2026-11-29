// HUD темы (включается разделом "hud" в theme.json, у Westside): деньги, звёзды розыска, полоски.
// Деньги копятся в ~/.local/state/baphos/hud.json:
//   +rates.minute за каждую минуту работы, +rates.window за закрытое окно, +rates.commit за git-коммит
//   в папках hud.repos (по умолчанию ~/projects/*). session — сколько заработано с запуска оболочки
//   (его показывает баннер «МИССИЯ ВЫПОЛНЕНА»).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property var cfg: Theme.cfg.hud || null
    readonly property bool enabled: cfg !== null
    readonly property var rates: Object.assign({ minute: 1, window: 25, commit: 100 }, cfg?.rates || {})
    readonly property var starAt: cfg?.stars || [0.15, 0.35, 0.55, 0.75, 0.9]
    readonly property alias data: adapter
    property int session: 0

    // звёзды розыска по нагрузке CPU (0..5)
    function starsFor(load) { let n = 0; for (const t of root.starAt) if (load >= t) n++; return n; }
    readonly property int stars: starsFor(SysInfo.cpu)

    // сколько окон закрылось между двумя списками id (чистая функция — проверяется отдельно)
    function closedCount(prev, now) {
        if (!prev) return 0;
        const s = new Set(now);
        let n = 0;
        for (const id of prev) if (!s.has(id)) n++;
        return n;
    }
    function earn(kind, n) {
        const add = (root.rates[kind] || 0) * n;
        if (add <= 0) return;
        adapter.money += add;
        root.session += add;
        if (kind === "minute") adapter.minutes += n;
        else if (kind === "window") adapter.windows += n;
        else if (kind === "commit") adapter.commits += n;
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/baphos/hud.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }
        JsonAdapter {
            id: adapter
            property int money: 0
            property int minutes: 0
            property int windows: 0
            property int commits: 0
            property real lastCommitCheck: 0     // unix-время последней проверки коммитов
        }
    }

    // минуты
    Timer { interval: 60000; repeat: true; running: root.enabled; onTriggered: root.earn("minute", 1) }

    // закрытые окна
    property var prevIds: null
    Connections {
        target: Niri
        enabled: root.enabled
        function onWindowsChanged() {
            const ids = Niri.windows.map(w => w.id);
            root.earn("window", root.closedCount(root.prevIds, ids));
            root.prevIds = ids;
        }
    }

    // коммиты: раз в 10 минут посчитать новые с прошлой проверки
    Process {
        id: commitCheck
        property real since: 0
        command: ["sh", "-c",
            'since="$1"; shift; for d in "$@"; do for g in $d/*/.git; do [ -d "$g" ] && git -C "${g%/.git}" log --all --since="@$since" --oneline 2>/dev/null; done; done | wc -l',
            "sh", String(Math.floor(commitCheck.since))].concat((root.cfg?.repos || ["~/projects"]).map(p => p.replace(/^~/, Quickshell.env("HOME"))))
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(text.trim()) || 0;
                if (commitCheck.since > 0) root.earn("commit", n);
            }
        }
    }
    Timer {
        interval: 600000; repeat: true; triggeredOnStart: true
        running: root.enabled
        onTriggered: {
            const now = Date.now() / 1000;
            // первая проверка после установки — только запомнить время (старые коммиты не считаются)
            commitCheck.since = adapter.lastCommitCheck;
            adapter.lastCommitCheck = now;
            if (commitCheck.since > 0) commitCheck.running = true;
        }
    }
}
