// modules/BatteryWidget.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    required property var colors

    property int    capacity:   100
    property string status:     "Full"
    property bool   charging:   false
    property bool   hasBattery: true

    implicitWidth: hasBattery ? row.implicitWidth + 16 : 0
    implicitHeight: 30

    Timer {
        interval: 15000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { capProc.running = true; statProc.running = true }
    }

    Process {
        id: capProc
        command: ["sh", "-c",
            "f=$(ls /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1);" +
            "[ -f \"$f\" ] && cat \"$f\" || echo 'none'"
        ]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const s = data.trim()
                if (s === "none" || s === "") {
                    root.hasBattery = false
                } else {
                    root.hasBattery = true
                    root.capacity = parseInt(s) || 0
                }
            }
        }
    }

    Process {
        id: statProc
        command: ["sh", "-c",
            "f=$(ls /sys/class/power_supply/BAT*/status 2>/dev/null | head -1);" +
            "[ -f \"$f\" ] && cat \"$f\" || echo 'none'"
        ]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (data) => {
                const s = data.trim()
                if (s !== "none" && s !== "") {
                    root.status   = s
                    root.charging = (s === "Charging")
                }
            }
        }
    }

    RowLayout {
        id: row
        visible: root.hasBattery
        anchors { verticalCenter: parent.verticalCenter; left: parent.left }
        anchors.leftMargin: 8
        spacing: 4

        Text {
            text: {
                if (root.charging)         return "󰂄"
                if (root.capacity >= 90)   return "󰁹"
                if (root.capacity >= 70)   return "󰂀"
                if (root.capacity >= 50)   return "󰁾"
                if (root.capacity >= 30)   return "󰁼"
                if (root.capacity >= 15)   return "󰁺"
                return "󰂃"
            }
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
            color: {
                if (root.charging)        return root.colors.green
                if (root.capacity <= 15)  return root.colors.red
                if (root.capacity <= 30)  return root.colors.yellow
                return root.colors.text
            }
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        Text {
            text: root.capacity + "%"
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: root.colors.subtext
        }
    }
}
