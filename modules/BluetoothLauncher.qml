import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property bool opened: false
    property bool closing: false

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    function toggle() { opened && !closing ? close() : open() }
    function open() {
        screenSelector.selectFocusedScreen()
        closing = false
        opened = true
        Qt.callLater(() => {
            if (!bluetoothPanel) return
            bluetoothPanel.prepareOpenAnimation()
            openAnimation.restart()
            bluetoothPanel.playOpenAnimation()
            keyHandler.forceActiveFocus()
        })
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:bluetooth:primary" : "shell:bluetooth:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Item {
            id: keyHandler
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                }
            }
        }

        Rectangle {
            id: windowCard
            anchors.centerIn: parent
            width: Math.min(820, parent.width - 80)
            height: Math.min(570, parent.height - 80)
            radius: 24
            color: "transparent"
            border.width: 1
            border.color: root.colors.glassBorder
            clip: true
            opacity: 0
            transform: Scale {
                id: windowScale
                origin.x: windowCard.width / 2
                origin.y: windowCard.height / 2
                xScale: 0.9
                yScale: 0.9
            }

            MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

            BluetoothPanel {
                id: bluetoothPanel
                anchors.fill: parent
                colors: root.colors
                settings: root.settings
                monitorIndex: root.monitorIndex
                panelPosition: "standalone"
                onCloseRequested: root.close()
                onCloseAnimationFinished: {
                    if (root.closing) {
                        root.opened = false
                        root.closing = false
                    }
                }
            }
        }

        ParallelAnimation {
            id: openAnimation
            NumberAnimation { target: windowCard; property: "opacity"; from: 0; to: 1; duration: 180 }
            NumberAnimation { target: windowScale; property: "xScale"; from: 0.9; to: 1; duration: 260; easing.type: Easing.OutBack }
            NumberAnimation { target: windowScale; property: "yScale"; from: 0.9; to: 1; duration: 260; easing.type: Easing.OutBack }
        }
        ParallelAnimation {
            id: closeAnimation
            NumberAnimation { target: windowCard; property: "opacity"; to: 0; duration: 140 }
            NumberAnimation { target: windowScale; property: "xScale"; to: 0.94; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: windowScale; property: "yScale"; to: 0.94; duration: 160; easing.type: Easing.InCubic }
            onFinished: {
                bluetoothPanel.playCloseAnimation()
            }
        }
    }
}
