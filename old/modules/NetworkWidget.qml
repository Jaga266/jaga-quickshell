// modules/NetworkWidget.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    required property var colors

    property string ssid:  ""
    property string iface: ""
    property bool   wifi:  false
    property bool   connected: false

    implicitWidth: row.implicitWidth + 16
    implicitHeight: 30

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: netProc.running = true
    }

    Process {
        id: netProc
        command: ["sh", "-c",
            "nmcli -t -f TYPE,DEVICE,CONNECTION dev | grep -m1 'wifi\\|ethernet' || echo 'none'"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (line) => {
                const l = line.trim()
                if (l === "none" || l === "") {
                    root.connected = false
                    return
                }
                const parts = l.split(":")
                root.iface     = parts[1] ?? ""
                root.ssid      = parts[2] ?? ""
                root.wifi      = parts[0] === "wifi"
                root.connected = root.ssid !== "" && root.ssid !== "--"
            }
        }
    }

    Rectangle {
        anchors.fill: parent; radius: 8
        color: ma.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    RowLayout {
        id: row
        anchors { verticalCenter: parent.verticalCenter; left: parent.left }
        anchors.leftMargin: 8
        spacing: 4

        Text {
            text: !root.connected ? "󰤭" : root.wifi ? "󰤨" : "󰈀"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
            color: root.connected ? root.colors.text : root.colors.red
        }

        Text {
            visible: root.connected
            text: root.ssid.length > 14 ? root.ssid.substring(0, 14) + "…" : root.ssid
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: root.colors.subtext
        }
    }

    MouseArea {
        id: ma; anchors.fill: parent; hoverEnabled: true
        onClicked: {
            const p = Qt.createQmlObject(
                'import Quickshell.Io; Process { command: ["nm-connection-editor"] }', root)
            p.running = true
        }
    }
}
