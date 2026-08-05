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
    property var history: []
    property int loadedLimit: 20
    property bool hasMore: false

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property var results: {
        const needle = search.text.trim().toLowerCase()
        return needle ? history.filter(entry => entry.preview.toLowerCase().includes(needle)) : history
    }
    readonly property var gridEntries: root.hasMore
        ? root.results.concat([{ isMore: true }]) : root.results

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
        loadedLimit = 20
        history = []
        hasMore = false
        historyProc.running = true
        Qt.callLater(() => {
            search.forceActiveFocus()
            resetAnimation.restart()
            openAnimation.restart()
        })
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }
    function copy(entry) {
        if (!entry || !/^\d+$/.test(entry.id)) return
        copyProc.command = ["sh", "-c", "cliphist decode " + entry.id + " | wl-copy"]
        copyProc.running = true
        close()
    }
    function activateSelected() {
        const entry = gridEntries[selectedIndex]
        if (!entry) return
        if (entry.isMore === true) loadMore()
        else copy(entry)
    }
    function loadMore() {
        if (historyProc.running || !hasMore) return
        loadedLimit += 20
        history = []
        hasMore = false
        historyProc.running = true
    }

    onResultsChanged: selectedIndex = Math.min(selectedIndex, Math.max(0, results.length - 1))

    Process {
        id: historyProc
        // Una voce extra permette di sapere se mostrare il pulsante More.
        command: ["sh", "-c", "i=0; cliphist list | head -n " + (root.loadedLimit + 1) + " | while IFS='\t' read -r id preview; do case \"$preview\" in '[[ binary data'*) cliphist decode \"$id\" > \"/tmp/quickshell-clipboard-preview-$i\";; esac; printf '%s\\t%s\\n' \"$id\" \"$preview\"; i=$((i + 1)); done"]
        stdout: SplitParser {
            onRead: line => {
                const separator = line.indexOf("\t")
                if (separator < 1) return
                if (root.history.length >= root.loadedLimit) {
                    root.hasMore = true
                    return
                }

                const preview = line.slice(separator + 1)
                const previewIndex = root.history.length
                root.history = root.history.concat([{
                    id: line.slice(0, separator),
                    preview: preview,
                    binary: preview.startsWith("[[ binary data"),
                    isImage: /^\[\[ binary data.*\b(png|jpe?g|webp|gif|bmp)\b/i.test(preview),
                    previewPath: "file:///tmp/quickshell-clipboard-preview-" + previewIndex
                }])
            }
        }
    }
    Process { id: copyProc }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:clipboard:primary" : "shell:clipboard:extra"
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
                origin.x: card.width / 2; origin.y: card.height / 2
                xScale: 0.18; yScale: 0.06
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
                        anchors {
                            left: parent.left
                            leftMargin: 15
                            verticalCenter: parent.verticalCenter
                            verticalCenterOffset: -1
                        }
                        text: "▣"
                        font.pixelSize: 17
                        color: root.colors.surface1
                    }
                    TextInput {
                        id: search
                        anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        clip: true
                        color: root.colors.text
                        selectionColor: root.colors.accent
                        selectedTextColor: root.colors.base
                        font.family: root.settings.fontFamily; font.pixelSize: 14
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Down) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.min(root.gridEntries.length - 1, root.selectedIndex + 3); event.accepted = true
                            } else if (event.key === Qt.Key_Up) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.max(0, root.selectedIndex - 3); event.accepted = true
                            } else if (event.key === Qt.Key_Right) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.min(root.gridEntries.length - 1, root.selectedIndex + 1); event.accepted = true
                            } else if (event.key === Qt.Key_Left) {
                                root.keyboardNavigationActive = true
                                root.selectedIndex = Math.max(0, root.selectedIndex - 1); event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.activateSelected(); event.accepted = true
                            } else if (event.key === Qt.Key_Escape) {
                                root.close(); event.accepted = true
                            }
                        }
                        Text { visible: search.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: "Cerca negli appunti…"; font: search.font; color: root.colors.subtext }
                    }
                }

                GridView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.gridEntries
                    currentIndex: root.selectedIndex
                    highlightMoveDuration: 70
                    cellWidth: width / 3
                    cellHeight: cellWidth

                    NumberAnimation {
                        id: resetAnimation
                        target: historyList; property: "contentY"; to: 0
                        duration: root.settings.launcherAnimations ? root.settings.launcherListResetDuration : 0
                        easing.type: Easing.OutCubic
                    }

                    delegate: Rectangle {
                        id: clipRow
                        required property int index
                        required property var modelData
                        width: GridView.view.cellWidth - 5
                        height: GridView.view.cellHeight - 5
                        radius: 12
                        color: index === root.selectedIndex
                            || (!root.keyboardNavigationActive && rowMouse.containsMouse)
                            ? root.colors.surface1 : root.colors.surface0
                        border.width: index === root.selectedIndex ? 1 : 0
                        border.color: root.colors.accent

                        ClippingRectangle {
                            visible: clipRow.modelData.isMore !== true
                                && clipRow.modelData.isImage === true
                            anchors { fill: parent; margins: 7 }
                            radius: 8
                            color: root.colors.base
                            Image {
                                anchors.fill: parent
                                source: clipRow.modelData.isImage === true
                                    ? clipRow.modelData.previewPath : ""
                                asynchronous: true
                                cache: false
                                sourceSize: Qt.size(width, height)
                                fillMode: Image.PreserveAspectCrop
                            }
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 24
                                color: root.colors.scrim
                                Text {
                                    anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: clipRow.modelData.preview
                                    elide: Text.ElideRight
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 8
                                    color: root.colors.text
                                }
                            }
                        }

                        Column {
                            visible: clipRow.modelData.isMore !== true
                                && clipRow.modelData.isImage !== true
                            anchors { fill: parent; margins: 12 }
                            spacing: 7
                            Text {
                                text: clipRow.modelData.binary ? "▧  Dato binario" : "≡  Testo"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 9
                                color: root.colors.accent
                            }
                            Text {
                                width: parent.width
                                text: clipRow.modelData.preview
                                wrapMode: Text.Wrap
                                maximumLineCount: 5
                                elide: Text.ElideRight
                                font.family: root.settings.fontFamily
                                font.pixelSize: 10
                                lineHeight: 1.15
                                color: root.colors.text
                            }
                        }

                        Column {
                            visible: clipRow.modelData.isMore === true
                            anchors.centerIn: parent
                            spacing: 7

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "+20"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 20
                                font.weight: Font.Medium
                                color: root.colors.accent
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "More"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 10
                                color: root.colors.text
                            }
                        }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.handlePointerEvent(rowMouse, index)
                            onPositionChanged: root.handlePointerEvent(rowMouse, index)
                            onClicked: {
                                if (clipRow.modelData.isMore === true) root.loadMore()
                                else root.copy(clipRow.modelData)
                            }
                        }
                    }
                    Text { visible: root.results.length === 0; anchors.centerIn: parent; text: "Cronologia vuota"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.subtext }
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
