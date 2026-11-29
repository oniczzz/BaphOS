// BaphOS: сервер уведомлений. Всплывают как диалог из пиксельной RPG — внизу по центру, над панелью:
//   слева портрет (иконка приложения), сверху табличка с именем, текст печатается по букве с блипом,
//   в конце мигает ▼. Уведомления идут очередью, по одному; справа снизу — сколько ещё ждут.
//   Клик: пока печатает — допечатать сразу; потом — действие по умолчанию и следующее.
//   Правый клик — убрать это. Critical не уходят сами.
// Вид по теме: style("notify") = rpg (диалог) или pager (пейджер в углу: вибрирует, бегущая строка на LCD).
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
    id: root
    property var screen: Quickshell.screens[0]
    property var queue: []
    readonly property var cur: queue.length ? queue[0] : null

    function remove(n) { queue = queue.filter(p => p !== n); }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            Inbox.add(n.appName, n.summary, n.body);
            if ((Store.data.dnd || Mode.quiet) && n.urgency !== NotificationUrgency.Critical) return;   // «Не беспокоить» / игра
            n.tracked = true;
            n.closed.connect(() => root.remove(n));
            root.queue = root.queue.concat([n]).slice(-6);
        }
    }

    PanelWindow {
        id: win
        screen: root.screen
        visible: root.cur !== null
        readonly property bool pager: Theme.style("notify", "rpg") === "pager"
        anchors { bottom: true; right: win.pager }
        margins { bottom: Theme.barHeight + 14; right: win.pager ? 24 : 0 }
        implicitWidth: win.pager ? 480 : Math.min(860, (root.screen?.width ?? 1366) - 120)
        implicitHeight: win.pager ? 150 : 168
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "baphos-notifications"

        // ── печать ──
        readonly property string summary: root.cur ? (root.cur.summary || "") : ""
        readonly property string body: root.cur ? (root.cur.body || "").replace(/\s+/g, " ").trim() : ""
        readonly property int total: summary.length + body.length
        property int typed: 0
        readonly property bool done: typed >= total
        readonly property bool critical: root.cur ? root.cur.urgency === NotificationUrgency.Critical : false
        property real pop: 0

        Connections {
            target: root
            function onCurChanged() {
                win.typed = 0;
                if (root.cur) {
                    Sfx.play("bell", 150, 0.35);
                    win.pop = 0; popAnim.restart();
                    typer.restart();
                }
            }
        }
        NumberAnimation { id: popAnim; target: win; property: "pop"; from: 0; to: 1; duration: 160; easing.type: Easing.OutBack }
        Timer {
            id: typer
            interval: 26; repeat: true
            running: root.cur !== null && !win.done
            onTriggered: {
                // в спокойном режиме и без анимаций — сразу целиком
                if (!Store.data.animations || Mode.calm || win.pager) { win.typed = win.total; return; }
                win.typed = Math.min(win.total, win.typed + 1);
                const all = win.summary + win.body;
                const ch = all.charAt(win.typed - 1);
                if (ch.trim() && win.typed % 2 === 0) Sfx.play("talk", 50, 0.4);
            }
        }
        // дочитано — подождать и показать следующее
        Timer {
            running: root.cur !== null && win.done && !win.critical && !area.containsMouse && !pagerHover.hovered
            interval: root.cur && root.cur.expireTimeout > 0 ? root.cur.expireTimeout
                    : win.pager ? Math.max(6000, 2 * marquee.cycleMs) : 3500 + win.total * 25
            onTriggered: if (root.cur) root.cur.expire()
        }
        property int blink: 0
        Timer { interval: 400; repeat: true; running: win.visible && win.done; onTriggered: win.blink++ }

        // ── пейджер ──
        property real shake: 0
        SequentialAnimation {
            id: buzz
            loops: 4
            NumberAnimation { target: win; property: "shake"; to: 4; duration: 35 }
            NumberAnimation { target: win; property: "shake"; to: -4; duration: 70 }
            NumberAnimation { target: win; property: "shake"; to: 0; duration: 35 }
        }
        Connections {
            target: root
            function onCurChanged() { if (root.cur && win.pager && Store.data.animations && !Mode.calm) buzz.restart(); }
        }
        Item {
            id: pagerBox
            visible: win.pager
            width: parent.width; height: parent.height
            x: win.shake
            y: (1 - win.pop) * 30
            opacity: Math.min(1, win.pop * 2)
            // корпус: тёмный пластик, фаска сверху, клипса справа
            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Theme.coal
                border.width: 3; border.color: Theme.bevelLo
                Rectangle { x: 14; y: 4; width: parent.width - 28; height: 3; radius: 2; color: Theme.bevelHiIn }
            }
            Rectangle { x: parent.width - 18; y: 30; width: 12; height: parent.height - 60; radius: 4; color: Theme.bevelLo }
            // LCD
            Rectangle {
                id: lcdBox
                x: 18; y: 18; width: parent.width - 120; height: parent.height - 36
                color: Theme.lcdBg
                border.width: 3; border.color: win.critical ? Theme.alarm : Theme.bevelLo
                Text {
                    x: 10; y: 6
                    text: (root.cur?.appName || "???").toUpperCase()
                    color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true
                }
                Text {
                    id: pagerTime
                    anchors.right: parent.right; anchors.rightMargin: 10; y: 6
                    color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true
                }
                Rectangle { x: 6; y: 26; width: parent.width - 12; height: 2; color: Theme.lcdInk }
                // бегущая строка
                Item {
                    id: marquee
                    x: 8; y: 34; width: parent.width - 16; height: 30
                    clip: true
                    readonly property string line: win.summary + (win.body ? "  —  " + win.body : "")
                    readonly property int cycleMs: Math.round((width + run.implicitWidth) / 110 * 1000)
                    Text {
                        id: run
                        text: marquee.line
                        color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 22; font.bold: true
                        x: marquee.width
                        NumberAnimation on x {
                            id: runAnim
                            running: win.pager && root.cur !== null && Store.data.animations && !Mode.calm
                            from: marquee.width; to: -run.implicitWidth
                            duration: Math.max(1000, marquee.cycleMs)
                            loops: Animation.Infinite
                        }
                    }
                }
                Text {
                    x: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                    text: (root.queue.length > 1 ? "ЕЩЁ " + (root.queue.length - 1) + " · " : "") + (win.critical ? "СРОЧНО" : "ОК — ОТКРЫТЬ")
                    color: Theme.lcdDim; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true
                }
            }
            // кнопки справа
            Column {
                x: parent.width - 92; anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Repeater {
                    model: ["▲", "OK", "▼"]
                    Rectangle {
                        required property string modelData
                        width: 58; height: 28; radius: 8
                        color: Theme.face; border.width: 2; border.color: Theme.bevelLo
                        Text { anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.bold: true }
                    }
                }
            }
            Timer { interval: 1000; repeat: true; running: pagerBox.visible && win.visible; triggeredOnStart: true
                onTriggered: pagerTime.text = Qt.formatDateTime(new Date(), "HH:mm") }
            // без анимаций — строка стоит у левого края
            Binding { target: run; property: "x"; value: 0; when: !runAnim.running }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onContainsMouseChanged: pagerHover.hovered = containsMouse
                onClicked: mouse => {
                    const n = root.cur;
                    if (!n) return;
                    if (mouse.button === Qt.RightButton) { n.dismiss(); return; }
                    const def = n.actions.find(a => a.identifier === "default");
                    if (def) def.invoke();
                    n.dismiss();
                }
            }
            QtObject { id: pagerHover; property bool hovered: false }
        }

        Item {
            id: box
            visible: !win.pager
            width: parent.width; height: parent.height
            y: (1 - win.pop) * 30
            opacity: Math.min(1, win.pop * 2)

            // рамка диалога: кость снаружи, алая жилка внутри
            Rectangle {
                id: frame
                anchors { fill: parent; topMargin: 18 }
                color: Theme.bg
                border.width: 4; border.color: win.critical ? Theme.scarlet : Theme.text
                Rectangle {
                    anchors { fill: parent; margins: 8 }
                    color: "transparent"
                    border.width: 2; border.color: Theme.blood
                }
            }

            // портрет
            Rectangle {
                id: portrait
                x: 20; y: 36
                width: 112; height: 112
                color: Theme.coal
                border.width: 2; border.color: Theme.crimson
                Image {
                    anchors.centerIn: parent
                    width: 96; height: 96
                    smooth: false; mipmap: false
                    sourceSize: Qt.size(48, 48)          // маленькая иконка, растянутая крупными пикселями
                    source: !root.cur ? "" : (root.cur.image || (root.cur.appIcon ? Quickshell.iconPath(root.cur.appIcon, true) : "")
                            || Quickshell.iconPath((root.cur.appName || "").toLowerCase(), true) || Theme.asset("sigil/sigil-64.png"))
                }
            }

            // табличка с именем
            Rectangle {
                x: 150; y: 0
                width: nameText.implicitWidth + 28; height: 36
                color: Theme.bg
                border.width: 4; border.color: win.critical ? Theme.scarlet : Theme.text
                Text {
                    id: nameText
                    anchors.centerIn: parent
                    text: (root.cur?.appName || "Неизвестный").toUpperCase()
                    color: Theme.scarlet
                    font.family: Theme.font; font.pixelSize: 16; font.bold: true
                    renderType: Text.NativeRendering
                }
            }

            // текст
            Column {
                x: 152; y: 46
                width: parent.width - 152 - 30
                spacing: 6
                Text {
                    width: parent.width
                    text: "* " + win.summary.slice(0, win.typed)
                    color: win.critical ? Theme.scarlet : Theme.text
                    font.family: Theme.font; font.pixelSize: 24; font.bold: true
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
                Text {
                    width: parent.width
                    text: win.body.slice(0, Math.max(0, win.typed - win.summary.length))
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 16
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }
            }

            // ▼ и очередь
            Text {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 22; bottomMargin: 14 }
                text: (root.queue.length > 1 ? "ещё " + (root.queue.length - 1) + "  " : "") + (win.blink % 2 ? " " : "▼")
                visible: win.done
                color: Theme.scarlet
                font.family: Theme.font; font.pixelSize: 16
                renderType: Text.NativeRendering
            }

            MouseArea {
                id: area
                anchors.fill: frame
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    const n = root.cur;
                    if (!n) return;
                    if (mouse.button === Qt.RightButton) { n.dismiss(); return; }
                    if (!win.done) { win.typed = win.total; return; }
                    const def = n.actions.find(a => a.identifier === "default");
                    if (def) def.invoke();
                    n.dismiss();
                }
            }
        }
    }
}
