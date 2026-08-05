import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts

// Pannello del menu generale integrato nella stessa PanelWindow della barra.
Item {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property string panelPosition: "right"
    property bool barAtBottom: settings.barAtBottom
    property int selectedIndex: 0
    property string pendingTarget: ""
    signal targetRequested(string target)
    signal closeAnimationFinished

    readonly property var entries: [
        { label: "Applicazioni", icon: "󰀻", target: "launcher" },
        { label: "Clipboard", icon: "▣", target: "clipboard" },
        { label: "Emoji", icon: "☺", target: "emoji" },
        { label: "Temi", icon: "◈", target: "theme" },
        { label: "Bluetooth", icon: "󰂯", target: "bluetooth-window" },
        { label: "Audio", icon: "󰕾", target: "audio-window" },
        { label: "Impostazioni", icon: "⚙", target: "settings" },
        { label: "Sessione", icon: "⏻", target: "power" }
    ]
    readonly property int cornerRadius: settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property bool leftConnector: panelPosition !== "left"
    readonly property bool rightConnector: panelPosition !== "right"

    implicitWidth: 300 + (panelPosition === "center" ? settings.dashboardCornerRadius * 2 : settings.dashboardCornerRadius)
    implicitHeight: menuColumn.implicitHeight + 16
    clip: true

    function prepareOpenAnimation() {
        root.pendingTarget = ""
        root.selectedIndex = 0
        slideTransform.y = root.barAtBottom ? root.height : -root.height
    }

    function playOpenAnimation() {
        prepareOpenAnimation()
        openAnimation.start()
    }

    function playCloseAnimation() {
        openAnimation.stop()
        closeAnimation.stop()
        closeAnimation.start()
    }

    function activate(entry) {
        if (!entry || !entry.target) return
        root.pendingTarget = entry.target
        root.playCloseAnimation()
    }

    Item {
        id: slidingContent
        anchors.fill: parent
        transform: Translate {
            id: slideTransform
            y: root.barAtBottom ? root.height : -root.height
        }

        Shape {
            id: panelBackground
            anchors.fill: parent
            antialiasing: true

            transform: Scale {
                origin.y: panelBackground.height / 2
                yScale: root.barAtBottom ? -1 : 1
            }

            readonly property real corner: root.cornerRadius
            readonly property real bodyLeft: root.leftConnector ? root.connectorWidth : 0
            readonly property real bodyRight: width - (root.rightConnector ? root.connectorWidth : 0)

            ShapePath {
                fillColor: root.colors.glass
                strokeColor: "transparent"
                startX: panelBackground.bodyLeft
                startY: 0

                PathLine { x: root.leftConnector ? 0 : panelBackground.bodyLeft; y: 0 }
                PathArc {
                    x: panelBackground.bodyLeft
                    y: root.leftConnector ? root.connectorWidth : 0
                    radiusX: root.leftConnector ? root.cornerRadius : 0.01
                    radiusY: root.leftConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: panelBackground.bodyLeft; y: panelBackground.height - panelBackground.corner }
                PathArc {
                    x: panelBackground.bodyLeft + panelBackground.corner
                    y: panelBackground.height
                    radiusX: panelBackground.corner
                    radiusY: panelBackground.corner
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: panelBackground.bodyRight - panelBackground.corner; y: panelBackground.height }
                PathArc {
                    x: panelBackground.bodyRight
                    y: panelBackground.height - panelBackground.corner
                    radiusX: panelBackground.corner
                    radiusY: panelBackground.corner
                    direction: PathArc.Counterclockwise
                }
                PathLine {
                    x: panelBackground.bodyRight
                    y: root.rightConnector ? root.connectorWidth : 0
                }
                PathArc {
                    x: root.rightConnector ? panelBackground.width : panelBackground.bodyRight
                    y: 0
                    radiusX: root.rightConnector ? root.cornerRadius : 0.01
                    radiusY: root.rightConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: panelBackground.bodyLeft; y: 0 }
            }
        }

        Item {
            id: keyHandler
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down) {
                    root.selectedIndex = Math.min(root.entries.length - 1, root.selectedIndex + 1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Up) {
                    root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.activate(root.entries[root.selectedIndex])
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    root.playCloseAnimation()
                    event.accepted = true
                }
            }

            Column {
                id: menuColumn
                anchors {
                    top: parent.top
                    bottom: parent.bottom
                    left: parent.left
                    right: parent.right
                    topMargin: 8
                    bottomMargin: 8
                    leftMargin: 8 + (root.leftConnector ? root.connectorWidth : 0)
                    rightMargin: 8 + (root.rightConnector ? root.connectorWidth : 0)
                }
                spacing: 2

                Repeater {
                    model: root.entries

                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        width: menuColumn.width
                        height: 34
                        radius: root.settings.dashboardCardRadius
                        color: index === root.selectedIndex || entryMouse.containsMouse
                            ? root.colors.surface1 : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 10

                            Text {
                                Layout.preferredWidth: 20
                                Layout.alignment: Qt.AlignVCenter
                                text: modelData.icon
                                horizontalAlignment: Text.AlignHCenter
                                font.family: "Symbols Nerd Font Mono"
                                font.pixelSize: 15
                                color: index === root.selectedIndex || entryMouse.containsMouse
                                    ? root.colors.base : root.colors.text
                            }
                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: modelData.label
                                font.family: root.settings.fontFamily
                                font.pixelSize: 10
                                color: index === root.selectedIndex || entryMouse.containsMouse
                                    ? root.colors.base : root.colors.text
                            }
                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "›"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 14
                                color: index === root.selectedIndex || entryMouse.containsMouse
                                    ? root.colors.base : root.colors.subtext
                            }
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: root.activate(modelData)
                        }
                    }
                }
            }
        }
    }

    NumberAnimation {
        id: openAnimation
        target: slideTransform
        property: "y"
        to: 0
        duration: root.settings.openDuration
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: closeAnimation
        target: slideTransform
        property: "y"
        to: root.barAtBottom ? root.height : -root.height
        duration: root.settings.closeDuration
        easing.type: Easing.InCubic
        onFinished: {
            if (root.pendingTarget !== "") {
                const target = root.pendingTarget
                root.pendingTarget = ""
                root.targetRequested(target)
            }
            // Il pulsante proprietario scarica il Loader dopo questo segnale.
            root.closeAnimationFinished()
        }
    }
}
