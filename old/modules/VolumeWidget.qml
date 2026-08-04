// modules/VolumeWidget.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    required property var colors

    property int   volume: 0
    property bool  muted:  false
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 30

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: volProc.running = true
    }

    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const s = data.trim()
                const m = s.match(/([\d.]+)/)
                if (m) root.volume = Math.round(parseFloat(m[1]) * 100)
                root.muted = s.includes("[MUTED]")
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: ma.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    RowLayout {
        id: row
        anchors { verticalCenter: parent.verticalCenter; left: parent.left }
        anchors.leftMargin: 8
        spacing: 4

        Text {
            text: {
                if (root.muted || root.volume === 0) return "󰖁"
                if (root.volume < 33)  return "󰕿"
                if (root.volume < 66)  return "󰖀"
                return "󰕾"
            }
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
            color: root.muted ? root.colors.red : root.colors.text
        }

        Text {
            text: root.muted ? "mute" : root.volume + "%"
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: root.colors.subtext
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            const p = Qt.createQmlObject(
                'import Quickshell.Io; Process { command: ["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"] }',
                root)
            p.running = true
            Qt.callLater(() => volProc.running = true)
        }
        onWheel: (event) => {
            const delta = event.angleDelta.y > 0 ? "+2%" : "-2%"
            const p = Qt.createQmlObject(
                `import Quickshell.Io; Process { command: ["wpctl","set-volume","-l","1.5","@DEFAULT_AUDIO_SINK@","${delta}"] }`,
                root)
            p.running = true
            Qt.callLater(() => volProc.running = true)
        }
    }
}
