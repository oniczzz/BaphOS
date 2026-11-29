// HUD на панели задач (тема с разделом "hud"): звёзды розыска = нагрузка CPU (на пяти — мигалка
// и сирена, не чаще раза в 5 минут), деньги (клик — откуда они), полоски «здоровья» (батарея; без батареи —
// свободное место на диске) и «брони» (свободная память).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: hud
    implicitWidth: row.implicitWidth + 12
    property bool details: false

    readonly property var dev: UPower.displayDevice
    readonly property bool battery: dev && dev.isLaptopBattery
    readonly property real batPct: dev ? (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) : 0
    property real diskFree: 1
    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector { onStreamFinished: { const m = text.match(/(\d+)%/); if (m) hud.diskFree = 1 - Number(m[1]) / 100; } }
    }
    Timer { interval: 60000; repeat: true; running: !hud.battery && hud.visible; triggeredOnStart: true; onTriggered: df.running = true }
    readonly property real health: battery ? batPct : diskFree
    readonly property real armor: 1 - SysInfo.mem

    // мигалка и сирена на пяти звёздах
    property int flash: 0
    Timer { interval: 300; repeat: true; running: Hud.stars >= 5 && hud.visible; onTriggered: hud.flash++ }
    onVisibleChanged: if (!visible) flash = 0
    Connections {
        target: Hud
        function onStarsChanged() { if (Hud.stars >= 5) Sfx.play("siren", 300000, 0.35); }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10

        // звёзды
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: stars.implicitWidth + 8; height: 26
            color: Hud.stars >= 5 ? (hud.flash % 2 ? Theme.alarm : Theme.info) : "transparent"
            Row {
                id: stars
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: 5
                    Image {
                        required property int index
                        source: Theme.asset("emblem/emblem-16.png")
                        width: 16; height: 16; smooth: false
                        // звёзды справа налево, как на HUD
                        opacity: (4 - index) < Hud.stars ? 1 : 0.22
                    }
                }
            }
        }

        // деньги
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: money.implicitWidth; height: 30
            Repeater {
                model: [[-2, 0], [2, 0], [0, -2], [0, 2]]
                Text { required property var modelData; x: modelData[0]; y: modelData[1] + 2; text: money.text; font: money.font; color: Theme.bevelLo }
            }
            Text {
                id: money
                y: 2
                text: hud.details ? "мин $" + Hud.data.minutes * Hud.rates.minute + " · окна $" + Hud.data.windows * Hud.rates.window + " · коммиты $" + Hud.data.commits * Hud.rates.commit
                                  : "$" + String(Hud.data.money).padStart(8, "0")
                color: Theme.crimson
                font.family: Theme.fontGothic; font.weight: Font.Bold; font.pixelSize: hud.details ? 16 : 22
            }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: hud.details = !hud.details }
        }

        // здоровье и броня
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: [[hud.health, Theme.alarm, hud.battery ? "батарея" : "диск"], [hud.armor, Theme.info, "память"]]
                Rectangle {
                    required property var modelData
                    width: 74; height: 9
                    color: Theme.bevelLo; border.width: 1; border.color: Theme.bevelLo
                    Rectangle { x: 1; y: 1; height: 7; width: Math.max(0, Math.min(1, parent.modelData[0])) * 72; color: parent.modelData[1] }
                    Rectangle { x: 1; y: 1; height: 2; width: Math.max(0, Math.min(1, parent.modelData[0])) * 72; color: "white"; opacity: 0.25 }
                }
            }
        }
    }
}
