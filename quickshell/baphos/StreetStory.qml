// Лёгкий уличный сюжет темы (Westside: "streetStory" в theme.json, тексты — themes/<тема>/strings/story.json).
// Герой вернулся в родной район; на пейджер изредка пишут выдуманные друзья. Иногда это «задание» —
// реальное полезное действие (бэкап, обновления, перерыв, закрыть лишние окна). Проверить можно только
// «окна»: если за 30 минут открытых окон стало не больше target — на счёт (HUD) идёт награда.
// Сообщения идут через обычные уведомления (их показывает пейджер и хранит история) — не чаще, чем раз
// в intervalMin минут; молчит в игровом и спокойном режиме и при «Не беспокоить». Выключается в Настройках.
// Только рисует и пишет в ~/.local/state/baphos/street.json — ничего не делает за пользователя.
//   qs -c baphos ipc call street next   — следующее сообщение сейчас
//   qs -c baphos ipc call street test   — быстро прокрутить всю цепочку (по сообщению в 4 с)
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property var cfg: Theme.cfg.streetStory || null
    readonly property bool enabled: cfg !== null && Store.data.streetStory !== false
    readonly property bool active: enabled && !Mode.quiet && !Mode.calm && !Store.data.dnd
    readonly property int interval: cfg?.intervalMin ?? 45
    property var texts: ({ messages: [], done: [] })

    FileView {
        path: root.cfg ? Theme.themesDir + "/" + Theme.id + "/strings/story.json" : ""
        onLoaded: { try { root.texts = JSON.parse(text()); } catch (e) { console.warn("story.json:", e); } }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/baphos/street.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound && root.cfg) writeAdapter(); }
        JsonAdapter {
            id: st
            property bool introDone: false
            property int next: 0          // какое сообщение следующее
            property int minutes: 0       // минут с прошлого сообщения
        }
    }

    function page(from, text) {
        Quickshell.execDetached(["gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications", "--method", "org.freedesktop.Notifications.Notify",
            "Пейджер", "0", "", from, text, "[]", "{}", "9000"]);
    }

    // текущее задание с проверкой (только «окна»)
    property var task: null              // { target, until }
    function send() {
        const list = root.texts.messages || [];
        if (!list.length) return;
        if (!st.introDone && root.texts.intro) { page(root.texts.intro.from, root.texts.intro.text); st.introDone = true; st.minutes = 0; return; }
        const m = list[st.next % list.length];
        st.next = (st.next + 1) % list.length;
        st.minutes = 0;
        page(m.from, m.text);
        if (m.task === "windows") root.task = { target: m.target || 5, until: Date.now() + 30 * 60000, from: m.from };
    }
    function reward(from) {
        const amount = (Hud.rates.task || 150);
        Hud.earn("task", 1);
        const lines = root.texts.done || [];
        const line = lines.length ? lines[Math.floor(Math.random() * lines.length)] : "Держи $AMOUNT.";
        page(from, line.replace("AMOUNT", amount));
    }

    // раз в минуту: счётчик, проверка задания, новое сообщение по расписанию
    Timer {
        interval: 60000; repeat: true
        running: root.enabled
        onTriggered: {
            if (root.task) {
                if (Niri.windows.length <= root.task.target) { const f = root.task.from; root.task = null; root.reward(f); }
                else if (Date.now() > root.task.until) root.task = null;
            }
            if (!root.active) return;
            st.minutes++;
            // первое (знакомство) — через 5 минут после входа, дальше — по интервалу
            if (st.minutes >= (st.introDone ? root.interval : 5)) root.send();
        }
    }

    // тест: всё по очереди, быстро
    property int testLeft: 0
    Timer { id: testTimer; interval: 4000; repeat: true; running: root.testLeft > 0
        onTriggered: { root.send(); root.testLeft--; } }

    IpcHandler {
        target: "street"
        function next(): void { root.send() }
        function test(): void { root.testLeft = (root.texts.messages || []).length + 1 }
        function reset(): void { st.introDone = false; st.next = 0; st.minutes = 0; root.task = null }
    }
}
