import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    required property var colors
    required property var settings
    required property var service
    readonly property var notificationService: service
    required property var screenTarget
    visible: service.popupScreenName !== "" && screenTarget
        && service.popupScreenName === screenTarget.name
        && service.hasPopups()
    screen: screenTarget
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: screenTarget === Quickshell.screens[0]
        ? "shell:notifications:popup:primary" : "shell:notifications:popup:extra"
    anchors { top: true; right: true }
    margins { top: settings.barHeight + settings.topMargin + 8; right: settings.rightMargin + 8 }
    implicitWidth: 360
    implicitHeight: Math.max(1, popupColumn.implicitHeight)

    Column {
        id: popupColumn
        anchors { top: parent.top; right: parent.right }
        width: parent.width
        spacing: 8
        Repeater {
            model: service.notifications.filter(record => service.isPopup(record))
            delegate: NotificationPopup {
                required property var modelData
                width: popupColumn.width
                colors: root.colors
                settings: root.settings
                service: notificationService
                record: modelData
                onDismiss: service.dismissPopup(record)
                onActivate: {
                    const notification = service.notificationFor(record)
                    const actions = notification && notification.actions ? notification.actions : []
                    const defaultAction = actions.find(action => action.identifier === "default")
                    if (defaultAction) defaultAction.invoke()
                    service.dismissPopup(record)
                }
                onActionRequested: action => {
                    if (action && typeof action.invoke === "function") action.invoke()
                    service.dismissPopup(record)
                }
            }
        }
    }
}
