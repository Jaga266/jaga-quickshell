// modules/ClockWidget.qml
import QtQuick
import QtQuick.Layouts
import Quickshell

Item {
    required property var colors
    implicitWidth: col.implicitWidth
    implicitHeight: 30

    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 0

        Text {
            id: timeText
            Layout.alignment: Qt.AlignHCenter
            font.family: "Geist Mono"
            font.pixelSize: 14
            font.weight: Font.Medium
            color: parent.parent.colors.text
        }

        Text {
            id: dateText
            Layout.alignment: Qt.AlignHCenter
            font.family: "Geist Mono"
            font.pixelSize: 9
            color: parent.parent.colors.subtext
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: update()
    }

    function update() {
        const now = new Date()
        timeText.text = Qt.formatTime(now, "hh:mm")
        dateText.text = Qt.formatDate(now, "ddd, d MMM")
    }

    Component.onCompleted: update()
}
