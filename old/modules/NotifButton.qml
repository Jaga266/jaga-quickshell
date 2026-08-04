// modules/NotifButton.qml
import QtQuick

Item {
    id: root
    required property var colors
    required property int notifCount
    property bool hasUnread: notifCount > 0
    implicitWidth: 30
    implicitHeight: 30

    Rectangle {
        anchors.fill: parent; radius: 8
        color: ma.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        anchors.centerIn: parent
        text: root.hasUnread ? "󰂚" : "󰂜"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 15
        color: root.hasUnread ? root.colors.accent : root.colors.subtext
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    Rectangle {
        visible: root.hasUnread
        anchors { top: parent.top; right: parent.right; topMargin: 4; rightMargin: 4 }
        width: 6; height: 6; radius: 3
        color: root.colors.red
    }

    MouseArea {
        id: ma; anchors.fill: parent; hoverEnabled: true
    }
}
