import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    signal targetRequested(string target)
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property bool opened: false
    property bool closing: false
    property bool keyboardNavigationActive: false
    property real pointerSceneX: NaN
    property real pointerSceneY: NaN
    property int selectedIndex: 0
    property int gridColumns: 2
    property string pendingTarget: ""

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property var entries: [
        { label: "Applicazioni", description: "Cerca e avvia le app", icon: "󰀻", iconFont: "JetBrainsMono Nerd Font Mono", target: "launcher" },
        { label: "Clipboard", description: "Cronologia degli appunti", icon: "▣", target: "clipboard" },
        { label: "Emoji", description: "Inserisci un'emoji", icon: "☺", target: "emoji" },
        { label: "Temi", description: "Wallpaper e palette", icon: "◈", target: "theme" },
        { label: "Bluetooth", description: "Gestisci i dispositivi", icon: "󰂯", target: "bluetooth-window" },
        { label: "Audio", description: "Controlla volume e uscite", icon: "󰕾", target: "audio-window" },
        { label: "Impostazioni", description: "Personalizza la shell", icon: "⚙", target: "settings" },
        { label: "Sessione", description: "Spegni, riavvia o blocca", icon: "⏻", target: "power" }
    ]

    function handlePointerEvent(area, index) {
        const point = area.mapToItem(null, area.mouseX, area.mouseY)
        const hasPreviousPosition = Number.isFinite(pointerSceneX) && Number.isFinite(pointerSceneY)
        const pointerMoved = hasPreviousPosition
            && (Math.abs(point.x - pointerSceneX) > 0.5 || Math.abs(point.y - pointerSceneY) > 0.5)
        pointerSceneX = point.x
        pointerSceneY = point.y
        if (!keyboardNavigationActive || pointerMoved) {
            keyboardNavigationActive = false
            selectedIndex = index
        }
    }

    function toggle() { opened ? close() : open() }
    function open() {
        screenSelector.selectFocusedScreen()
        pendingTarget = ""
        closing = false
        selectedIndex = 0
        keyboardNavigationActive = false
        pointerSceneX = NaN
        pointerSceneY = NaN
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
        pendingTarget = entry.target
        close()
    }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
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
                    if (event.key === Qt.Key_Down) {
                        root.keyboardNavigationActive = true
                        const next = root.selectedIndex + root.gridColumns
                        if (next < root.entries.length) root.selectedIndex = next
                        event.accepted = true
                    } else if (event.key === Qt.Key_Up) {
                        root.keyboardNavigationActive = true
                        const prev = root.selectedIndex - root.gridColumns
                        if (prev >= 0) root.selectedIndex = prev
                        event.accepted = true
                    } else if (event.key === Qt.Key_Right) {
                        root.keyboardNavigationActive = true
                        if (root.selectedIndex % root.gridColumns === 0
                            && root.selectedIndex + 1 < root.entries.length) {
                            root.selectedIndex += 1
                        }
                        event.accepted = true
                    } else if (event.key === Qt.Key_Left) {
                        root.keyboardNavigationActive = true
                        if (root.selectedIndex % root.gridColumns === 1) root.selectedIndex -= 1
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
                            color: Qt.alpha(root.colors.surface1, 0.45)
                            Grid {
                                anchors.centerIn: parent
                                columns: 2
                                spacing: 4
                                Repeater {
                                    model: 4
                                    Rectangle { width: 6; height: 6; radius: 1.5; color: root.colors.surface1 }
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
                        columns: root.gridColumns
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
                                readonly property bool active: index === root.selectedIndex
                                    || (!root.keyboardNavigationActive && entryMouse.containsMouse)
                                color: active ? root.colors.surface1 : "transparent"
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors { fill: parent; margins: 13 }
                                    spacing: 12
                                    Rectangle {
                                        implicitWidth: 40; implicitHeight: 40; radius: 11
                                        color: entryCard.active ? Qt.alpha(root.colors.base, 0.20) : Qt.alpha(root.colors.surface1, 0.45)
                                        Text {
                                            anchors.fill: parent
                                            text: entryCard.modelData.icon
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            font.family: entryCard.modelData.iconFont || "Symbols Nerd Font Mono"
                                            font.pixelSize: 20
                                            color: entryCard.active ? root.colors.base : root.colors.surface1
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
                                    onEntered: root.handlePointerEvent(entryMouse, index)
                                    onPositionChanged: root.handlePointerEvent(entryMouse, index)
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
                    root.targetRequested(root.pendingTarget)
                    root.pendingTarget = ""
                }
            }
        }
    }
}
