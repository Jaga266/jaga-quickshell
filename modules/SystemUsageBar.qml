import QtQuick
import QtQuick.Layouts
import Quickshell.Io

Item {
    id: root
    required property var colors
    required property var settings
    property string metric: "cpu"
    property real value: 0
    property real previousCpuTotal: 0
    property real previousCpuIdle: 0
    readonly property bool cpu: metric === "cpu"
    readonly property string icon: cpu ? "󰍛" : "󰘚"
    readonly property color metricColor: cpu ? colors.accent : colors.blue

    implicitWidth: content.implicitWidth
    implicitHeight: Math.max(28, content.implicitHeight)

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (root.cpu && !cpuProc.running) cpuProc.running = true
            if (!root.cpu && !memoryProc.running) memoryProc.running = true
        }
    }

    Process {
        id: cpuProc
        command: ["cat", "/proc/stat"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const fields = data.split("\n")[0].trim().split(/\s+/)
                if (fields[0] !== "cpu" || fields.length < 6) return
                const values = fields.slice(1).map(Number)
                const total = values.reduce((sum, number) => sum + number, 0)
                const idle = (values[3] || 0) + (values[4] || 0)
                if (root.previousCpuTotal > 0 && total > root.previousCpuTotal)
                    root.value = Math.max(0, Math.min(100,
                        100 * ((total - root.previousCpuTotal) - (idle - root.previousCpuIdle))
                        / (total - root.previousCpuTotal)))
                root.previousCpuTotal = total
                root.previousCpuIdle = idle
            }
        }
    }

    Process {
        id: memoryProc
        command: ["cat", "/proc/meminfo"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const total = data.match(/^MemTotal:\s+(\d+)/m)
                const available = data.match(/^MemAvailable:\s+(\d+)/m)
                if (total && available)
                    root.value = Math.max(0, Math.min(100,
                        100 * (Number(total[1]) - Number(available[1])) / Number(total[1])))
            }
        }
    }

    RowLayout {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            font.family: "FiraCode Nerd Font Mono"
            font.pixelSize: 24
            color: root.metricColor
        }
        Text {
            Layout.alignment: Qt.AlignVCenter
            text: Math.round(root.value) + "%"
            font.family: root.settings.fontFamily
            font.pixelSize: 16
            font.weight: Font.Medium
            color: root.colors.text
        }
    }
}
