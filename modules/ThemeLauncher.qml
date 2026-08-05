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
    property bool keyboardNavigationActive: false
    property real pointerSceneX: NaN
    property real pointerSceneY: NaN
    property int selectedIndex: 0
    property var themes: []

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property var results: {
        const needle = search.text.trim().toLowerCase()
        return needle ? themes.filter(theme => theme.name.toLowerCase().includes(needle)) : themes
    }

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
        opened = true
        search.text = ""
        selectedIndex = 0
        keyboardNavigationActive = false
        pointerSceneX = NaN
        pointerSceneY = NaN
        themes = []
        listProc.running = true
        Qt.callLater(() => {
            search.forceActiveFocus()
            grid.contentY = 0
            openAnimation.restart()
        })
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }
    function applyTheme(theme) {
        if (!theme || !theme.name) return
        Quickshell.execDetached(["/home/jaga/.config/script/themes/theme.sh", "set", theme.name])
        close()
    }

    onResultsChanged: selectedIndex = Math.min(selectedIndex, Math.max(0, results.length - 1))

    Process {
        id: listProc
        command: ["sh", "-c", "'/home/jaga/.config/script/themes/theme.sh' list | while IFS= read -r name; do preview=''; for ext in png jpg jpeg; do file=\"$HOME/.cache/thumbnails/wal_selector/$name.$ext\"; if [ -f \"$file\" ]; then preview=$file; break; fi; done; printf '%s\\t%s\\n' \"$name\" \"$preview\"; done"]
        stdout: SplitParser {
            onRead: line => {
                const separator = line.indexOf("\t")
                if (separator < 1) return
                const path = line.slice(separator + 1)
                root.themes = root.themes.concat([{
                    name: line.slice(0, separator),
                    preview: path ? "file://" + path : ""
                }])
            }
        }
    }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:theme:primary" : "shell:theme:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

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
                    color: "transparent"
                    border.width: search.activeFocus ? 1 : 0
                    border.color: root.colors.surface1

                    Text {
                        anchors { left: parent.left; leftMargin: 15; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                        text: "◈"
                        font.pixelSize: 18
                        color: root.colors.surface1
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
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.min(root.results.length - 1, root.selectedIndex + 3); event.accepted = true
                            } else if (event.key === Qt.Key_Up) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.max(0, root.selectedIndex - 3); event.accepted = true
                            } else if (event.key === Qt.Key_Right) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.min(root.results.length - 1, root.selectedIndex + 1); event.accepted = true
                            } else if (event.key === Qt.Key_Left) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.max(0, root.selectedIndex - 1); event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.applyTheme(root.results[root.selectedIndex]); event.accepted = true
                            } else if (event.key === Qt.Key_Escape) {
                                root.close(); event.accepted = true
                            }
                        }
                        Text {
                            visible: search.text.length === 0
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Cerca un tema…"
                            font: search.font
                            color: root.colors.subtext
                        }
                    }
                }

                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.results
                    currentIndex: root.selectedIndex
                    cellWidth: width / 3
                    cellHeight: cellWidth

                    delegate: Rectangle {
                        id: themeCard
                        required property int index
                        required property var modelData
                        width: GridView.view.cellWidth - 5
                        height: GridView.view.cellHeight - 5
                        radius: 12
                        color: "transparent"

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: 12
                            color: "transparent"
                            Image {
                                anchors.fill: parent
                                source: themeCard.modelData.preview
                                asynchronous: true
                                cache: false
                                sourceSize: Qt.size(width, height)
                                fillMode: Image.PreserveAspectCrop
                            }
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 30
                                color: root.colors.scrim
                                Text {
                                    anchors { left: parent.left; right: parent.right; leftMargin: 9; rightMargin: 9; verticalCenter: parent.verticalCenter }
                                    text: themeCard.modelData.name
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignHCenter
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 9
                                    color: root.colors.text
                                }
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: "transparent"
                            border.width: index === root.selectedIndex ? 2 : 0
                            border.color: root.colors.accent
                        }
                        MouseArea {
                            id: themeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.handlePointerEvent(themeMouse, index)
                            onPositionChanged: root.handlePointerEvent(themeMouse, index)
                            onClicked: root.applyTheme(themeCard.modelData)
                        }
                    }

                    Text {
                        visible: root.results.length === 0
                        anchors.centerIn: parent
                            text: "Nessun tema trovato"
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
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
            onFinished: { root.opened = false; root.closing = false }
        }
    }
}
