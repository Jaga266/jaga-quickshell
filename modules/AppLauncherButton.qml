import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

Item {
    id: root
    required property var colors
    required property var settings
    required property var launcherController
    required property var barWindow
    property int monitorIndex: 0
    property bool barVisible: true
    property var independentController: null
    property bool isOpen: false
    property bool opening: false
    property bool panelActive: false
    property bool grabActive: false
    property bool pinned: false
    readonly property Item launcherItem: panelLoader.item
    readonly property string panelPosition: {
        const left = root.settings.barLeftItems.split(",").map(item => item.trim())
        const center = root.settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("launcher")) return "left"
        if (center.includes("launcher")) return "center"
        return "right"
    }

    implicitWidth: root.settings.launcherButtonSize
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Grid {
        anchors.centerIn: parent
        columns: 3
        spacing: 3
        Repeater {
            model: 9
            Rectangle { width: 4; height: 4; radius: 1; color: root.colors.text }
        }
    }
    MouseArea {
        id: launcherMouse
        anchors.fill: parent
        focus: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: forceActiveFocus(Qt.MouseFocusReason)
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.closePanel()
                if (root.independentController)
                    Qt.callLater(() => root.independentController.open())
                return
            }
            root.toggle(Boolean(event.modifiers & Qt.ShiftModifier))
            focus = false
        }
    }

    function toggle(openPinned) {
        if (!root.isOpen && !root.opening) {
            root.pinned = openPinned
            root.opening = true
            root.panelActive = true
        } else root.closePanel()
    }
    function closePanel() {
        if (root.opening && !root.isOpen) {
            root.opening = false; root.panelActive = false; root.pinned = false
            return
        }
        if (!root.isOpen) return
        root.grabActive = false
        if (panelLoader.item) panelLoader.item.playCloseAnimation()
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
        x: root.panelPosition === "left" ? 0
            : root.panelPosition === "center" ? (parent.width - width) / 2
            : parent.width - width
        // Come il menu generale: il loader è già sul bordo della barra;
        // lo slide interno fa emergere il pannello verso l'esterno.
        y: root.settings.barAtBottom
            ? parent.height - root.settings.barHeight - height
            : root.settings.barHeight
        width: root.settings.launcherWidth + root.settings.dashboardCornerRadius
            * (root.panelPosition === "center" ? 2 : 1)
        height: root.settings.launcherHeight
        onLoaded: {
            item.prepareOpenAnimation()
            Qt.callLater(() => {
                if (!root.opening || !panelLoader.item) return
                root.isOpen = true
                root.grabActive = !root.pinned
                panelLoader.item.playOpenAnimation()
            })
        }
        sourceComponent: Component {
            LauncherBarPanel {
                colors: root.colors
                settings: root.settings
                panelPosition: root.panelPosition
                onCloseRequested: root.closePanel()
                onCloseAnimationFinished: {
                    root.isOpen = false
                    root.opening = false
                    root.panelActive = false
                    root.pinned = false
                }
            }
        }
    }
}
