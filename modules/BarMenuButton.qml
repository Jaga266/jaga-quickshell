import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

// Pulsante menu generale con pannello integrato nella PanelWindow della barra.
Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    property var independentController: null
    property int monitorIndex: 0
    property bool barVisible: true
    property bool isOpen: false
    property bool opening: false
    property bool menuActive: false
    property bool grabActive: false
    property bool pinned: false
    signal targetRequested(string target)

    readonly property string panelPosition: {
        const left = root.settings.barLeftItems.split(",").map(item => item.trim())
        const center = root.settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("menu")) return "left"
        if (center.includes("menu")) return "center"
        return "right"
    }
    readonly property Item menuItem: menuLoader.item

    implicitWidth: 30
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: mouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }
    Text {
        anchors.centerIn: parent
        text: "⋯"
        font.pixelSize: 18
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
                root.closeMenu()
                if (root.independentController)
                    Qt.callLater(() => root.independentController.open())
                focus = false
                return
            }
            root.toggle(Boolean(mouse.modifiers & Qt.ShiftModifier))
            focus = false
        }
    }

    function toggle(openPinned) {
        if (!root.isOpen && !root.opening) {
            root.pinned = openPinned
            root.opening = true
            root.menuActive = true
        } else {
            root.closeMenu()
        }
    }
    function closeMenu() {
        if (root.opening && !root.isOpen) {
            root.opening = false
            root.menuActive = false
            root.pinned = false
            return
        }
        if (!root.isOpen) return
        root.grabActive = false
        if (menuLoader.item) menuLoader.item.playCloseAnimation()
    }

    HyprlandFocusGrab {
        active: root.grabActive
        windows: [QsWindow.window]
        onCleared: root.closeMenu()
    }

    Loader {
        id: menuLoader
        parent: root.barWindow.contentItem
        active: root.menuActive
        visible: root.barVisible && root.isOpen
        z: 10
        x: root.panelPosition === "left" ? 0
            : root.panelPosition === "center" ? (parent.width - width) / 2
            : parent.width - width
        y: root.settings.barAtBottom
            ? parent.height - root.settings.barHeight - height
            : root.settings.barHeight
        width: item ? item.implicitWidth : 300
        height: item ? item.implicitHeight : 0
        onLoaded: {
            item.prepareOpenAnimation()
            Qt.callLater(() => {
                if (!root.opening || !menuLoader.item) return
                root.isOpen = true
                root.grabActive = !root.pinned
                menuLoader.item.playOpenAnimation()
            })
        }
        sourceComponent: Component {
            CommandBarMenu {
                colors: root.colors
                settings: root.settings
                monitorIndex: root.monitorIndex
                panelPosition: root.panelPosition
                onTargetRequested: target => root.targetRequested(target)
                onCloseAnimationFinished: {
                    root.isOpen = false
                    root.opening = false
                    root.menuActive = false
                    root.pinned = false
                }
            }
        }
    }
}
