import QtQuick

Item {
    id: root
    required property var colors
    required property var controller
    required property string symbol
    property int symbolSize: 15
    property real symbolVerticalOffset: 0
    property bool powerIcon: false

    implicitWidth: 30
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: actionMouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Text {
        visible: !root.powerIcon
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.symbolVerticalOffset
        text: root.symbol
        font.pixelSize: root.symbolSize
        color: root.colors.text
    }

    Canvas {
        id: powerCanvas
        visible: root.powerIcon
        anchors.centerIn: parent
        width: 16
        height: 16
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = root.colors.text
            ctx.lineWidth = 1.6
            ctx.lineCap = "round"
            ctx.beginPath()
            // Cerchio aperto in alto, simmetrico rispetto all'asse verticale.
            ctx.arc(8, 8.7, 5.4, -Math.PI * 0.25, Math.PI * 1.25, false)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(8, 1.5)
            ctx.lineTo(8, 8)
            ctx.stroke()
        }
        Connections {
            target: root.colors
            function onTextChanged() { powerCanvas.requestPaint() }
        }
    }

    MouseArea {
        id: actionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.controller.toggle()
    }
}
