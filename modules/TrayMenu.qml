import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// Menu StatusNotifier tematizzato con la stessa palette dei menu della shell.
// Le QsMenuEntry restano gli oggetti DBusMenu originali: triggered() continua
// a inviare l'azione all'app che possiede il menu.
PopupWindow {
    id: root
    required property var menu
    required property var colors
    required property var settings
    required property var hostWindow
    required property var anchorItem
    property bool submenu: false
    readonly property real barCenterOffset: (root.settings.barHeight - root.anchorItem.height) / 2
    readonly property real barJoinOverlap: 1
    readonly property color barBackground: Qt.rgba(
        root.colors.glass.r,
        root.colors.glass.g,
        root.colors.glass.b,
        root.colors.glass.a * root.settings.glassOpacity)
    // Il popup deve partire oltre l'intera superficie della barra, non dal
    // bordo dell'icona della tray.

    visible: false
    color: "transparent"
    implicitWidth: 250
    implicitHeight: menuColumn.implicitHeight + 12
    anchor.window: root.hostWindow
    anchor.item: root.anchorItem
    // Manteniamo l'icona come riferimento orizzontale e spostiamo soltanto
    // il punto verticale fino al bordo della barra.
    anchor.rect.x: 0
    anchor.rect.y: root.submenu
        ? 0
        : (root.settings.barAtBottom
            ? -root.barCenterOffset + root.barJoinOverlap
            : root.barCenterOffset - root.barJoinOverlap)
    anchor.rect.width: root.anchorItem.width
    anchor.rect.height: root.anchorItem.height
    anchor.edges: root.submenu
        ? Edges.Right
        : (root.settings.barAtBottom ? Edges.Top : Edges.Bottom)
    anchor.gravity: root.submenu
        ? Edges.Left
        : (root.settings.barAtBottom ? Edges.Top : Edges.Bottom)
    anchor.margins {
        top: 0
        bottom: 0
        left: 0
        right: 0
    }
    grabFocus: true

    function openMenu() {
        visible = true
    }

    function closeMenu() {
        visible = false
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.menu
    }

    Rectangle {
        anchors.fill: parent
        radius: root.settings.dashboardCornerRadius
        topLeftRadius: root.settings.barAtBottom ? root.settings.dashboardCornerRadius : 0
        topRightRadius: root.settings.barAtBottom ? root.settings.dashboardCornerRadius : 0
        bottomLeftRadius: root.settings.barAtBottom ? 0 : root.settings.dashboardCornerRadius
        bottomRightRadius: root.settings.barAtBottom ? 0 : root.settings.dashboardCornerRadius
        color: root.barBackground
        border.width: 1
        border.color: root.colors.glassBorder

        // Il bordo a contatto con la barra non deve creare una doppia linea.
        Rectangle {
            visible: !root.settings.barAtBottom
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: 1
            color: root.barBackground
        }
        Rectangle {
            visible: root.settings.barAtBottom
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: 1
            color: root.barBackground
        }
    }

    Column {
        id: menuColumn
        anchors {
            fill: parent
            margins: 8
        }
        spacing: 2

        Repeater {
            model: menuOpener.children.values

            delegate: Item {
                required property var modelData
                width: menuColumn.width
                height: modelData.isSeparator ? 9 : 36

                Rectangle {
                    visible: modelData.isSeparator
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    height: 1
                    color: root.colors.glassBorder
                }

                Rectangle {
                    visible: !modelData.isSeparator
                    anchors.fill: parent
                    radius: root.settings.dashboardCardRadius
                    color: menuMouse.containsMouse ? root.colors.surface1 : "transparent"
                }

                RowLayout {
                    visible: !modelData.isSeparator
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: modelData.text
                        elide: Text.ElideRight
                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                        color: menuMouse.containsMouse ? root.colors.base
                            : modelData.enabled ? root.colors.text : root.colors.subtext
                        opacity: modelData.enabled ? 1 : 0.55
                    }

                    Text {
                        visible: modelData.buttonType !== QsMenuButtonType.None
                        text: modelData.checkState === Qt.Checked ? "✓"
                            : modelData.checkState === Qt.PartiallyChecked ? "—" : ""
                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                        color: menuMouse.containsMouse ? root.colors.base : root.colors.accent
                    }

                    Text {
                        visible: modelData.hasChildren
                        text: "›"
                        font.family: root.settings.fontFamily
                        font.pixelSize: 14
                        color: menuMouse.containsMouse ? root.colors.base : root.colors.subtext
                    }
                }

                QsMenuAnchor {
                    id: childMenu
                    menu: modelData
                    anchor.item: parent
                    anchor.edges: Edges.Right
                    anchor.gravity: Edges.Left
                }

                MouseArea {
                    id: menuMouse
                    anchors.fill: parent
                    visible: !modelData.isSeparator
                    enabled: modelData.enabled
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        if (modelData.hasChildren) childMenu.open()
                    }
                    onClicked: {
                        if (modelData.hasChildren) {
                            childMenu.open()
                        } else {
                            modelData.triggered()
                            root.closeMenu()
                        }
                    }
                }
            }
        }
    }
}
