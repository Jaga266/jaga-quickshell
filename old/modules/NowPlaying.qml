// modules/NowPlaying.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    required property var colors

    property string artist: ""
    property string title:  ""
    property string status: "Stopped"   // Playing | Paused | Stopped

    visible: status !== "Stopped" && title !== ""
    implicitWidth: visible ? row.implicitWidth + 16 : 0
    implicitHeight: 30

    Behavior on implicitWidth { NumberAnimation { duration: 200 } }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: { statusProc.running = true; metaProc.running = true }
    }

    Process {
        id: statusProc
        command: ["playerctl", "status"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const out = data.trim()
                root.status = (out === "Playing" || out === "Paused") ? out : "Stopped"
            }
        }
    }

    Process {
        id: metaProc
        command: ["playerctl", "metadata", "--format", "{{artist}}|||{{title}}"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const parts = data.trim().split("|||")
                root.artist = parts[0] ?? ""
                root.title  = parts[1] ?? ""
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
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 5

        Text {
            text: root.status === "Paused" ? "󰏤" : "󰎇"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
            color: root.colors.accent
        }

        Text {
            Layout.maximumWidth: 200
            text: root.title
                  ? (root.artist ? root.artist + " — " + root.title : root.title)
                  : ""
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: root.colors.subtext
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            const p = Qt.createQmlObject(
                'import Quickshell.Io; Process { command: ["playerctl","play-pause"] }',
                root)
            p.running = true
        }
    }
}
