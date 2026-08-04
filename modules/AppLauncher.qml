import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

Scope {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property bool opened: false
    property bool closing: false

    function toggle() {
        if (opened) close()
        else open()
    }

    function open() {
        closing = false
        opened = true
        search.text = ""
        selectedIndex = 0
        Qt.callLater(() => {
            search.forceActiveFocus()
            listResetAnimation.restart()
            openAnimation.restart()
        })
    }

    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }

    function launch(entry) {
        if (!entry) return
        entry.execute()
        close()
    }

    property int selectedIndex: 0
    readonly property var applications: {
        DesktopEntries.applications.values.length
        const needle = search.text.trim().toLowerCase()
        const entries = DesktopEntries.applications.values
            .filter(entry => !entry.noDisplay)
            .filter(entry => {
                if (!needle) return true
                return ((entry.name || "") + " " + (entry.genericName || "") + " "
                    + (entry.comment || "") + " " + (entry.keywords || []).join(" "))
                    .toLowerCase().includes(needle)
            })
        entries.sort((a, b) => (a.name || "").localeCompare(b.name || ""))
        return entries
    }

    onApplicationsChanged: selectedIndex = Math.min(selectedIndex, Math.max(0, applications.length - 1))

    PanelWindow {
        id: window
        visible: root.opened
        screen: Quickshell.screens[root.monitorIndex]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: root.monitorIndex === 0
            ? "shell:launcher:primary" : "shell:launcher:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: root.settings.launcherWidth
            height: root.settings.launcherHeight
            radius: root.settings.launcherRadius
            color: root.colors.glass
            border.width: 1
            border.color: root.colors.glassBorder
            opacity: 0
            transform: Scale {
                id: dropScale
                origin.x: card.width / 2
                origin.y: card.height / 2
                xScale: 0.18
                yScale: 0.06
            }

            MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: 18 }
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: 14
                    color: root.colors.surface0
                    border.width: search.activeFocus ? 1 : 0
                    border.color: root.colors.accent

                    Text {
                        anchors { left: parent.left; leftMargin: 15; verticalCenter: parent.verticalCenter }
                        text: "⌕"
                        font.pixelSize: 22
                        color: root.colors.accent
                    }
                    TextInput {
                        id: search
                        anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        clip: true
                        color: root.colors.text
                        selectionColor: root.colors.accent
                        selectedTextColor: root.colors.base
                        font.family: root.settings.fontFamily
                        font.pixelSize: 14
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Down) {
                                root.selectedIndex = Math.min(root.applications.length - 1, root.selectedIndex + 1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Up) {
                                root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.launch(root.applications[root.selectedIndex])
                                event.accepted = true
                            } else if (event.key === Qt.Key_Escape) {
                                root.close()
                                event.accepted = true
                            }
                        }
                        Text {
                            visible: search.text.length === 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Cerca un'applicazione…"
                            font: search.font
                            color: root.colors.subtext
                        }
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
                    highlightMoveDuration: 70

                    NumberAnimation {
                        id: listResetAnimation
                        target: appList
                        property: "contentY"
                        to: 0
                        duration: root.settings.launcherAnimations
                            ? root.settings.launcherListResetDuration : 0
                        easing.type: Easing.OutCubic
                    }

                    delegate: Rectangle {
                            id: appRow
                            required property int index
                            required property var modelData
                            width: ListView.view.width
                            height: root.settings.launcherRowHeight
                            radius: 10
                            color: index === root.selectedIndex || appMouse.containsMouse
                                ? root.colors.surface1 : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }

                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                spacing: 10
                                IconImage {
                                    Layout.preferredWidth: 24; Layout.preferredHeight: 24
                                    source: "image://icon/" + (appRow.modelData.icon || "application-x-executable")
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: appRow.modelData.name || appRow.modelData.id; font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: root.colors.text }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: appRow.modelData.genericName || appRow.modelData.comment || ""; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.subtext }
                                }
                            }
                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.selectedIndex = index
                                onClicked: root.launch(appRow.modelData)
                            }
                    }

                    Text {
                        visible: root.applications.length === 0
                        anchors.centerIn: parent
                            text: "Nessuna applicazione trovata"
                        font.family: root.settings.fontFamily; font.pixelSize: 11
                        color: root.colors.subtext
                    }
                }
            }
        }

        ParallelAnimation {
            id: openAnimation
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: root.settings.launcherAnimations ? Math.min(180, root.settings.launcherOpenDuration) : 0 }
            NumberAnimation { target: dropScale; property: "xScale"; from: 0.18; to: 1; duration: root.settings.launcherAnimations ? root.settings.launcherOpenDuration : 0; easing.type: Easing.OutBack }
            NumberAnimation { target: dropScale; property: "yScale"; from: 0.06; to: 1; duration: root.settings.launcherAnimations ? root.settings.launcherDropDuration : 0; easing.type: Easing.OutElastic; easing.amplitude: 0.7; easing.period: 0.45 }
        }

        ParallelAnimation {
            id: closeAnimation
            NumberAnimation { target: card; property: "opacity"; to: 0; duration: root.settings.launcherAnimations ? Math.min(140, root.settings.launcherCloseDuration) : 0 }
            NumberAnimation { target: dropScale; property: "xScale"; to: 0.2; duration: root.settings.launcherAnimations ? root.settings.launcherCloseDuration : 0; easing.type: Easing.InCubic }
            NumberAnimation { target: dropScale; property: "yScale"; to: 0.05; duration: root.settings.launcherAnimations ? root.settings.launcherCloseDuration : 0; easing.type: Easing.InCubic }
            onFinished: {
                root.opened = false
                root.closing = false
            }
        }
    }
}
