import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Item {
    id: root
    required property var colors
    property var notifications: []
    property var popupIds: []
    // Keep live Notification objects out of the array exposed to Repeaters.
    // Qt can crash while converting a QVariantMap containing a QObject.
    property var liveNotifications: ({})
    property bool dnd: false
    property int maxHistory: 50
    property string storagePath: Quickshell.statePath("notifications.json")
    property bool drawerOpen: false
    property var drawerScreen: Quickshell.screens[0] || null
    property var popupScreen: Quickshell.screens[0] || null
    property string popupScreenName: popupScreen ? popupScreen.name : ""

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: 0
    }

    function openDrawer() {
        screenSelector.selectFocusedScreen()
        drawerScreen = screenSelector.selectedScreen
        drawerOpen = true
    }

    function closeDrawer() { drawerOpen = false }
    function toggleDrawer() { drawerOpen ? closeDrawer() : openDrawer() }

    function recordFor(notification, popup) {
        return {
            id: String(notification.id),
            appName: notification.appName || "Notifica",
            appIcon: notification.appIcon || "",
            summary: notification.summary || "",
            body: notification.body || "",
            urgency: notification.urgency,
            resident: Boolean(notification.resident),
            time: Date.now(),
            popup: popup,
            restored: false
        }
    }

    function notificationFor(record) {
        return record ? root.liveNotifications[String(record.id)] || null : null
    }

    function isPopup(record) {
        return record && root.popupIds.indexOf(String(record.id)) >= 0
    }

    function hasPopups() {
        return root.popupIds.length > 0
    }

    function addNotification(notification) {
        screenSelector.selectFocusedScreen()
        popupScreen = screenSelector.selectedScreen
        popupScreenName = popupScreen ? popupScreen.name : ""
        notification.tracked = true
        const live = Object.assign({}, root.liveNotifications)
        live[String(notification.id)] = notification
        root.liveNotifications = live
        const next = [recordFor(notification, !root.dnd)].concat(root.notifications)
        root.notifications = next.slice(0, root.maxHistory)
        root.popupIds = root.dnd ? root.popupIds.slice() : [String(notification.id)].concat(root.popupIds)
        saveTimer.restart()
    }

    function closeRecord(record) {
        const notification = notificationFor(record)
        if (notification && typeof notification.dismiss === "function")
            notification.dismiss()
        const live = Object.assign({}, root.liveNotifications)
        delete live[String(record.id)]
        root.liveNotifications = live
        root.popupIds = root.popupIds.filter(id => id !== String(record.id))
        root.notifications = root.notifications.filter(item => item !== record)
        saveTimer.restart()
    }

    function dismissPopup(record) {
        const index = root.notifications.indexOf(record)
        if (index < 0) return
        root.popupIds = root.popupIds.filter(id => id !== String(record.id))
    }

    function markNotificationClosed(record) {
        const index = root.notifications.indexOf(record)
        if (index < 0) return
        root.popupIds = root.popupIds.filter(id => id !== String(record.id))
        saveTimer.restart()
    }

    function clear() {
        for (const record of root.notifications) {
            const notification = notificationFor(record)
            if (notification && typeof notification.dismiss === "function")
                notification.dismiss()
        }
        root.liveNotifications = ({})
        root.popupIds = []
        root.notifications = []
        saveTimer.restart()
    }

    function serializable(record) {
        return {
            id: record.id,
            appName: record.appName,
            appIcon: record.appIcon,
            summary: record.summary,
            body: record.body,
            urgency: record.urgency,
            resident: record.resident,
            time: record.time
        }
    }

    function save() {
        const data = root.notifications.slice(0, root.maxHistory).map(serializable)
        storage.setText(JSON.stringify(data))
    }

    NotificationServer {
        id: server
        keepOnReload: false
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: true
        onNotification: notification => root.addNotification(notification)
    }

    FileView {
        id: storage
        path: root.storagePath
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text())
                root.notifications = data.slice(0, root.maxHistory).map(item => ({
                    id: item.id || String(Date.now()),
                    appName: item.appName || "Notifica",
                    appIcon: item.appIcon || "",
                    summary: item.summary || "",
                    body: item.body || "",
                    urgency: item.urgency || 1,
                    resident: Boolean(item.resident),
                    time: item.time || Date.now(),
                    popup: false,
                    restored: true
                }))
            } catch (error) {
                console.warn("NotificationService: archivio non valido", error)
            }
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                Qt.callLater(() => storage.setText("[]"))
        }
    }

    Timer {
        id: saveTimer
        interval: 700
        onTriggered: root.save()
    }

    IpcHandler {
        target: "notifications"
        function open(): void { root.openDrawer() }
        function close(): void { root.closeDrawer() }
        function toggle(): void { root.toggleDrawer() }
        function clear(): void { root.clear() }
        function toggleDnd(): void { root.dnd = !root.dnd }
        function enableDnd(): void { root.dnd = true }
        function disableDnd(): void { root.dnd = false }
        function isDndEnabled(): bool { return root.dnd }
    }
}
