// Пиксельный уличный фонарь (часы на панели, попап громкости): столб с кронштейном и натриевый плафон.
// tick — счётчик кадров снаружи: плафон иногда коротко мигает, как старая лампа.
import QtQuick

Item {
    id: lamp
    property int tick: 0
    readonly property bool flicker: (tick % 53) === 0 || (tick % 53) === 2
    readonly property color glow: "#F2D08A"
    width: 14
    height: 30

    Rectangle { x: 2; y: 3; width: 2; height: lamp.height - 3; color: Theme.dim }                 // столб
    Rectangle { x: 2; y: 2; width: 9; height: 2; color: Theme.dim }                              // кронштейн
    Rectangle { x: 0; y: lamp.height - 2; width: 6; height: 2; color: Theme.wsIdle }               // основание
    Rectangle { x: 7; y: 4; width: 7; height: 3; color: lamp.flicker ? Theme.dried : lamp.glow }  // плафон
    // пятно света под плафоном — ступенями
    Rectangle { x: 8; y: 7; width: 5; height: 2; color: lamp.glow; opacity: lamp.flicker ? 0 : 0.45 }
    Rectangle { x: 7; y: 9; width: 7; height: 2; color: lamp.glow; opacity: lamp.flicker ? 0 : 0.2 }
}
