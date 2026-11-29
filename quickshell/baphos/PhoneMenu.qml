// Пуск «Раскладушка» (стиль Пуска phone; по умолчанию у темы Westside, выбирается в Настройках → Вид).
// Снизу выезжает low-poly телефон-раскладушка и раскрывает крышку. На экране — «контакты»:
// избранные программы, «Все контакты» (весь список), Настройки, Замок, Питание. Печать сразу «набирает»
// поиск по всем программам, кнопки телефона при этом нажимаются.
// Клавиши: ↑/↓ — выбор, Enter — «позвонить» (запуск), Esc — стереть набор / назад / закрыть.
// Мышь: клик по строке — запуск; зелёная — вызов, красная — отбой, джойстик ↑/↓, ✱ — назад.
// ?запрос — искать в сети, >команда — выполнить в терминале (как в Persona).
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: ph
    property bool open: false
    signal closeRequested()
    signal lockRequested()
    signal settingsRequested()
    signal launched()

    property bool shown: false
    property real t: 0                       // 0..1: выезд (до 0.45) и раскрытие крышки (дальше)
    property string page: "main"             // main | all | power
    property int armed: -1
    property string pressedKey: ""           // какая кнопка «нажата» (подсветка 120 мс)

    visible: true
    mask: Region { item: ph.shown ? root : nothing }
    Item { id: nothing; width: 0; height: 0 }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "baphos-start"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property bool animated: Store.data.animations && !Mode.calm
    onOpenChanged: {
        if (open) {
            page = "main"; armed = -1; dial.text = ""; list.currentIndex = 0;
            shown = true;
            if (animated) { t = 0; showAnim.restart(); } else t = 1;
            dial.forceActiveFocus();
        } else {
            if (animated) hideAnim.restart(); else { t = 0; shown = false; }
        }
    }
    NumberAnimation { id: showAnim; target: ph; property: "t"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }
    NumberAnimation { id: hideAnim; target: ph; property: "t"; to: 0; duration: 220; easing.type: Easing.InCubic
        onFinished: ph.shown = false }

    // ── программы ──
    readonly property var allApps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
    function app(id) { return allApps.find(e => e.id === id) || DesktopEntries.heuristicLookup(id) || null; }

    // строка списка: { name, sub, act }
    function appRow(e) { return { name: e.name, sub: e.genericName || "", act: () => ph.launch(e) }; }
    readonly property var rows: {
        const raw = dial.text.trim();
        if (raw.startsWith("?") && raw.length > 1) {
            const q = raw.slice(1).trim();
            return [{ name: "Искать в сети: " + q, sub: "браузер", act: () => { Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(q)]); ph.done(); } }];
        }
        if (raw.startsWith(">") && raw.length > 1) {
            const c = raw.slice(1).trim();
            return [{ name: "Выполнить: " + c, sub: "терминал", act: () => { Quickshell.execDetached(["kitty", "--hold", "sh", "-c", c]); ph.done(); } }];
        }
        if (raw) {
            const q = raw.toLowerCase();
            return allApps.filter(e => [e.name, e.genericName, e.comment, (e.keywords || []).join(" ")]
                .some(s => (s || "").toLowerCase().includes(q))).map(appRow);
        }
        if (page === "power") return [
            { name: "Выйти", sub: "закончить сеанс", cmd: "logout" },
            { name: "Перезагрузка", sub: "заново", cmd: "reboot" },
            { name: "Выключение", sub: "отбой", cmd: "poweroff" },
            { name: "Назад", sub: "", act: () => ph.back() },
        ];
        if (page === "all") return allApps.map(appRow);
        const fav = (Store.data.favorites || []).map(id => ph.app(id)).filter(e => e).map(appRow);
        return fav.concat([
            { name: "Все контакты…", sub: allApps.length + " шт.", act: () => { ph.page = "all"; list.currentIndex = 0; } },
            { name: "Настройки", sub: "", act: () => ph.settingsRequested() },
            { name: "Замок", sub: "заблокировать", act: () => { ph.closeRequested(); ph.lockRequested(); } },
            { name: "Питание", sub: "выход, сон, отбой", act: () => { ph.page = "power"; list.currentIndex = 0; } },
        ]);
    }
    readonly property string screenTitle: dial.text ? "НАБОР" : page === "all" ? "ВСЕ КОНТАКТЫ" : page === "power" ? "ПИТАНИЕ" : "КОНТАКТЫ"

    function launch(e) { if (!e) return; e.execute(); ph.launched(); ph.done(); }
    function done() { ph.closeRequested(); }
    function back() {
        if (dial.text) { dial.text = ""; return; }
        if (page !== "main") { page = "main"; armed = -1; list.currentIndex = 0; return; }
        ph.closeRequested();
    }
    function call() {
        const r = rows[list.currentIndex];
        if (!r) return;
        press("call");
        if (r.cmd) {
            if (armed === list.currentIndex) { ph.closeRequested(); Banner.leave(r.cmd); }
            else { armed = list.currentIndex; disarm.restart(); }
            return;
        }
        r.act();
    }
    Timer { id: disarm; interval: 3000; onTriggered: ph.armed = -1 }

    // нажатие кнопки: подсветка и щелчок
    function press(k) { pressedKey = k; unpress.restart(); Sfx.play("tick", 40, 0.35); }
    Timer { id: unpress; interval: 120; onTriggered: ph.pressedKey = "" }
    // буква -> кнопка (раскладка как на кнопочных телефонах: латиница и кириллица)
    readonly property var keyOf: {
        const m = {};
        const groups = { "2": "abcабвг", "3": "defдежз", "4": "ghiийкл", "5": "jklмноп", "6": "mnoрсту",
                         "7": "pqrsфхцч", "8": "tuvшщъы", "9": "wxyzьэюя", "0": " ", "*": "?>", "#": "#" };
        for (const k in groups) for (const ch of groups[k]) m[ch] = k;
        for (let d = 0; d <= 9; d++) m[String(d)] = String(d);
        m["ё"] = "3";
        return m;
    }

    // ── цвета телефона (из темы) ──
    readonly property color body: Theme.coal
    readonly property color bodyLit: Theme.faceHover
    readonly property color bodyDark: Theme.bevelLo
    readonly property color edge: Theme.bevelHiIn

    // ── вид ──
    Item {
        id: root
        anchors.fill: parent
        visible: ph.shown

        MouseArea { anchors.fill: parent; onClicked: ph.closeRequested() }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.5 * Math.min(1, ph.t * 2) }

        // телефон: масштаб под высоту экрана, слева над панелью
        Item {
            id: phone
            readonly property real k: Math.min(1, (root.height - Theme.barHeight - 40) / 860)
            width: 380; height: 820
            scale: k
            transformOrigin: Item.BottomLeft
            x: 40
            readonly property real slide: Math.min(1, ph.t / 0.45)
            y: root.height - Theme.barHeight - 16 - height + (1 - slide) * (height * k + 60)
            MouseArea { anchors.fill: parent }           // клики по корпусу не закрывают меню

            // ── нижняя половина: клавиатура ──
            Item {
                id: base
                y: 410; width: 380; height: 410
                // корпус: плоские грани (low-poly) — тёмная основа, светлая фаска слева, тень справа
                Shape {
                    antialiasing: false
                    ShapePath { fillColor: ph.body; strokeColor: ph.bodyDark; strokeWidth: 3
                        startX: 10; startY: 0
                        PathLine { x: 370; y: 0 }
                        PathLine { x: 380; y: 30 }
                        PathLine { x: 372; y: 380 }
                        PathLine { x: 330; y: 410 }
                        PathLine { x: 50; y: 410 }
                        PathLine { x: 8; y: 380 }
                        PathLine { x: 0; y: 30 }
                        PathLine { x: 10; y: 0 } }
                    ShapePath { fillColor: ph.bodyLit; strokeColor: "transparent"
                        startX: 6; startY: 34
                        PathLine { x: 24; y: 40 }
                        PathLine { x: 26; y: 370 }
                        PathLine { x: 12; y: 378 }
                        PathLine { x: 6; y: 34 } }
                    ShapePath { fillColor: ph.edge; strokeColor: "transparent"
                        startX: 374; startY: 34
                        PathLine { x: 356; y: 40 }
                        PathLine { x: 354; y: 370 }
                        PathLine { x: 368; y: 378 }
                        PathLine { x: 374; y: 34 } }
                }
                // петля
                Rectangle { x: 60; y: -6; width: 260; height: 18; color: ph.bodyDark; border.color: ph.edge; border.width: 2 }

                // зелёная «вызов», джойстик, красная «отбой»
                PhoneKey { x: 34; y: 40; width: 84; height: 44; label: "✆"; tint: Theme.crimson; lit: ph.pressedKey === "call"; onClicked: ph.call() }
                PhoneKey { x: 262; y: 40; width: 84; height: 44; label: "✕"; tint: Theme.alarm; lit: ph.pressedKey === "end"; onClicked: { ph.press("end"); ph.closeRequested(); } }
                Item {
                    x: 140; y: 26; width: 100; height: 100
                    Rectangle { anchors.fill: parent; radius: 50; color: ph.bodyDark; border.color: ph.edge; border.width: 3 }
                    Rectangle { anchors.centerIn: parent; width: 44; height: 44; radius: 22
                        color: ph.pressedKey === "ok" ? Theme.scarlet : Theme.face; border.color: ph.edge; border.width: 2
                        Text { anchors.centerIn: parent; text: "OK"; color: ph.pressedKey === "ok" ? Theme.bg : Theme.text; font.family: Theme.font; font.pixelSize: 16; font.bold: true }
                        MouseArea { anchors.fill: parent; onClicked: { ph.press("ok"); ph.call(); } } }
                    Text { x: 42; y: 2; text: "▲"; color: ph.pressedKey === "up" ? Theme.scarlet : Theme.dim; font.pixelSize: 16
                        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { ph.press("up"); list.decrementCurrentIndex(); } } }
                    Text { x: 42; y: 80; text: "▼"; color: ph.pressedKey === "down" ? Theme.scarlet : Theme.dim; font.pixelSize: 16
                        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { ph.press("down"); list.incrementCurrentIndex(); } } }
                }

                // цифровые кнопки
                Grid {
                    x: 40; y: 146
                    columns: 3; columnSpacing: 14; rowSpacing: 12
                    Repeater {
                        model: [["1", "·,!"], ["2", "ABC АБВГ"], ["3", "DEF ДЕЖЗ"], ["4", "GHI ИЙКЛ"], ["5", "JKL МНОП"], ["6", "MNO РСТУ"],
                                ["7", "PQRS ФХЦЧ"], ["8", "TUV ШЩЪЫ"], ["9", "WXYZ ЬЭЮЯ"], ["*", "назад"], ["0", "пробел"], ["#", ""]]
                        PhoneKey {
                            required property var modelData
                            width: 92; height: 50
                            label: modelData[0]; sub: modelData[1]
                            lit: ph.pressedKey === modelData[0]
                            onClicked: {
                                ph.press(modelData[0]);
                                if (modelData[0] === "*") ph.back();
                                else if (modelData[0] === "0") dial.insert(dial.cursorPosition, " ");
                                else if (modelData[0] !== "#") dial.insert(dial.cursorPosition, modelData[0]);
                                dial.forceActiveFocus();
                            }
                        }
                    }
                }
                Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                    text: "· · ·  микрофон  · · ·"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            }

            // ── крышка: экран; раскрывается вокруг петли ──
            Item {
                id: lid
                width: 380; height: 410
                readonly property real open01: Math.max(0, Math.min(1, (ph.t - 0.4) / 0.6))
                transform: Rotation { origin.x: 190; origin.y: 410; axis { x: 1; y: 0; z: 0 } angle: 180 * (1 - lid.open01) }

                // внутренняя сторона (видна, пока крышка открыта больше чем наполовину)
                Item {
                    anchors.fill: parent
                    visible: lid.open01 >= 0.5
                    Shape {
                        antialiasing: false
                        ShapePath { fillColor: ph.body; strokeColor: ph.bodyDark; strokeWidth: 3
                            startX: 40; startY: 0
                            PathLine { x: 340; y: 0 }
                        PathLine { x: 376; y: 30 }
                        PathLine { x: 380; y: 400 }
                            PathLine { x: 370; y: 410 }
                        PathLine { x: 10; y: 410 }
                        PathLine { x: 0; y: 400 }
                            PathLine { x: 4; y: 30 }
                        PathLine { x: 40; y: 0 } }
                        ShapePath { fillColor: ph.bodyLit; strokeColor: "transparent"
                            startX: 8; startY: 36
                            PathLine { x: 26; y: 44 }
                        PathLine { x: 26; y: 396 }
                        PathLine { x: 8; y: 400 }
                        PathLine { x: 8; y: 36 } }
                    }
                    // динамик
                    Row { x: 160; y: 18; spacing: 6
                        Repeater { model: 6; Rectangle { width: 6; height: 6; color: ph.bodyDark } } }
                    // эмблема темы
                    Image { x: 30; y: 12; width: 16; height: 16; smooth: false; source: Theme.asset("emblem/emblem-16.png") }

                    // экран LCD
                    Rectangle {
                        id: lcd
                        x: 30; y: 44; width: 320; height: 340
                        color: Theme.lcdBg
                        border.color: ph.bodyDark; border.width: 4
                        // строка состояния
                        Item {
                            id: status
                            x: 10; y: 8; width: parent.width - 20; height: 18
                            Repeater {
                                model: 4
                                Rectangle { required property int index; x: index * 6; y: 14 - height; width: 4; height: 4 + index * 3; color: Theme.lcdInk }
                            }
                            Text { id: lcdClock; anchors.centerIn: parent; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 16; font.bold: true }
                            Text { anchors.right: parent.right; text: "▮▮▮"; color: Theme.lcdInk; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Timer { interval: 1000; repeat: true; running: ph.shown; triggeredOnStart: true
                                onTriggered: lcdClock.text = Qt.formatDateTime(new Date(), "HH:mm") }
                        }
                        Rectangle { x: 6; y: 30; width: parent.width - 12; height: 2; color: Theme.lcdInk }
                        // заголовок и набор
                        Text { x: 12; y: 38; text: ph.screenTitle; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 16; font.bold: true }
                        TextInput {
                            id: dial
                            x: 12; y: 60; width: parent.width - 24; height: 24
                            color: Theme.lcdInk
                            font.family: Theme.fontMono; font.pixelSize: 18
                            cursorVisible: true
                            onTextChanged: { list.currentIndex = 0; ph.armed = -1; }
                            Keys.onPressed: e => {
                                if (e.key === Qt.Key_Escape) { ph.press("*"); ph.back(); }
                                else if (e.key === Qt.Key_Down) { ph.press("down"); list.incrementCurrentIndex(); }
                                else if (e.key === Qt.Key_Up) { ph.press("up"); list.decrementCurrentIndex(); }
                                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) ph.call();
                                else {
                                    const k = ph.keyOf[(e.text || "").toLowerCase()];
                                    if (k) ph.press(k);
                                    return;
                                }
                                e.accepted = true;
                            }
                            Text { visible: !dial.text; text: "набери…  ?сеть  >команда"; color: Theme.lcdDim; font: dial.font }
                        }
                        // список «контактов»
                        ListView {
                            id: list
                            x: 8; y: 90; width: parent.width - 16; height: parent.height - 90 - 34
                            clip: true
                            model: ph.rows
                            highlightMoveDuration: 0
                            boundsBehavior: Flickable.StopAtBounds
                            delegate: Rectangle {
                                id: rowItem
                                required property var modelData
                                required property int index
                                readonly property bool cur: ListView.isCurrentItem
                                width: list.width; height: 26
                                color: cur ? Theme.lcdInk : "transparent"
                                Text {
                                    x: 6; anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 12; elide: Text.ElideRight
                                    text: (rowItem.cur ? "▶ " : "  ") + rowItem.modelData.name
                                    color: rowItem.cur ? Theme.lcdBg : Theme.lcdInk
                                    font.family: Theme.fontMono; font.pixelSize: 16
                                }
                                Text {
                                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                    visible: rowItem.cur
                                    text: ph.armed === rowItem.index ? "ещё раз!" : (rowItem.modelData.sub || "")
                                    color: Theme.lcdBg; font.family: Theme.fontMono; font.pixelSize: 12
                                }
                                MouseArea {
                                    anchors.fill: parent; hoverEnabled: true
                                    onEntered: list.currentIndex = rowItem.index
                                    onClicked: { list.currentIndex = rowItem.index; ph.call(); }
                                }
                            }
                        }
                        // софт-клавиши
                        Rectangle { x: 6; y: parent.height - 32; width: parent.width - 12; height: 2; color: Theme.lcdInk }
                        Text { x: 12; y: parent.height - 26; text: "ВЫЗОВ"; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
                        Text { anchors.right: parent.right; anchors.rightMargin: 12; y: parent.height - 26
                            text: dial.text || ph.page !== "main" ? "НАЗАД" : "ОТБОЙ"; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 14; font.bold: true }
                    }
                }

                // внешняя крышка (видна в начале раскрытия): маленький экранчик с часами
                Item {
                    anchors.fill: parent
                    visible: lid.open01 < 0.5
                    transform: Scale { origin.y: 205; yScale: -1 }
                    Rectangle { anchors.fill: parent; radius: 18; color: ph.body; border.color: ph.bodyDark; border.width: 3 }
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 140; width: 140; height: 80; color: Theme.lcdBg; border.color: ph.bodyDark; border.width: 3
                        Text { anchors.centerIn: parent; text: lcdClock.text; color: Theme.lcdInk; font.family: Theme.fontMono; font.pixelSize: 28; font.bold: true } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 240; text: Theme.title; color: Theme.scarlet; font.family: Theme.fontGothic; font.weight: Theme.fontGothicWeight; font.pixelSize: 28 }
                }
            }
        }

        // подсказка
        Text {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 440 * phone.k + 20; bottomMargin: Theme.barHeight + 20 }
            text: "печатай — набор · ↑↓ выбрать · ENTER вызов · ESC назад"
            color: Theme.dim; font.family: Theme.font; font.pixelSize: 16
            opacity: ph.t
        }
    }
}
