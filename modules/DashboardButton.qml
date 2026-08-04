import QtQuick
import Quickshell
import Quickshell.Hyprland._FocusGrab

// Pulsante menu in fondo alla barra.
// Click = apre/chiude la Dashboard nella stessa PanelWindow della barra.
Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    property int monitorIndex: 0
    property bool isOpen: false
    property bool grabActive: false
    property bool pinned: false
    property alias dashboardItem: dashboardContent
    readonly property string dashboardPosition: {
        const left = root.settings.barLeftItems.split(",").map(item => item.trim())
        const center = root.settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("dashboard")) return "left"
        if (center.includes("dashboard")) return "center"
        return "right"
    }

    // IMPORTANTE: in un RowLayout l'engine usa implicitWidth/implicitHeight, NON width/height
    // (width:30 verrebbe ignorato -> pulsante largo 0 -> click impossibili).
    implicitWidth: 30
    implicitHeight: 28

    // Sfondo arrotondato al hover.
    Rectangle {
        anchors.fill: parent
        radius: 6
        color: mouse.containsMouse ? root.colors.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    // Icona menu minimale.
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1
        text: "\u2630"
        font.pixelSize: 15
        color: root.colors.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        focus: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: forceActiveFocus(Qt.MouseFocusReason)
        onClicked: (mouse) => {
            const withShift = Boolean(mouse.modifiers & Qt.ShiftModifier)
            root.toggle(withShift)
            focus = false
        }
    }

    // Apre/chiude la dashboard.
    function toggle(openPinned) {
        const show = !root.isOpen
        if (show) {
            root.pinned = openPinned
            root.isOpen = true
            dashboardContent.prepareOpenAnimation()
            openDelay.restart()
        } else {
            root.closeDashboard()
        }
    }

    // Un breve ritardo lascia aggiornare geometria e mask prima dello slide-in.
    Timer {
        id: openDelay
        interval: 80
        repeat: false
        onTriggered: {
            if (!root.isOpen) return
            root.grabActive = !root.pinned
            dashboardContent.playOpenAnimation()
        }
    }

    function closeDashboard() {
        if (!root.isOpen) return
        // Rilascia il focus-grab ma mantiene la finestra mappata per lo slide-out.
        root.grabActive = false
        dashboardContent.playCloseAnimation()
    }

    // Come in Caelestia, il focus-grab Hyprland rileva un click fuori senza
    // distruggere immediatamente la finestra, lasciando terminare l'animazione.
    HyprlandFocusGrab {
        active: root.grabActive
        windows: [QsWindow.window]
        onCleared: root.closeDashboard()
    }

    // Il contenuto può uscire dai limiti del pulsante perché gli Item non
    // clippano per default. Le coordinate lo allineano ai bordi della bar window.
    Dashboard {
        id: dashboardContent
        parent: root.barWindow.contentItem
        visible: root.isOpen
        // Figlia visuale diretta della PanelWindow: non attraversa più i limiti
        // del pulsante, del RowLayout e della TopBar durante l'hit-testing.
        z: 10
        x: root.dashboardPosition === "left" ? 0
            : root.dashboardPosition === "center" ? (parent.width - width) / 2
            : parent.width - width
        y: root.settings.barHeight
        width: root.settings.dashboardWidth
            + connectorWidth * (root.dashboardPosition === "center" ? 2 : 1)
        height: root.settings.dashboardHeight
        colors: root.colors
        settings: root.settings
        monitorIndex: root.monitorIndex
        dashboardPosition: root.dashboardPosition
        onCloseAnimationFinished: {
            root.grabActive = false
            root.isOpen = false
            root.pinned = false
        }
    }
}
