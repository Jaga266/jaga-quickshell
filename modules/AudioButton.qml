import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    property var launcherController: null
    property int monitorIndex: 0
    property bool barVisible: true
    property bool isOpen: false
    property bool opening: false
    property bool panelActive: false
    property bool grabActive: false
    property bool pinned: false
    readonly property Item audioItem: panelLoader.item
    readonly property string panelPosition: {
        const left = root.settings.barLeftItems.split(",").map(item => item.trim())
        const center = root.settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("audio")) return "left"
        if (center.includes("audio")) return "center"
        return "right"
    }

    implicitWidth: 30
    implicitHeight: 28
    Rectangle { anchors.fill: parent; radius: 6; color: mouse.containsMouse ? root.colors.glassHover : "transparent" }
    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: "󰕾"; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 17; color: root.colors.text }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.closePanel()
                if (root.launcherController) root.launcherController.open()
                return
            }
            root.toggle(Boolean(event.modifiers & Qt.ShiftModifier))
        }
    }
    function toggle(openPinned) {
        if (!root.isOpen && !root.opening) { root.pinned = openPinned; root.opening = true; root.panelActive = true }
        else root.closePanel()
    }
    function closePanel() {
        if (root.opening && !root.isOpen) {
            root.opening = false
            root.panelActive = false
            root.pinned = false
            return
        }
        if (!root.isOpen) return
        if (!panelLoader.item) {
            root.isOpen = false
            root.opening = false
            root.panelActive = false
            root.pinned = false
            return
        }
        root.grabActive = false
        panelLoader.item.playCloseAnimation()
    }

    Timer {
        id: openDelay
        interval: 80
        repeat: false
        onTriggered: {
            if (!root.isOpen || !panelLoader.item) return
            root.grabActive = !root.pinned
            panelLoader.item.playOpenAnimation()
        }
    }
    HyprlandFocusGrab { active: root.grabActive; windows: [QsWindow.window]; onCleared: root.closePanel() }
    Loader {
        id: panelLoader
        parent: root.barWindow.contentItem
        active: root.panelActive
        visible: root.barVisible && root.isOpen
        z: 10
        x: root.panelPosition === "left" ? 0
            : root.panelPosition === "center" ? (parent.width - width) / 2
            : parent.width - width
        y: root.settings.barAtBottom
            ? parent.height - root.settings.barHeight - height
            : root.settings.barHeight
        width: 380 + root.settings.dashboardCornerRadius
            * (root.panelPosition === "center" ? 2 : 1)
        height: 480
        onLoaded: {
            item.prepareOpenAnimation()
            Qt.callLater(() => {
                if (!root.opening || !panelLoader.item) return
                root.isOpen = true
                openDelay.restart()
            })
        }
        sourceComponent: Component {
            AudioPanel {
                colors: root.colors
                settings: root.settings
                panelPosition: root.panelPosition
                onCloseRequested: root.closePanel()
                onCloseAnimationFinished: { root.isOpen = false; root.opening = false; root.panelActive = false; root.pinned = false }
            }
        }
    }
}
