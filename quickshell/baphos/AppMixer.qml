// Громкость отдельных приложений: каждый поток воспроизведения PipeWire — строка с ползунком.
// Клик по значку — заглушить приложение, колесо по ползунку — ±5%. details — показывать, что играет.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Column {
    id: mix
    property bool details: false
    spacing: 4

    // потоки воспроизведения (Stream/Output/Audio); звуки самой оболочки (pw-play) не показываем — они мигают
    readonly property var all: Pipewire.nodes.values.filter(n => n.isStream && n.isSink)
    readonly property var streams: all.filter(n => n.audio && n.properties["application.process.binary"] !== "pw-play")
    PwObjectTracker { objects: mix.all }

    function appName(n) {
        const p = n.properties;
        if (p["application.name"] === "WEBRTC VoiceEngine" && p["application.process.binary"]) return p["application.process.binary"];
        return p["application.name"] || n.description || n.nickname || n.name || "?";
    }
    function appIcon(n) {
        const p = n.properties;
        for (const name of [p["application.icon-name"], p["application.process.binary"], (p["application.process.binary"] || "").toLowerCase(), (p["application.name"] || "").toLowerCase()]) {
            if (!name) continue;
            const path = Quickshell.iconPath(name, true);
            if (path) return path;
        }
        return "";
    }

    Repeater {
        model: mix.streams
        Column {
            id: row
            required property var modelData
            readonly property var a: modelData.audio
            readonly property string media: modelData.properties["media.name"] || ""
            width: mix.width
            spacing: 0
            PixelText {
                width: parent.width
                font.pixelSize: 12
                color: row.a.muted ? Theme.dim : Theme.text
                text: mix.appName(row.modelData) + (mix.details && row.media ? "  ·  " + row.media : "")
            }
            PixelSlider {
                width: parent.width
                icon: "volume-3"
                iconSource: mix.appIcon(row.modelData)
                value: Math.min(1, row.a.volume)
                muted: row.a.muted
                onMoved: v => row.a.volume = v
                onIconClicked: row.a.muted = !row.a.muted
            }
        }
    }
}
