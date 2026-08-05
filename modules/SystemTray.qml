import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// Segmento dinamico della barra che contiene le app StatusNotifier.
Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    property var bluetoothLauncherController: null
    property var audioLauncherController: null
    property bool showTray: true
    property string zonePosition: "right"
    readonly property bool hasItems: SystemTray.items.values.length > 0

    readonly property color barBackground: Qt.rgba(
        root.colors.glass.r,
        root.colors.glass.g,
        root.colors.glass.b,
        root.colors.glass.a * root.settings.glassOpacity)
    readonly property int segmentPadding: 7

    function trayIdentity(entry) {
        return [entry.title, entry.tooltipTitle, entry.icon].join(" ").toLowerCase()
    }

    function openIndependentPanel(entry) {
        const identity = root.trayIdentity(entry)
        if ((identity.includes("bluetooth") || identity.includes("blueman") || identity.includes("bluez"))
                && root.bluetoothLauncherController) {
            root.bluetoothLauncherController.open()
            return true
        }
        if ((identity.includes("audio") || identity.includes("volume") || identity.includes("pulse")
                || identity.includes("pipewire") || identity.includes("speaker") || identity.includes("sound"))
                && root.audioLauncherController) {
            root.audioLauncherController.open()
            return true
        }
        return false
    }

    implicitWidth: trayRow.implicitWidth + root.segmentPadding * 2
    implicitHeight: root.settings.barHeight
    visible: root.showTray && root.hasItems

    Rectangle {
        id: segmentBackground
        anchors.fill: parent
        color: "transparent"
        topLeftRadius: root.zonePosition === "left" ? root.settings.barRadius : 0
        bottomLeftRadius: root.zonePosition === "left" ? root.settings.barRadius : 0
        topRightRadius: root.zonePosition === "right" ? root.settings.barRadius : 0
        bottomRightRadius: root.zonePosition === "right" ? root.settings.barRadius : 0
    }

    Row {
        id: trayRow
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: root.segmentPadding
            rightMargin: root.segmentPadding
        }
        spacing: 2
        z: 1

        Repeater {
            model: SystemTray.items

            delegate: Item {
                required property var modelData
                width: root.settings.trayItemSize
                height: root.settings.trayItemSize

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: iconMouse.containsMouse ? root.colors.glassHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                IconImage {
                    anchors.centerIn: parent
                    width: Math.min(root.settings.trayIconSize, root.settings.trayItemSize)
                    height: width
                    source: modelData.icon
                }

                MouseArea {
                    id: iconMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton && root.openIndependentPanel(modelData))
                            return
                        if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
                            modelData.activate()
                        } else if (modelData.hasMenu) {
                            customTrayMenu.openMenu()
                        }
                    }
                    onWheel: wheel => modelData.scroll(wheel.angleDelta.y > 0 ? 1 : -1, false)

                    TrayMenu {
                        id: customTrayMenu
                        menu: modelData.menu
                        colors: root.colors
                        settings: root.settings
                        hostWindow: root.barWindow
                        anchorItem: parent
                    }
                }

            }
        }

    }
}
