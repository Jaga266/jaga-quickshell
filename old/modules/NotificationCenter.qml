// modules/NotificationCenter.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications

Item {
    id: root
    required property var colors

    property int unreadCount: notifServer.trackedNotifications?.count ?? 0

    NotificationServer {
        id: notifServer
        keepOnReload:            true
        persistenceSupported:    true
        bodySupported:           true
        bodyMarkupSupported:     true
        bodyHyperlinksSupported: false
        bodyImagesSupported:     false
        actionsSupported:        true
        actionIconsSupported:    true
    }

    ColumnLayout {
        anchors { top: parent.top; right: parent.right }
        width: 340
        spacing: 8

        Repeater {
            model: notifServer.trackedNotifications

            delegate: NotifToast {
                required property var modelData
                notification: modelData
                colors:       root.colors
                onDismiss: modelData.dismiss()
            }
        }
    }
}
