import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    required property var colors
    required property var settings
    required property var service
    readonly property var notificationService: service
    visible: service.drawerOpen
    screen: service.drawerScreen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell:notifications:drawer"
    anchors { top: true; bottom: true; left: true; right: true }

    MouseArea { anchors.fill: parent; onClicked: service.closeDrawer() }

    Rectangle {
        id: panel
        property real closedX: settings.notificationDrawerSide === "left" ? -width : parent.width + width
        anchors { top: parent.top; bottom: parent.bottom }
        anchors.topMargin: settings.barAtBottom ? 5 : settings.barHeight + settings.topMargin + 5
        anchors.bottomMargin: settings.barAtBottom ? settings.barHeight + settings.topMargin + 5 : 5
        width: Math.min(430, parent.width * 0.42)
        x: service.drawerOpen ? (settings.notificationDrawerSide === "left" ? 5 : parent.width - width - 5) : closedX
        color: colors.glass
        border.width: 1
        border.color: colors.glassBorder
        radius: settings.notificationDrawerRadius
        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

        FocusScope {
            id: focusScope
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    service.closeDrawer()
                    event.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Notifiche"
                        font.family: settings.fontFamily
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        color: colors.text
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: service.dnd ? "DND" : "attive"
                        font.family: settings.fontFamily
                        font.pixelSize: 9
                        color: service.dnd ? colors.yellow : colors.subtext
                    }
                    Rectangle {
                        implicitWidth: 24; implicitHeight: 24
                        radius: 8
                        color: closeDrawerMouse.containsMouse ? colors.surface1 : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            font.pixelSize: 16
                            color: colors.text
                        }
                        MouseArea {
                            id: closeDrawerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: service.closeDrawer()
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 28; radius: 8
                        color: dndMouse.containsMouse ? colors.text : colors.glassHover
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text { anchors.centerIn: parent; text: service.dnd ? "Attiva popup" : "Non disturbare"; font.family: settings.fontFamily; font.pixelSize: 9; color: dndMouse.containsMouse ? colors.base : colors.text }
                        MouseArea { id: dndMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: service.dnd = !service.dnd }
                    }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 28; radius: 8
                            color: clearMouse.containsMouse ? colors.text : colors.glassHover
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text { anchors.centerIn: parent; text: "Svuota tutto"; font.family: settings.fontFamily; font.pixelSize: 9; color: clearMouse.containsMouse ? colors.base : colors.text }
                        MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: service.clear() }
                    }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: colors.glassBorder }
                Flickable {
                    id: history
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: historyColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: historyColumn
                        width: history.width
                        spacing: 8
                        Repeater {
                            model: service.notifications
                            delegate: NotificationPopup {
                                required property var modelData
                                width: historyColumn.width
                                colors: root.colors
                                settings: root.settings
                                service: notificationService
                                record: modelData
                                leaving: false
                                onDismiss: service.closeRecord(record)
                                onActivate: {
                                    const notification = service.notificationFor(record)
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
                    Text {
                        anchors.centerIn: parent
                        visible: service.notifications.length === 0
                        text: "Nessuna notifica"
                        font.family: settings.fontFamily; font.pixelSize: 11
                        color: colors.subtext
                    }
                }
            }
        }
    }
}
