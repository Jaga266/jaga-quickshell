// modules/NotifToast.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications

Item {
    id: root
    required property var          colors
    required property Notification notification
    signal dismiss

    property bool expired: false

    width: 340
    height: card.implicitHeight + 16

    // Auto-dismiss
    Timer {
        interval: notification.expireTimeout > 0
            ? notification.expireTimeout : 5000
        running: true
        onTriggered: dismissAnim.start()
    }

    // Slide-in on appear
    NumberAnimation on opacity {
        from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic
        running: true
    }
    NumberAnimation on x {
        from: 40; to: 0; duration: 220; easing.type: Easing.OutCubic
        running: true
    }

    SequentialAnimation {
        id: dismissAnim
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 180 }
        ScriptAction    { script: root.dismiss() }
    }

    GlassRect {
        anchors.fill: parent
        radius: 14
        colors: root.colors
    }

    // Accent left stripe
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        anchors.margins: 6
        width: 3
        radius: 2
        color: root.colors.accent
    }

    ColumnLayout {
        id: card
        anchors {
            left: parent.left; right: parent.right
            top: parent.top
            leftMargin: 18; rightMargin: 12; topMargin: 8; bottomMargin: 8
        }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            // App icon (if provided)
            Image {
                id: notifIcon
                visible: notification.appIcon !== "" && status === Image.Ready
                width: 18; height: 18
                source: {
                    const ic = notification.appIcon
                    if (!ic) return ""
                    if (ic.startsWith("/")) return "file://" + ic
                    // Try common theme icon paths
                    return "file:///usr/share/icons/hicolor/48x48/apps/" + ic + ".png"
                }
                fillMode: Image.PreserveAspectFit
            }

            Text {
                text: notification.appName
                font.family: "Geist Mono"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: root.colors.accent
            }

            Item { Layout.fillWidth: true }

            // Dismiss ✕
            Text {
                text: "✕"
                font.pixelSize: 11
                color: root.colors.subtext
                MouseArea { anchors.fill: parent; onClicked: dismissAnim.start() }
            }
        }

        Text {
            visible: notification.summary !== ""
            Layout.fillWidth: true
            text: notification.summary
            font.family: "Geist Mono"
            font.pixelSize: 13
            font.weight: Font.Medium
            color: root.colors.text
            wrapMode: Text.WordWrap
        }

        Text {
            visible: notification.body !== ""
            Layout.fillWidth: true
            text: notification.body
            font.family: "Geist Mono"
            font.pixelSize: 11
            color: root.colors.subtext
            wrapMode: Text.WordWrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }
}
