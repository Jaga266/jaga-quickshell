import QtQuick

Item {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0

    implicitWidth: 34
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: mouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Text {
        anchors.centerIn: parent
        text: "▣"
        font.pixelSize: 15
        color: root.colors.text
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: clipboard.toggle()
    }

    ClipboardLauncher {
        id: clipboard
        colors: root.colors
        settings: root.settings
        monitorIndex: root.monitorIndex
    }
}
