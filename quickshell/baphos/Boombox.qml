// «Бумбокс» — центр управления (Win+N, клик по часам).
// Вырастает над панелью справа. Те же функции, что у центра управления, но в виде магнитолы:
//   ручка громкости (крутить колесом/тянуть, клик — без звука), ручка микрофона;
//   эквалайзер = яркость (клик/перетаскивание по полосам); клавиши кассетника = переключатели
//   (Wi-Fi, BT, Не беспокоить, Ночной свет, Живые обои, Звуки, Игровой и Спокойный режим);
//   кассета в деке — текущий трек (MPRIS), катушки крутятся, пока играет; ⏮ ⏯ ⏭ под декой;
//   LCD снизу: «Трек» / «Календарь» / «Сообщения» (история уведомлений); сверху на ручке — замок,
//   скриншот, выход / перезагрузка / выключение (двойное нажатие).
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris

PanelWindow {
    id: bb
    property bool open: false
    signal closeRequested()
    signal lockRequested()

    property bool shown: false
    property real t: 0

    visible: true
    mask: Region { item: bb.shown ? catcher : nothing }
    Item { id: nothing; width: 0; height: 0 }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "baphos-altar"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property bool animated: Store.data.animations && !Mode.calm
    onOpenChanged: {
        if (open) {
            shown = true;
            readBrightness.running = true;
            readWifi.running = true;
            month = new Date();
            if (animated) { t = 0; showAnim.restart(); } else t = 1;
        } else {
            if (animated) hideAnim.restart(); else { t = 0; shown = false; }
        }
    }
    NumberAnimation { id: showAnim; target: bb; property: "t"; from: 0; to: 1; duration: 260; easing.type: Easing.OutBack }
    NumberAnimation { id: hideAnim; target: bb; property: "t"; to: 0; duration: 160; easing.type: Easing.InCubic; onFinished: bb.shown = false }

    // ── данные (как у центра управления) ──
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var source: Pipewire.defaultAudioSource?.audio ?? null

    property real brightness: 0
    Process {
        id: readBrightness
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: { const f = text.trim().split(","); if (f.length >= 5) bb.brightness = Number(f[2]) / Number(f[4]); }
        }
    }
    function setBrightness(v) {
        brightness = Math.max(0.01, Math.min(1, v));
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, Math.round(brightness * 100)) + "%"]);
    }
    property bool wifi: false
    Process {
        id: readWifi
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector { onStreamFinished: bb.wifi = text.trim() === "enabled" }
    }
    function toggleWifi() { wifi = !wifi; Quickshell.execDetached(["nmcli", "radio", "wifi", wifi ? "on" : "off"]); }
    readonly property var bt: Bluetooth.defaultAdapter
    Timer { id: shotDelay; interval: 350; onTriggered: Shot.begin() }

    readonly property var player: {
        const ps = Mpris.players.values;
        const named = ps.filter(p => p.trackTitle);
        return named.find(p => p.isPlaying) || named[0] || null;
    }
    readonly property bool playing: player?.isPlaying ?? false

    // календарь
    property date month: new Date()
    readonly property var monthNames: ["январь", "февраль", "март", "апрель", "май", "июнь", "июль", "август", "сентябрь", "октябрь", "ноябрь", "декабрь"]
    readonly property var cells: {
        const y = month.getFullYear(), m = month.getMonth();
        const first = (new Date(y, m, 1).getDay() + 6) % 7;
        const days = new Date(y, m + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < 42; i++) { const d = i - first + 1; out.push(d >= 1 && d <= days ? d : 0); }
        return out;
    }
    readonly property bool thisMonth: { const n = new Date(); return n.getMonth() === month.getMonth() && n.getFullYear() === month.getFullYear(); }
    property string lcdTab: "track"          // track | cal | inbox

    // анимация: катушки и динамики — 8 кадров в секунду
    property int tick: 0
    Timer { interval: 125; repeat: true; running: bb.shown && bb.animated; onTriggered: bb.tick++ }

    MouseArea { id: catcher; anchors.fill: parent; enabled: bb.shown; onClicked: bb.closeRequested() }
    Item { focus: bb.open; Keys.onEscapePressed: bb.closeRequested() }

    // ── сама магнитола ──
    Item {
        id: box
        visible: bb.shown
        width: 640; height: 600
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 12; bottomMargin: Theme.barHeight + 8 }
        transformOrigin: Item.BottomRight
        scale: 0.85 + 0.15 * bb.t
        opacity: Math.min(1, bb.t * 2)
        MouseArea { anchors.fill: parent }

        // ручка для переноски + кнопки питания на ней
        Rectangle { x: 90; y: 0; width: 460; height: 52; radius: 22; color: "transparent"; border.width: 12; border.color: Theme.bevelLo }
        Rectangle { x: 96; y: 6; width: 448; height: 40; radius: 18; color: "transparent"; border.width: 4; border.color: Theme.bevelHiIn }
        Row {
            x: 190; y: 6; spacing: 8
            Repeater {
                model: [["lock", null, "замок"], ["camera", "shot", "снимок"], ["logout", "logout", "выход"], ["reload", "reboot", "заново"], ["power", "poweroff", "отбой"]]
                Rectangle {
                    id: pw
                    required property var modelData
                    property bool armed: false
                    width: 44; height: 30; radius: 6
                    color: armed ? Theme.alarm : Theme.face
                    border.width: 2; border.color: Theme.bevelLo
                    Image { anchors.centerIn: parent; width: 24; height: 24; smooth: false
                        source: Theme.icon(pw.modelData[0], pw.armed || pwMa.containsMouse ? "scarlet" : "bone") }
                    MouseArea {
                        id: pwMa; anchors.fill: parent; hoverEnabled: true
                        onClicked: {
                            const a = pw.modelData[1];
                            if (!a) { bb.closeRequested(); bb.lockRequested(); return; }
                            if (a === "shot") { bb.closeRequested(); shotDelay.start(); return; }
                            if (pw.armed) { bb.closeRequested(); Banner.leave(a); } else { pw.armed = true; pwDisarm.restart(); }
                        }
                    }
                    Timer { id: pwDisarm; interval: 3000; onTriggered: pw.armed = false }
                }
            }
        }

        // корпус: плоские грани
        Shape {
            y: 40
            antialiasing: false
            ShapePath { fillColor: Theme.coal; strokeColor: Theme.bevelLo; strokeWidth: 4
                startX: 20; startY: 0
                PathLine { x: 620; y: 0 }
                PathLine { x: 640; y: 24 }
                PathLine { x: 640; y: 540 }
                PathLine { x: 620; y: 560 }
                PathLine { x: 20; y: 560 }
                PathLine { x: 0; y: 540 }
                PathLine { x: 0; y: 24 }
                PathLine { x: 20; y: 0 } }
            ShapePath { fillColor: Theme.faceHover; strokeColor: "transparent"
                startX: 22; startY: 6
                PathLine { x: 618; y: 6 }
                PathLine { x: 610; y: 18 }
                PathLine { x: 30; y: 18 }
                PathLine { x: 22; y: 6 } }
        }
        // фирменная надпись
        Text { x: 34; y: 62; text: Theme.title.toUpperCase() + " · STEREO"; color: Theme.scarlet
            font.family: Theme.fontGothic; font.weight: Font.Bold; font.pixelSize: 22 }

        // ── динамики ──
        Repeater {
            model: [24, 456]
            Item {
                required property int modelData
                x: modelData; y: 100; width: 160; height: 160
                readonly property real pump: bb.playing && bb.animated ? [0, 3, 6, 2, 5, 1, 4, 2][(bb.tick + modelData) % 8] : 0
                Rectangle { anchors.centerIn: parent; width: 156; height: 156; radius: 78; color: Theme.bevelLo; border.width: 3; border.color: Theme.bevelHiIn }
                Rectangle { anchors.centerIn: parent; width: 128 + parent.pump; height: width; radius: width / 2; color: Theme.bgAlt; border.width: 3; border.color: Theme.dried }
                Rectangle { anchors.centerIn: parent; width: 84 + parent.pump; height: width; radius: width / 2; color: Theme.coal; border.width: 2; border.color: Theme.bevelHiIn }
                Rectangle { anchors.centerIn: parent; width: 34 + parent.pump / 2; height: width; radius: width / 2; color: Theme.dim }
                // решётка
                Repeater { model: 7; Rectangle { required property int index; x: 10; y: 20 + index * 20; width: 140; height: 2; color: Theme.bevelLo; opacity: 0.5 } }
            }
        }

        // ── ручки: громкость и микрофон ──
        Repeater {
            model: [["vol", 206, "ГРОМК."], ["mic", 334, "МИКР."]]
            Item {
                id: knob
                required property var modelData
                readonly property var dev: modelData[0] === "vol" ? bb.sink : bb.source
                readonly property real v: dev ? Math.min(1, dev.volume) : 0
                readonly property bool muted: dev?.muted ?? true
                x: modelData[1]; y: 84; width: 100; height: 110
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 0; width: 80; height: 80; radius: 40
                    color: Theme.face; border.width: 3; border.color: Theme.bevelLo
                    Rectangle { anchors.centerIn: parent; width: 60; height: 60; radius: 30; color: Theme.faceHover; border.width: 2; border.color: Theme.bevelHiIn }
                    // засечка: от -135° до +135°
                    Item { anchors.fill: parent; rotation: -135 + 270 * knob.v
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 6; height: 18; radius: 2; color: knob.muted ? Theme.dim : Theme.scarlet } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 84
                    text: knob.modelData[2] + " " + (knob.muted ? "✕" : Math.round(knob.v * 100))
                    color: knob.muted ? Theme.dim : Theme.text; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
                MouseArea {
                    anchors.fill: parent
                    property real startY: 0
                    property real startV: 0
                    property bool dragged: false
                    onPressed: m => { startY = m.y; startV = knob.v; dragged = false; }
                    onPositionChanged: m => { if (!knob.dev) return; const nv = Math.max(0, Math.min(1, startV + (startY - m.y) / 150)); if (Math.abs(m.y - startY) > 3) dragged = true; knob.dev.volume = nv; }
                    onClicked: if (!dragged && knob.dev) knob.dev.muted = !knob.dev.muted
                    onWheel: w => { if (knob.dev) knob.dev.volume = Math.max(0, Math.min(1, knob.v + (w.angleDelta.y > 0 ? 0.05 : -0.05))); }
                }
            }
        }

        // ── эквалайзер = яркость ──
        Item {
            id: eq
            x: 214; y: 210; width: 212; height: 54
            Row {
                anchors.bottom: parent.bottom; spacing: 4
                Repeater {
                    model: 12
                    Rectangle {
                        required property int index
                        readonly property real shape: [0.7, 0.85, 1, 0.9, 0.8, 0.95, 1, 0.9, 0.85, 0.95, 0.8, 0.7][index]
                        anchors.bottom: parent.bottom
                        width: 14; height: Math.max(4, eq.height * bb.brightness * shape)
                        color: index / 12 < bb.brightness ? Theme.crimson : Theme.dried
                    }
                }
            }
            Text { anchors.right: parent.right; y: -16; text: "ЯРКОСТЬ " + Math.round(bb.brightness * 100); color: Theme.dim; font.family: Theme.fontMono; font.pixelSize: 12 }
            MouseArea {
                anchors.fill: parent
                onPressed: m => bb.setBrightness(1 - m.y / eq.height)
                onPositionChanged: m => bb.setBrightness(1 - m.y / eq.height)
                onWheel: w => bb.setBrightness(bb.brightness + (w.angleDelta.y > 0 ? 0.05 : -0.05))
            }
        }

        // ── кассетная дека: текущий трек ──
        Rectangle {
            id: deck
            x: 200; y: 276; width: 240; height: 120
            color: Theme.bevelLo; border.width: 3; border.color: Theme.bevelHiIn; radius: 6
            Rectangle {
                id: tape
                x: 12; y: 10; width: 216; height: 100; radius: 4
                color: Theme.text
                Rectangle { x: 10; y: 8; width: parent.width - 20; height: 26; color: Theme.scarlet
                    Text { anchors.fill: parent; anchors.margins: 4; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter
                        text: bb.player ? (bb.player.trackArtist ? bb.player.trackArtist + " — " : "") + bb.player.trackTitle : "кассеты нет"
                        color: Theme.bg; font.family: Theme.fontTag; font.pixelSize: 14 } }
                Rectangle { x: 36; y: 44; width: 144; height: 44; radius: 6; color: Theme.bevelLo
                    Repeater {
                        model: [26, 118]
                        Item {
                            required property int modelData
                            x: modelData - 18; y: 4; width: 36; height: 36
                            rotation: bb.playing && bb.animated ? bb.tick * 30 : 0
                            Rectangle { anchors.fill: parent; radius: 18; color: Theme.text }
                            Repeater { model: 6; Rectangle { required property int index; anchors.centerIn: parent; width: 4; height: 30; color: Theme.bevelLo; rotation: index * 30 } }
                            Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Theme.bevelLo }
                        }
                    }
                }
            }
        }
        // ⏮ ⏯ ⏭
        Row {
            x: 236; y: 404; spacing: 8
            Repeater {
                model: [["⏮", "prev"], [bb.playing ? "⏸" : "▶", "play"], ["⏭", "next"]]
                Rectangle {
                    required property var modelData
                    width: 50; height: 30; radius: 4
                    color: Theme.face; border.width: 2; border.color: Theme.bevelLo
                    Text { anchors.centerIn: parent; text: parent.modelData[0]; color: bb.player ? Theme.text : Theme.dim; font.pixelSize: 16 }
                    MouseArea { anchors.fill: parent; enabled: bb.player !== null
                        onClicked: { const a = parent.modelData[1]; if (a === "prev") bb.player.previous(); else if (a === "next") bb.player.next(); else bb.player.togglePlaying(); Sfx.play("tick", 40, 0.4); } }
                }
            }
        }

        // ── клавиши кассетника = переключатели ──
        Row {
            x: 24; y: 446; spacing: 4
            Repeater {
                model: [
                    ["WI-FI", bb.wifi, () => bb.toggleWifi()],
                    ["BT", bb.bt?.enabled ?? false, () => { if (bb.bt) bb.bt.enabled = !bb.bt.enabled; }],
                    ["ТИХО", Store.data.dnd, () => Store.data.dnd = !Store.data.dnd],
                    ["НОЧЬ", Store.data.nightLight, () => Store.data.nightLight = !Store.data.nightLight],
                    ["ОБОИ", Store.data.animations, () => Store.data.animations = !Store.data.animations],
                    ["ЗВУК", Store.data.sounds, () => Store.data.sounds = !Store.data.sounds],
                    ["ИГРА", Store.data.gameMode, () => Store.data.gameMode = !Store.data.gameMode],
                    ["СПОК.", Mode.calm, () => Store.data.effects = !Store.data.effects],
                ]
                Item {
                    id: pk
                    required property var modelData
                    width: 70; height: 56
                    // клавиша: включена — утоплена и горит лампочка
                    Rectangle {
                        y: pk.modelData[1] ? 8 : 0
                        width: parent.width; height: 48; radius: 3
                        color: pk.modelData[1] ? Theme.faceHover : Theme.face
                        border.width: 2; border.color: Theme.bevelLo
                        Rectangle { x: 4; y: 3; width: parent.width - 8; height: 3; color: Theme.bevelHi; opacity: pk.modelData[1] ? 0.2 : 0.5 }
                        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: 10; height: 6; radius: 2
                            color: pk.modelData[1] ? Theme.crimson : Theme.bevelLo }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 24; text: pk.modelData[0]
                            color: pk.modelData[1] ? Theme.scarlet : Theme.text; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { pk.modelData[2](); Sfx.play("tick", 40, 0.45); } }
                }
            }
        }

        // ── LCD: трек / календарь / сообщения ──
        Rectangle {
            id: lcdPanel
            x: 24; y: 510; width: 592; height: 78
            color: Theme.lcdBg; border.width: 3; border.color: Theme.bevelLo
            readonly property bool tall: bb.lcdTab !== "track"
            // вкладки
            Row {
                x: 8; y: 6; spacing: 10
                Repeater {
                    model: [["track", "ТРЕК"], ["mix", "МИКШЕР"], ["cal", "КАЛЕНДАРЬ"], ["inbox", "СООБЩЕНИЯ (" + Inbox.items.length + ")"]]
                    Text {
                        required property var modelData
                        text: (bb.lcdTab === modelData[0] ? "▶" : " ") + modelData[1]
                        color: bb.lcdTab === modelData[0] ? Theme.lcdInk : Theme.lcdDim
                        font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true
                        MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: bb.lcdTab = parent.modelData[0] }
                    }
                }
            }
            Text { id: lcdClock; anchors.right: parent.right; anchors.rightMargin: 10; y: 6
                color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
            Timer { interval: 1000; repeat: true; running: bb.shown; triggeredOnStart: true
                onTriggered: lcdClock.text = Qt.locale("ru_RU").toString(new Date(), "ddd d MMM · HH:mm").toUpperCase() }
            Text {
                visible: bb.lcdTab === "track"
                x: 10; y: 34; width: parent.width - 20; elide: Text.ElideRight
                text: bb.player ? (bb.playing ? "▶ " : "❚❚ ") + bb.player.trackTitle + (bb.player.trackArtist ? " · " + bb.player.trackArtist : "") : "тишина в эфире"
                color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 20; font.bold: true
            }
        }
        // микшер, календарь и сообщения раскрываются над LCD (поверх деки)
        Rectangle {
            visible: bb.lcdTab !== "track"
            x: 24; y: 96; width: 592; height: 410
            color: bb.lcdTab === "mix" ? Theme.bgAlt : Theme.lcdBg; border.width: 3; border.color: Theme.bevelLo
            // микшер: громкость каждого приложения, которое сейчас звучит
            Item {
                visible: bb.lcdTab === "mix"
                anchors.fill: parent; anchors.margins: 12
                Text { text: "ГРОМКОСТЬ ПРИЛОЖЕНИЙ"; color: Theme.scarlet; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
                Flickable {
                    y: 26; width: parent.width; height: parent.height - 26
                    clip: true
                    contentHeight: mixer.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    AppMixer { id: mixer; width: parent.width; details: true }
                }
                Text { anchors.centerIn: parent; visible: mixer.streams.length === 0; text: "Сейчас ничто не звучит."; color: Theme.dim; font.family: Theme.fontMono; font.pixelSize: 16 }
            }
            // календарь
            Column {
                visible: bb.lcdTab === "cal"
                anchors.horizontalCenter: parent.horizontalCenter; y: 12; spacing: 6
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 20
                    Text { text: "◀"; color: Theme.lcdInk; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: bb.month = new Date(bb.month.getFullYear(), bb.month.getMonth() - 1, 1) } }
                    Text { text: (bb.monthNames[bb.month.getMonth()] + " " + bb.month.getFullYear()).toUpperCase(); color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 20; font.bold: true }
                    Text { text: "▶"; color: Theme.lcdInk; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: bb.month = new Date(bb.month.getFullYear(), bb.month.getMonth() + 1, 1) } }
                }
                Grid {
                    columns: 7; columnSpacing: 4; rowSpacing: 2
                    Repeater {
                        model: ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"]
                        Text { required property string modelData; width: 72; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.lcdDim; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
                    }
                    Repeater {
                        model: bb.cells
                        Rectangle {
                            required property int modelData
                            required property int index
                            readonly property bool today: bb.thisMonth && modelData === new Date().getDate()
                            width: 72; height: 44
                            color: today ? Theme.lcdInk : "transparent"
                            Text { anchors.centerIn: parent; text: parent.modelData || ""; color: parent.today ? Theme.lcdBg : (parent.index % 7 >= 5 ? Theme.lcdDim : Theme.lcdInk)
                                font.family: Theme.fontMono; font.pixelSize: 18; font.bold: true }
                        }
                    }
                }
            }
            // сообщения
            Item {
                visible: bb.lcdTab === "inbox"
                anchors.fill: parent; anchors.margins: 12
                Text { visible: Inbox.items.length > 0; anchors.right: parent.right; text: "[СТЕРЕТЬ]"; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Inbox.clear() } }
                ListView {
                    y: 24; width: parent.width; height: parent.height - 24
                    clip: true; spacing: 6
                    model: Inbox.items
                    delegate: Column {
                        required property var modelData
                        width: ListView.view.width
                        Text { width: parent.width; text: modelData.time + "  " + (modelData.app || "").toUpperCase(); color: Theme.lcdDim; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true }
                        Text { width: parent.width; text: modelData.summary; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 16; font.bold: true; elide: Text.ElideRight }
                        Text { width: parent.width; text: modelData.body; visible: text !== ""; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                    }
                    Text { anchors.centerIn: parent; visible: Inbox.items.length === 0; text: "Пейджер молчит."; color: Theme.lcdDim; font.family: Theme.fontMono; font.pixelSize: 16 }
                }
            }
        }
    }
}
