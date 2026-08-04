import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property bool opened: false
    property bool closing: false
    property int selectedIndex: 0
    property string pendingTarget: ""

    readonly property var entries: [
        { label: "Applicazioni", description: "Cerca e avvia le app", icon: "⠿", target: "launcher" },
        { label: "Clipboard", description: "Cronologia degli appunti", icon: "▣", target: "clipboard" },
        { label: "Temi", description: "Wallpaper e palette", icon: "◈", target: "theme" },
        { label: "Impostazioni", description: "Personalizza la shell", icon: "⚙", target: "settings" },
        { label: "Sessione", description: "Spegni, riavvia o blocca", icon: "⏻", target: "power" }
    ]

    function targetName(base) {
        return base + (monitorIndex === 0 ? "Primary" : "Extra")
    }
    function toggle() { opened ? close() : open() }
    function open() {
        pendingTarget = ""
        closing = false
        selectedIndex = 0
        opened = true
        Qt.callLater(() => {
            keyHandler.forceActiveFocus()
            openAnimation.restart()
        })
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }
    function activate(entry) {
        if (!entry || !entry.target) return
        pendingTarget = targetName(entry.target)
        close()
    }

    Process { id: launchProc }

    PanelWindow {
        visible: root.opened
        screen: Quickshell.screens[root.monitorIndex]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: root.monitorIndex === 0
            ? "shell:menu:primary" : "shell:menu:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 520
            height: 390
            radius: 22
            color: root.colors.glass
            border.width: 1
            border.color: root.colors.glassBorder
            opacity: 0
            transform: Scale {
                id: menuScale
                origin.x: card.width / 2
                origin.y: card.height / 2
                xScale: 0.86
                yScale: 0.86
            }

            MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

            Item {
                id: keyHandler
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        root.selectedIndex = Math.min(root.entries.length - 1, root.selectedIndex + 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.activate(root.entries[root.selectedIndex])
                        event.accepted = true
                    } else if (event.key === Qt.Key_Escape) {
                        root.close()
                        event.accepted = true
                    }
                }

                ColumnLayout {
                    anchors { fill: parent; margins: 18 }
                    spacing: 13

                    RowLayout {
                        Layout.fillWidth: true
                        implicitHeight: 48
                        spacing: 11
                        Rectangle {
                            implicitWidth: 38; implicitHeight: 38; radius: 12
                            color: Qt.alpha(root.colors.accent, 0.17)
                            Grid {
                                anchors.centerIn: parent
                                columns: 2
                                spacing: 3
                                Repeater {
                                    model: 4
                                    Rectangle { width: 5; height: 5; radius: 1.5; color: root.colors.accent }
                                }
                            }
                        }
                        ColumnLayout {
                            spacing: 1
                            Text { text: "Menu"; font.family: root.settings.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.colors.text }
                            Text { text: "Tutti gli strumenti della shell"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                        }
                        Item { Layout.fillWidth: true }
                        Text { text: "esc  chiudi"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.subtext }
                    }

                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: root.entries
                            delegate: Rectangle {
                                id: entryCard
                                required property int index
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredHeight: 88
                                radius: 13
                                readonly property bool active: index === root.selectedIndex || entryMouse.containsMouse
                                color: active ? root.colors.accent : root.colors.surface0
                                border.width: index === root.selectedIndex ? 1 : 0
                                border.color: root.colors.accent
                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors { fill: parent; margins: 13 }
                                    spacing: 12
                                    Rectangle {
                                        implicitWidth: 38; implicitHeight: 38; radius: 11
                                        color: entryCard.active ? Qt.alpha(root.colors.base, 0.20) : Qt.alpha(root.colors.accent, 0.13)
                                        Text {
                                            anchors.fill: parent
                                            text: entryCard.modelData.icon
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            font.family: "Symbols Nerd Font Mono"
                                            font.pixelSize: 17
                                            color: entryCard.active ? root.colors.base : root.colors.accent
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text { text: entryCard.modelData.label; font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: entryCard.active ? root.colors.base : root.colors.text }
                                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: entryCard.modelData.description; font.family: root.settings.fontFamily; font.pixelSize: 8; color: entryCard.active ? Qt.alpha(root.colors.base, 0.78) : root.colors.subtext }
                                    }
                                }
                                MouseArea {
                                    id: entryMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectedIndex = index
                                    onClicked: root.activate(entryCard.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        ParallelAnimation {
            id: openAnimation
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 170 }
            NumberAnimation { target: menuScale; property: "xScale"; from: 0.86; to: 1; duration: 280; easing.type: Easing.OutBack }
            NumberAnimation { target: menuScale; property: "yScale"; from: 0.86; to: 1; duration: 280; easing.type: Easing.OutBack }
        }
        ParallelAnimation {
            id: closeAnimation
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: 130 }
            NumberAnimation { target: menuScale; property: "xScale"; to: 0.92; duration: 150; easing.type: Easing.InCubic }
            NumberAnimation { target: menuScale; property: "yScale"; to: 0.92; duration: 150; easing.type: Easing.InCubic }
            onFinished: {
                root.opened = false
                root.closing = false
                if (root.pendingTarget !== "") {
                    launchProc.command = ["qs", "ipc", "-c", "/home/jaga/.config/quickshell", "call", root.pendingTarget, "open"]
                    launchProc.running = true
                    root.pendingTarget = ""
                }
            }
        }
    }
}
