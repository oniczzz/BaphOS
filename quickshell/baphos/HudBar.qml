// HUD на панели задач (тема с разделом "hud"): звёзды розыска = нагрузка CPU (на пяти — мигалка
// и сирена, не чаще раза в 5 минут).
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    id: hud
    implicitWidth: row.implicitWidth + 12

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
    }
}
