// modules/BarButton.qml
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: root
    required property var colors
    property string icon: ""
    property string tooltip: ""
    signal clicked

    width: 30
    height: 30

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 8
        color: ma.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 15
        color: root.colors.text
    }

    ToolTip.visible: ma.containsMouse && root.tooltip !== ""
    ToolTip.text: root.tooltip
    ToolTip.delay: 600

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
