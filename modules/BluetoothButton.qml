import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

// Pulsante Bluetooth nella barra. Click = apre/chiude il pannello Bluetooth
// dentro la stessa PanelWindow della barra (come la Dashboard), quindi gli
// angoli a raccordo seguono la zona (sinistra/centro/destra) in cui il
// pulsante è posizionato nel gestore del layout.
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
    readonly property Item bluetoothItem: panelLoader.item
    readonly property string panelPosition: {
        const left = root.settings.barLeftItems.split(",").map(item => item.trim())
        const center = root.settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("bluetooth")) return "left"
        if (center.includes("bluetooth")) return "center"
        return "right"
    }

    implicitWidth: 30
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: mouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -1
        text: "󰂯"
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: root.settings.bluetoothIconSize
        color: root.colors.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        focus: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: forceActiveFocus(Qt.MouseFocusReason)
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.closePanel()
                if (root.launcherController) root.launcherController.open()
                return
            }
            const withShift = Boolean(mouse.modifiers & Qt.ShiftModifier)
            root.toggle(withShift)
            focus = false
        }
    }

    function toggle(openPinned) {
        const show = !root.isOpen && !root.opening
        if (show) {
            root.pinned = openPinned
            root.opening = true
            root.panelActive = true
        } else {
            root.closePanel()
        }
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
        y: root.settings.barAtBottom
            ? parent.height - root.settings.barHeight - height
            : root.settings.barHeight
        width: root.settings.bluetoothWidth + root.settings.dashboardCornerRadius
            * (root.panelPosition === "center" ? 2 : 1)
        height: root.settings.bluetoothHeight
        onLoaded: {
            item.prepareOpenAnimation()
            Qt.callLater(() => {
                if (!root.opening || !panelLoader.item) return
                root.isOpen = true
                openDelay.restart()
            })
        }

        sourceComponent: Component {
            BluetoothPanel {
                colors: root.colors
                settings: root.settings
                monitorIndex: root.monitorIndex
                panelPosition: root.panelPosition
                onCloseAnimationFinished: {
                    root.grabActive = false
                    root.isOpen = false
                    root.opening = false
                    root.panelActive = false
                    root.pinned = false
                }
            }
        }
    }
}
