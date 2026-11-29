// Кнопка телефона-раскладушки (PhoneMenu): плоская low-poly клавиша, «нажата» — подсвечена и утоплена.
import QtQuick

Item {
    id: key
    property string label: ""
    property string sub: ""
    property color tint: Theme.face
    property bool lit: false
    signal clicked()

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: key.lit ? 3 : 0
        radius: 10
        color: key.lit ? Theme.scarlet : key.tint
        border.color: Theme.bevelLo; border.width: 2
        Rectangle { x: 6; y: 3; width: parent.width - 12; height: 3; radius: 2; color: Theme.bevelHi; opacity: key.lit ? 0 : 0.45 }   // блик
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: key.sub ? 4 : (parent.height - height) / 2
            text: key.label
            color: key.lit ? Theme.bg : Theme.text
            font.family: Theme.font; font.pixelSize: 20; font.bold: true
        }
        Text {
            visible: key.sub !== ""
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
            text: key.sub
            color: key.lit ? Theme.bg : Theme.dim
            font.family: Theme.font; font.pixelSize: 10
        }
    }
    MouseArea { anchors.fill: parent; onClicked: key.clicked() }
}
