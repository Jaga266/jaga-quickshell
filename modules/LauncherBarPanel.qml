import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    clip: true
    required property var colors
    required property var settings
    property string panelPosition: "center"
    signal closeRequested()
    signal closeAnimationFinished()

    readonly property var applications: {
        DesktopEntries.applications.values.length
        const needle = search.text.trim().toLowerCase()
        const result = DesktopEntries.applications.values
            .filter(entry => !entry.noDisplay)
            .filter(entry => ((entry.name || "") + " " + (entry.genericName || "") + " "
                + (entry.comment || "")).toLowerCase().includes(needle))
        result.sort((a, b) => (a.name || "").localeCompare(b.name || ""))
        return result
    }
    property int selectedIndex: 0
    property bool keyboardNavigationActive: false
    readonly property int cornerRadius: root.settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property bool leftConnector: root.panelPosition !== "left"
    readonly property bool rightConnector: root.panelPosition !== "right"

    function prepareOpenAnimation() {
        closeAnim.stop()
        openAnim.stop()
        slideTransform.y = root.settings.barAtBottom ? root.height : -root.height
        search.text = ""
        selectedIndex = 0
    }
    function playOpenAnimation() {
        root.prepareOpenAnimation()
        openAnim.start()
    }
    function playCloseAnimation() {
        openAnim.stop()
        closeAnim.stop()
        closeAnim.start()
    }
    function launch(entry) {
        if (!entry) return
        entry.execute()
        root.closeRequested()
    }

    Rectangle {
        id: slidingContent
        anchors.fill: parent
        color: "transparent"
        transform: [
            Translate { id: slideTransform }
        ]
        Shape {
            id: panelBackground
            anchors.fill: parent
            antialiasing: true
            transform: Scale { origin.y: panelBackground.height / 2; yScale: root.settings.barAtBottom ? -1 : 1 }
            readonly property real bodyLeft: root.leftConnector ? root.connectorWidth : 0
            readonly property real bodyRight: width - (root.rightConnector ? root.connectorWidth : 0)
            ShapePath {
                fillColor: root.colors.glass
                strokeColor: root.colors.glassBorder
                strokeWidth: 1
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
                PathLine { x: panelBackground.bodyLeft; y: panelBackground.height - root.cornerRadius }
                PathArc {
                    x: panelBackground.bodyLeft + root.cornerRadius
                    y: panelBackground.height
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: panelBackground.bodyRight - root.cornerRadius; y: panelBackground.height }
                PathArc {
                    x: panelBackground.bodyRight
                    y: panelBackground.height - root.cornerRadius
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: panelBackground.bodyRight; y: root.rightConnector ? root.connectorWidth : 0 }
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
        MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

        ColumnLayout {
            anchors {
                fill: parent
                topMargin: 18
                bottomMargin: 18
                leftMargin: 18 + (root.leftConnector ? root.connectorWidth : 0)
                rightMargin: 18 + (root.rightConnector ? root.connectorWidth : 0)
            }
            spacing: 12
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 42
                radius: 12
                color: "transparent"
                border.width: search.activeFocus ? 1 : 0
                border.color: root.colors.surface1
                Text {
                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                    text: "⌕"
                    font.pixelSize: 20
                    color: root.colors.surface1
                }
                TextInput {
                    id: search
                    anchors { left: parent.left; right: parent.right; leftMargin: 44; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    color: root.colors.text
                    selectionColor: root.colors.accent
                    selectedTextColor: root.colors.base
                    font.family: root.settings.fontFamily
                    font.pixelSize: 12
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down) {
                            root.keyboardNavigationActive = true
                            root.selectedIndex = Math.min(root.applications.length - 1, root.selectedIndex + 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            root.keyboardNavigationActive = true
                            root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.launch(root.applications[root.selectedIndex]); event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.closeRequested(); event.accepted = true
                        }
                    }
                    Text { visible: search.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: "Cerca un'applicazione…"; font: search.font; color: root.colors.subtext }
                }
            }
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 5
                model: root.applications
                currentIndex: root.selectedIndex
                WheelHandler {
                    blocking: true
                    onWheel: event => {
                        if (appList.contentHeight <= appList.height) return
                        const maximum = appList.contentHeight - appList.height
                        const delta = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y
                        appList.contentY = Math.max(0, Math.min(maximum, appList.contentY - delta))
                        event.accepted = true
                    }
                }
                delegate: Rectangle {
                    id: appRow
                    required property int index
                    required property var modelData
                    readonly property bool hasIcon: Boolean(modelData.icon && modelData.icon.length > 0)
                    width: ListView.view.width
                    height: root.settings.launcherRowHeight
                    radius: 10
                    color: index === root.selectedIndex ? root.colors.surface1 : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 10
                        Item {
                            Layout.preferredWidth: 24; Layout.preferredHeight: 24
                            Layout.alignment: Qt.AlignVCenter
                            IconImage {
                                id: appIcon
                                anchors.fill: parent
                                visible: appRow.hasIcon && status === Image.Ready
                                source: "image://icon/" + appRow.modelData.icon
                            }
                            Rectangle {
                                anchors.fill: parent
                                visible: !appRow.hasIcon || appIcon.status !== Image.Ready
                                radius: 6
                                color: root.colors.glassHover
                                Text {
                                    anchors.centerIn: parent
                                    text: "?"
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 12
                                    color: root.colors.subtext
                                }
                            }
                        }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight; text: appRow.modelData.name || appRow.modelData.id; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text }
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.selectedIndex = index; onClicked: root.launch(appRow.modelData) }
                }
                Text { visible: root.applications.length === 0; anchors.centerIn: parent; text: "Nessuna applicazione trovata"; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
            }
        }
    }

    NumberAnimation {
        id: openAnim
        target: slideTransform
        property: "y"
        to: 0
        duration: root.settings.launcherAnimations ? root.settings.launcherOpenDuration : 0
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: closeAnim
        target: slideTransform
        property: "y"
        to: root.settings.barAtBottom ? root.height : -root.height
        duration: root.settings.launcherAnimations ? root.settings.launcherCloseDuration : 0
        easing.type: Easing.InCubic
        onFinished: root.closeAnimationFinished()
    }
}
