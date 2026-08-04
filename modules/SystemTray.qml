import QtQuick
import Quickshell
import Quickshell.Services.SystemTray   // SystemTray.items (le app che entrano nella tray)
import Quickshell.Widgets               // IconImage, QsMenuAnchor

// System tray: un'icona per ogni app che usa il protocollo StatusNotifier (es. network, volume, ...).
Row {
    id: root
    required property var colors
    required property var settings
    spacing: 2

    // Un elemento per ogni voce della tray (reagisce a ingressi/uscite delle app).
    Repeater {
        model: SystemTray.items

        delegate: Item {
            required property var modelData   // la voce della tray (icon, menu, activate, ...)
            width: root.settings.trayItemSize
            height: root.settings.trayItemSize

            // Sfondo arrotondato che appare solo al hover.
            Rectangle {
                anchors.fill: parent
                radius: 6
                color: parentMouse.containsMouse ? root.colors.glassHover : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // L'icona dell'app.
            IconImage {
                anchors.centerIn: parent
                width: Math.min(root.settings.trayIconSize, root.settings.trayItemSize)
                height: width
                source: modelData.icon
            }

            // Gestione input.
            MouseArea {
                id: parentMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: (mouse) => {
                    // Sinistro: attiva l'app a meno che non voglia solo il menu.
                    if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                        modelData.activate()
                    } else if (modelData.hasMenu) {
                        trayMenu.open()     // destro (o sinistro solo-menu): apre il menu contestuale
                    }
                }
                // Rotellina: scorre (es. volume/notifiche delle app che lo supportano).
                onWheel: (wheel) => modelData.scroll(wheel.angleDelta.y > 0 ? 1 : -1, false)

                // Menu contestuale dell'app, ancorato sotto l'icona.
                QsMenuAnchor {
                    id: trayMenu
                    menu: modelData.menu
                    anchor.item: parent
                    anchor.edges: Edges.Bottom
                    anchor.gravity: Edges.Bottom
                }
            }

            // Tooltip nativo della tray (testo dell'app), mostrato al hover sopra l'icona.
            Rectangle {
                id: tooltip
                visible: parentMouse.containsMouse && tooltipLabel.text !== ""
                anchors { bottom: parent.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
                width: tooltipLabel.width + 16
                height: tooltipLabel.height + 8
                radius: 6
                color: root.colors.surface1
                border.color: root.colors.overlay0
                border.width: 1
                z: 100                          // sopra qualsiasi cosa

                Text {
                    id: tooltipLabel
                    anchors.centerIn: parent
                    text: modelData.tooltipTitle !== "" ? modelData.tooltipTitle : modelData.title
                    font.family: root.settings.fontFamily
                    font.pixelSize: 10
                    color: root.colors.text
                }
            }
        }
    }
}
