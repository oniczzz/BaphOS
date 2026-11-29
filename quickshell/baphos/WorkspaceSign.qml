// BaphOS: табличка комнаты при смене рабочего стола (своего дизайна, в духе табличек испытательных камер):
//   крупный номер, «из N», полоска пройденных комнат и пиктограммы окон этой комнаты.
//   Выезжает слева ступенями, держится секунду с небольшим и уезжает. В игре и спокойном режиме — нет.
// Вид по теме: style("sign") = room (табличка) или street (зелёный дорожный указатель с названием улицы
// проезжает справа налево, притормаживая посередине).
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: sign
    required property var modelData
    screen: modelData
    property int idx: 1
    property real k: 0

    readonly property bool street: Theme.style("sign", "room") === "street"
    visible: street ? (p > 0 && p < 1) : k > 0
    anchors { top: true; left: true; right: sign.street }
    margins { top: 24; left: 0 }
    implicitWidth: 260
    implicitHeight: street ? 170 : 330
    property real p: 0                    // street: 0 — справа за экраном, 0.5 — посередине, 1 — слева за экраном
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "baphos-room-sign"

    readonly property var rooms: Niri.workspaces.filter(w => w.output === modelData.name).sort((a, b) => a.idx - b.idx)
    readonly property var here: rooms.find(w => w.idx === idx) || null
    readonly property var wins: here ? Niri.windows.filter(w => w.workspace_id === here.id) : []

    Connections {
        target: Niri
        function onWorkspaceSwitched(output, idx) {
            if (output !== sign.modelData.name || Mode.quiet || !Store.data.roomSigns) return;
            sign.idx = idx;
            if (sign.street) streetAnim.restart(); else anim.restart();
        }
    }
    SequentialAnimation {
        id: anim
        NumberAnimation { target: sign; property: "k"; to: 1; duration: Store.data.animations ? 180 : 0; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1300 }
        NumberAnimation { target: sign; property: "k"; to: 0; duration: Store.data.animations ? 200 : 0; easing.type: Easing.InCubic }
    }

    SequentialAnimation {
        id: streetAnim
        PropertyAction { target: sign; property: "p"; value: 0.001 }
        NumberAnimation { target: sign; property: "p"; to: 0.5; duration: Store.data.animations ? 380 : 0; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1100 }
        NumberAnimation { target: sign; property: "p"; to: 0.999; duration: Store.data.animations ? 380 : 0; easing.type: Easing.InCubic }
        PropertyAction { target: sign; property: "p"; value: 0 }
    }

    // ── street: зелёный указатель на столбе ──
    Item {
        id: streetSign
        visible: sign.street
        readonly property string name: Theme.streets.length ? Theme.streets[(sign.idx - 1) % Theme.streets.length] : "Улица"
        width: Math.max(360, streetName.implicitWidth + 60); height: 150
        x: (sign.width - width) / 2 + (0.5 - sign.p) * (sign.width + width)
        // столб
        Rectangle { x: parent.width / 2 - 5; y: 104; width: 10; height: 46; color: Theme.dim; border.color: Theme.bevelLo; border.width: 2 }
        Rectangle {
            width: parent.width; height: 108
            radius: 8
            color: Theme.c("signBg", "#2f6a3a")
            border.width: 3; border.color: Theme.bevelLo
            Rectangle { anchors { fill: parent; margins: 6 } radius: 5; color: "transparent"; border.width: 3; border.color: Theme.c("signInk", "#f2f2f2") }
            Text {
                id: streetName
                anchors.horizontalCenter: parent.horizontalCenter; y: 10
                text: streetSign.name
                color: Theme.c("signInk", "#f2f2f2")
                font.family: Theme.fontGothic; font.weight: Font.Bold; font.pixelSize: 44
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                text: "СТОЛ " + sign.idx + " ИЗ " + sign.rooms.length + (sign.wins.length ? " · ОКОН: " + sign.wins.length : " · ПУСТО")
                color: Theme.c("signInk", "#f2f2f2")
                font.family: Theme.fontMono; font.pixelSize: 16; font.bold: true
            }
        }
    }

    Rectangle {
        id: plate
        visible: !sign.street
        width: 236; height: signCol.implicitHeight + 34
        // ступенчатый выезд по 12 px
        x: Math.round((sign.k - 1) * 260 / 12) * 12 + 18
        color: Theme.coal
        border.width: 3; border.color: Theme.text
        Rectangle { anchors { fill: parent; margins: 6 } color: "transparent"; border.width: 2; border.color: Theme.blood }

        Column {
            id: signCol
            x: 20; y: 16
            width: parent.width - 40
            spacing: 6
            Row {
                spacing: 6
                Text {
                    text: (sign.idx < 10 ? "0" : "") + sign.idx
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 64; font.bold: true
                    renderType: Text.NativeRendering
                }
                Text {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                    text: "/" + (sign.rooms.length < 10 ? "0" : "") + sign.rooms.length
                    color: Theme.dim
                    font.family: Theme.font; font.pixelSize: 24
                    renderType: Text.NativeRendering
                }
            }
            // пройденные комнаты
            Row {
                spacing: 4
                Repeater {
                    model: sign.rooms.length
                    Rectangle {
                        required property int index
                        width: Math.min(18, (196 - 4 * sign.rooms.length) / Math.max(1, sign.rooms.length)); height: 10
                        color: index + 1 < sign.idx ? Theme.crimson : index + 1 === sign.idx ? Theme.scarlet : "transparent"
                        border.width: 2; border.color: index + 1 === sign.idx ? Theme.scarlet : Theme.dried
                    }
                }
            }
            Rectangle { width: parent.width; height: 2; color: Theme.dried }
            Text {
                text: "КОМНАТА · " + sign.modelData.name
                color: Theme.scarlet
                font.family: Theme.font; font.pixelSize: 12
                renderType: Text.NativeRendering
            }
            // пиктограммы: окна этой комнаты, пусто — «?»
            Grid {
                columns: 4; spacing: 8
                Repeater {
                    model: sign.wins.slice(0, 8)
                    Rectangle {
                        id: pic
                        required property var modelData
                        readonly property var entry: DesktopEntries.heuristicLookup(modelData.app_id)
                        width: 40; height: 40
                        color: Theme.bg
                        border.width: 2; border.color: Theme.dim
                        IconImage { anchors.centerIn: parent; implicitSize: 28; source: Quickshell.iconPath(pic.entry?.icon ?? pic.modelData.app_id, "application-x-executable") }
                    }
                }
                Rectangle {
                    visible: sign.wins.length === 0
                    width: 40; height: 40
                    color: Theme.bg
                    border.width: 2; border.color: Theme.dried
                    Text { anchors.centerIn: parent; text: "?"; color: Theme.dried; font.family: Theme.font; font.pixelSize: 24; renderType: Text.NativeRendering }
                }
            }
        }
    }
}
