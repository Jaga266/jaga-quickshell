import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

Item {
    id: root
    required property var colors
    required property var settings
    required property var service
    readonly property var notificationService: service
    property string panelPosition: "right"
    property bool barAtBottom: settings.barAtBottom
    signal closeAnimationFinished
    readonly property bool leftConnector: panelPosition !== "left"
    readonly property bool rightConnector: panelPosition !== "right"
    readonly property int cornerRadius: settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property real bodyLeft: leftConnector ? connectorWidth : 0
    readonly property real bodyRight: width - (rightConnector ? connectorWidth : 0)
    implicitWidth: panelPosition === "center" ? settings.dashboardWidth + cornerRadius * 2 : settings.dashboardWidth + cornerRadius
    implicitHeight: Math.min(520, Math.max(250, notificationsColumn.implicitHeight + 70))
    clip: true

    function prepareOpenAnimation() { slide.y = barAtBottom ? height : -height }
    function playOpenAnimation() { prepareOpenAnimation(); openAnimation.start() }
    function playCloseAnimation() { openAnimation.stop(); closeAnimation.start() }

    Item {
        anchors.fill: parent
        transform: Translate { id: slide; y: root.barAtBottom ? root.height : -root.height }
        Shape {
            anchors.fill: parent
            antialiasing: true
            transform: Scale { origin.y: height / 2; yScale: root.barAtBottom ? -1 : 1 }
            ShapePath {
                fillColor: root.colors.glass
                strokeColor: root.colors.glassBorder
                strokeWidth: 1
                startX: root.bodyLeft
                startY: 0
                PathLine { x: root.leftConnector ? 0 : root.bodyLeft; y: 0 }
                PathArc {
                    x: root.bodyLeft
                    y: root.leftConnector ? root.connectorWidth : 0
                    radiusX: root.leftConnector ? root.cornerRadius : 0.01
                    radiusY: root.leftConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: root.bodyLeft; y: root.height - root.cornerRadius }
                PathArc { x: root.bodyLeft + root.cornerRadius; y: root.height; radiusX: root.cornerRadius; radiusY: root.cornerRadius; direction: PathArc.Counterclockwise }
                PathLine { x: root.bodyRight - root.cornerRadius; y: root.height }
                PathArc { x: root.bodyRight; y: root.height - root.cornerRadius; radiusX: root.cornerRadius; radiusY: root.cornerRadius; direction: PathArc.Counterclockwise }
                PathLine { x: root.bodyRight; y: root.rightConnector ? root.connectorWidth : 0 }
                PathArc {
                    x: root.rightConnector ? root.width : root.bodyRight
                    y: 0
                    radiusX: root.rightConnector ? root.cornerRadius : 0.01
                    radiusY: root.rightConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: root.bodyLeft; y: 0 }
            }
        }
        ColumnLayout {
            id: notificationsColumn
            anchors.fill: parent
            anchors.margins: 16
            spacing: 9
            RowLayout {
                Layout.fillWidth: true
                Text { text: "Notifiche"; font.family: root.settings.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold; color: root.colors.text }
                Item { Layout.fillWidth: true }
                Text { text: root.service.dnd ? "DND" : "attive"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.service.dnd ? root.colors.yellow : root.colors.subtext }
                Text { text: "×"; font.pixelSize: 17; color: root.colors.subtext; MouseArea { anchors.fill: parent; onClicked: root.playCloseAnimation() } }
            }
            RowLayout {
                Layout.fillWidth: true
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 26; radius: 7
                    color: dndMouse.containsMouse ? root.colors.text : root.colors.glassHover
                    border.width: dndMouse.containsMouse ? 1 : 0
                    border.color: root.colors.text
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: root.service.dnd ? "Attiva popup" : "Non disturbare"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: dndMouse.containsMouse ? root.colors.base : root.colors.text }
                    MouseArea { id: dndMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.service.dnd = !root.service.dnd }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 26; radius: 7
                    color: clearMouse.containsMouse ? root.colors.text : root.colors.glassHover
                    border.width: clearMouse.containsMouse ? 1 : 0
                    border.color: root.colors.text
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: "Svuota"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: clearMouse.containsMouse ? root.colors.base : root.colors.text }
                    MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.service.clear() }
                }
            }
            Flickable {
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                contentWidth: width
                contentHeight: notificationColumn.implicitHeight
                Column {
                    id: notificationColumn
                    width: parent.width
                    spacing: 7
                    Repeater {
                        model: root.service.notifications
                        delegate: NotificationPopup {
                            required property var modelData
                            width: notificationColumn.width
                            colors: root.colors; settings: root.settings; service: notificationService; record: modelData
                            onDismiss: root.service.closeRecord(record)
                            onActivate: {
                                const notification = root.service.notificationFor(record)
                                const actions = notification && notification.actions ? notification.actions : []
                                const defaultAction = actions.find(action => action.identifier === "default")
                                if (defaultAction) defaultAction.invoke()
                            }
                            onActionRequested: action => {
                                if (action && typeof action.invoke === "function") action.invoke()
                            }
                        }
                    }
                }
            }
        }
    }
    ParallelAnimation {
        id: openAnimation
        NumberAnimation { target: slide; property: "y"; to: 0; duration: root.settings.openDuration; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: closeAnimation
        NumberAnimation { target: slide; property: "y"; to: root.barAtBottom ? root.height : -root.height; duration: root.settings.closeDuration; easing.type: Easing.InCubic }
        ScriptAction { script: root.closeAnimationFinished() }
    }
}
