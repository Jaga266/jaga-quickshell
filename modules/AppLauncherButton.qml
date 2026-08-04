import QtQuick

Item {
    id: root
    required property var colors
    required property var settings
    required property var launcherController
    property int monitorIndex: 0

    implicitWidth: root.settings.launcherButtonSize
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: launcherMouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    Grid {
        anchors.centerIn: parent
        columns: 3
        spacing: 3

        Repeater {
            model: 9
            Rectangle {
                width: 4
                height: 4
                radius: 1
                color: root.colors.text
            }
        }
    }

    MouseArea {
        id: launcherMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.launcherController.toggle()
    }
}
