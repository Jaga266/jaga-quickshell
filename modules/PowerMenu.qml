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
    property bool keyboardNavigationActive: false
    property real pointerSceneX: NaN
    property real pointerSceneY: NaN
    property int selectedIndex: 0

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property var actions: [
        { label: "Spegni", description: "Arresta il sistema", icon: "⏻", command: ["systemctl", "poweroff"], danger: true },
        { label: "Riavvia", description: "Riavvia il sistema", icon: "↻", command: ["systemctl", "reboot"], danger: true },
        { label: "Logout", description: "Termina la sessione Hyprland", icon: "⇥", iconOffsetX: -1, command: ["hyprctl", "eval", "hl.dispatch(hl.dsp.exit())"], danger: false },
        { label: "Sospendi", description: "Sospende il computer", icon: "☾", command: ["systemctl", "suspend"], danger: false },
        { label: "Blocca schermo", description: "Avvia Hyprlock", icon: "▣", command: ["hyprlock"], danger: false }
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
    function execute(action) {
        if (!action || !action.command) return
        actionProc.command = action.command
        actionProc.running = true
        close()
    }

    Process { id: actionProc }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:power:primary" : "shell:power:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 430
            height: 414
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
                        root.selectedIndex = Math.min(root.actions.length - 1, root.selectedIndex + 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Up) {
                        root.keyboardNavigationActive = true
                        root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.execute(root.actions[root.selectedIndex])
                        event.accepted = true
                    } else if (event.key === Qt.Key_Escape) {
                        root.close()
                        event.accepted = true
                    }
                }

                ColumnLayout {
                    anchors { fill: parent; margins: 18 }
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        implicitHeight: 48
                        spacing: 11
                        Rectangle {
                            implicitWidth: 38; implicitHeight: 38; radius: 12
                            color: Qt.alpha(root.colors.surface1, 0.45)
                            Text {
                                anchors.fill: parent
                                text: "⏻"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: 21
                                color: root.colors.surface1
                            }
                        }
                        ColumnLayout {
                            spacing: 1
                            Text { text: "Sessione"; font.family: root.settings.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.colors.text }
                            Text { text: "Scegli un'azione"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                        }
                        Item { Layout.fillWidth: true }
                        Text { text: "esc  chiudi"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.subtext }
                    }

                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 7

                        Repeater {
                            model: root.actions
                            delegate: Rectangle {
                                id: actionRow
                                required property int index
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: 57
                                radius: 12
                                readonly property bool active: index === root.selectedIndex
                                    || (!root.keyboardNavigationActive && actionMouse.containsMouse)
                                color: active ? root.colors.surface1 : "transparent"
                                border.width: 0
                                border.color: modelData.danger ? root.colors.red : root.colors.accent
                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 13; rightMargin: 13 }
                                    spacing: 12
                                    Rectangle {
                                        implicitWidth: 36; implicitHeight: 36; radius: 10
                                        Layout.alignment: Qt.AlignVCenter
                                        color: actionRow.active ? Qt.alpha(root.colors.base, 0.20)
                                            : Qt.alpha(root.colors.surface1, 0.45)
                                        Text {
                                            anchors.fill: parent
                                            anchors.horizontalCenterOffset: actionRow.modelData.iconOffsetX || 0
                                            text: actionRow.modelData.icon
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            font.family: "Symbols Nerd Font Mono"
                                            font.pixelSize: 19
                                            color: actionRow.active ? root.colors.base : root.colors.surface1
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 1
                                        Text {
                                            Layout.fillWidth: true
                                            text: actionRow.modelData.label
                                            font.family: root.settings.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: actionRow.active ? root.colors.base : root.colors.text
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: actionRow.modelData.description
                                            font.family: root.settings.fontFamily
                                            font.pixelSize: 8
                                            color: actionRow.active ? Qt.alpha(root.colors.base, 0.78) : root.colors.subtext
                                        }
                                    }
                                    Text { Layout.alignment: Qt.AlignVCenter; text: "›"; font.pixelSize: 18; color: actionRow.active ? root.colors.base : root.colors.subtext }
                                }
                                MouseArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.handlePointerEvent(actionMouse, index)
                                    onPositionChanged: root.handlePointerEvent(actionMouse, index)
                                    onClicked: root.execute(actionRow.modelData)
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
            onFinished: { root.opened = false; root.closing = false }
        }
    }
}
