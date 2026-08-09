import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    required property var colors
    required property var settings
    required property var service
    required property var record
    signal dismiss
    signal activate
    signal actionRequested(var action)
    property bool leaving: false
    property bool dismissing: false
    property bool expanded: false
    readonly property int popupTimeout: {
        if (!root.settings.notificationPopupDecayEnabled) return 0
        return Math.max(250, root.settings.notificationPopupDecay)
    }

    implicitWidth: 360
    implicitHeight: card.implicitHeight + 8
    // Shrink the delegate while it fades out so the Column immediately
    // compacts the remaining notifications into the freed space.
    height: leaving ? 0 : implicitHeight
    opacity: leaving ? 0 : 1
    x: leaving ? 40 : 0

    Timer {
        interval: Math.max(1, root.popupTimeout)
        running: root.settings.notificationPopupDecayEnabled
            && !root.leaving && root.service.isPopup(root.record)
        onTriggered: root.requestDismiss()
    }

    function requestDismiss() {
        if (root.dismissing) return
        root.dismissing = true
        root.leaving = true
        dismissAnimation.restart()
    }

    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }

    SequentialAnimation {
        id: dismissAnimation
        PauseAnimation { duration: 190 }
        ScriptAction { script: root.dismiss() }
    }

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: content.implicitHeight + 22
        radius: root.settings.notificationPopupRadius
        color: root.colors.glass
        border.width: 1
        border.color: root.colors.glassBorder

        MouseArea {
            anchors.fill: parent
            z: 0
            onClicked: root.expanded = !root.expanded
        }

        Rectangle {
            width: 3
            radius: 2
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 7 }
            color: root.colors.text
        }

        ColumnLayout {
            id: content
            z: 1
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            anchors.leftMargin: 18
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                IconImage {
                    visible: source !== ""
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    source: root.record.appIcon ? Quickshell.iconPath(root.record.appIcon) : ""
                }
                Text {
                    Layout.fillWidth: true
                    text: root.record.appName
                    elide: Text.ElideRight
                    font.family: root.settings.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: root.colors.text
                }
                Item { Layout.fillWidth: true }
            }
            Text {
                visible: text !== ""
                Layout.fillWidth: true
                text: root.record.summary
                wrapMode: Text.WordWrap
                font.family: root.settings.fontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                color: root.colors.text
            }
            Text {
                visible: text !== ""
                Layout.fillWidth: true
                text: root.record.body
                wrapMode: Text.WordWrap
                maximumLineCount: root.expanded ? 0 : 3
                elide: root.expanded ? Text.ElideNone : Text.ElideRight
                font.family: root.settings.fontFamily
                font.pixelSize: 10
                color: root.colors.text
            }
            RowLayout {
                readonly property var notification: root.service.notificationFor(root.record)
                visible: Boolean(notification && notification.actions && notification.actions.length > 0)
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: parent.notification ? parent.notification.actions : []
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 25
                        radius: 7
                        color: actionMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                        Text {
                            anchors.centerIn: parent
                            text: modelData.text || modelData.identifier || "Azione"
                            font.family: root.settings.fontFamily
                            font.pixelSize: 9
                            color: root.colors.text
                        }
                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.actionRequested(modelData)
                        }
                    }
                }
            }
        }

        Rectangle {
            id: closeButtonHover
            z: 2
            anchors { top: parent.top; right: parent.right; margins: 4 }
            width: 22
            height: 22
            radius: 7
            color: closeArea.containsMouse ? root.colors.text : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
            Text {
                anchors.centerIn: parent
                text: "×"
                font.pixelSize: 16
                color: closeArea.containsMouse ? root.colors.glass : root.colors.subtext
            }
        }

        MouseArea {
            id: closeArea
            z: 3
            anchors { top: parent.top; right: parent.right }
            width: 30
            height: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.requestDismiss()
        }

    }
}
