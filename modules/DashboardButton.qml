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
    property bool barVisible: true
    property var settingsController: null
    property bool pendingSettingsOpen: false
    property bool isOpen: false
    property bool opening: false
    property bool dashboardActive: false
    property bool grabActive: false
    property bool pinned: false
    property int dashboardTab: 0
    readonly property Item dashboardItem: dashboardLoader.item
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
        const show = !root.isOpen && !root.opening
        if (show) {
            root.pinned = openPinned
            root.opening = true
            // Costruisce e posiziona il pannello mentre la layer surface è
            // ancora alta quanto la sola barra. Il resize avviene soltanto
            // dopo che lo stato iniziale traslato è pronto.
            root.dashboardActive = true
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
            if (!root.isOpen || !dashboardLoader.item) return
            root.grabActive = !root.pinned
            dashboardLoader.item.playOpenAnimation()
        }
    }

    function closeDashboard() {
        if (root.opening && !root.isOpen) {
            root.opening = false
            root.dashboardActive = false
            root.pinned = false
            return
        }
        if (!root.isOpen) return
        if (!dashboardLoader.item) {
            root.isOpen = false
            root.opening = false
            root.dashboardActive = false
            root.pinned = false
            return
        }
        // Rilascia il focus-grab ma mantiene la finestra mappata per lo slide-out.
        root.grabActive = false
        dashboardLoader.item.playCloseAnimation()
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
    Loader {
        id: dashboardLoader
        parent: root.barWindow.contentItem
        active: root.dashboardActive
        visible: root.barVisible && root.isOpen
        // Figlia visuale diretta della PanelWindow: non attraversa più i limiti
        // del pulsante, del RowLayout e della TopBar durante l'hit-testing.
        z: 10
        x: root.dashboardPosition === "left" ? 0
            : root.dashboardPosition === "center" ? (parent.width - width) / 2
            : parent.width - width
        y: root.settings.barAtBottom ? 0 : root.settings.barHeight
        width: root.settings.dashboardWidth + root.settings.dashboardCornerRadius
            * (root.dashboardPosition === "center" ? 2 : 1)
        height: root.settings.dashboardHeight
        onLoaded: {
            item.prepareOpenAnimation()
            Qt.callLater(() => {
                if (!root.opening || !dashboardLoader.item) return
                root.isOpen = true
                openDelay.restart()
            })
        }

        sourceComponent: Component {
            Dashboard {
                colors: root.colors
                settings: root.settings
                monitorIndex: root.monitorIndex
                dashboardPosition: root.dashboardPosition
                currentTab: root.dashboardTab
                onCurrentTabChanged: root.dashboardTab = currentTab
                onSettingsRequested: {
                    root.pendingSettingsOpen = false
                    if (root.settingsController)
                        root.settingsController.open()
                    root.closeDashboard()
                }
                onCloseAnimationFinished: {
                    root.grabActive = false
                    root.isOpen = false
                    root.opening = false
                    root.dashboardActive = false
                    root.pinned = false
                    if (root.pendingSettingsOpen && root.settingsController) {
                        root.pendingSettingsOpen = false
                        root.settingsController.open()
                    }
                }
            }
        }
    }
}
