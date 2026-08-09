import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    required property var service
    property int monitorIndex: 0
    property bool barVisible: true
    property string panelPosition: "right"
    property bool isOpen: panelActive
    readonly property Item notificationItem: panelLoader.item
    implicitWidth: 30
    implicitHeight: 28
    property bool panelActive: false
    property bool grabActive: panelActive

    Rectangle { anchors.fill: parent; radius: 6; color: buttonMouse.containsMouse ? root.colors.glassHover : "transparent" }
    Text { anchors.centerIn: parent; text: root.service.hasPopups() ? "󰂚" : "󰂜"; font.family: "FiraCode Nerd Font Mono"; font.pixelSize: 19; color: root.colors.text }
    Rectangle {
        visible: root.service.notifications.length > 0
        anchors { top: parent.top; right: parent.right; margins: 3 }
        width: 5; height: 5; radius: 3
        color: root.colors.text
    }
    MouseArea {
        id: buttonMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.closePanel()
                Qt.callLater(() => root.service.openDrawer())
                return
            }
            root.toggle()
        }
    }

    function toggle() {
        if (panelActive) closePanel()
        else panelActive = true
    }
    function closePanel() {
        if (!panelActive) return
        if (panelLoader.item) panelLoader.item.playCloseAnimation()
        else panelActive = false
    }

    HyprlandFocusGrab {
        active: root.grabActive
        windows: [QsWindow.window]
        onCleared: root.closePanel()
    }

    Loader {
        id: panelLoader
        parent: root.barWindow.contentItem
        active: root.panelActive
        visible: root.barVisible && root.isOpen
        z: 10
        x: root.panelPosition === "left" ? 0 : root.panelPosition === "center" ? (parent.width - width) / 2 : parent.width - width
        y: root.settings.barAtBottom ? 0 : root.settings.barHeight
        width: root.settings.dashboardWidth + root.settings.dashboardCornerRadius * (root.panelPosition === "center" ? 2 : 1)
        height: Math.min(520, root.settings.dashboardHeight)
        sourceComponent: Component {
            NotificationBarPanel {
                colors: root.colors; settings: root.settings; service: root.service; panelPosition: root.panelPosition
                onCloseAnimationFinished: { root.panelActive = false }
            }
        }
        onLoaded: { item.prepareOpenAnimation(); Qt.callLater(() => item.playOpenAnimation()) }
    }
}
