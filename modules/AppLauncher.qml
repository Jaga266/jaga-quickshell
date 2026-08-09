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
    readonly property real usageHalfLifeMs: 14 * 24 * 60 * 60 * 1000

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    function usageRecords() {
        try {
            return JSON.parse(settings.launcherUsageData || "{}")
        } catch (error) {
            console.warn("AppLauncher: archivio utilizzi non valido", error)
            return {}
        }
    }

    function usageKey(entry) {
        return entry ? (entry.id || entry.name || "") : ""
    }

    function usageScore(entry, records, now) {
        const record = records[usageKey(entry)]
        if (!record || !Number.isFinite(record.score) || !Number.isFinite(record.lastUsed))
            return 0
        const elapsed = Math.max(0, now - record.lastUsed)
        return record.score * Math.pow(0.5, elapsed / usageHalfLifeMs)
    }

    function recordUsage(entry) {
        const key = usageKey(entry)
        if (!key) return
        const now = Date.now()
        const records = usageRecords()
        records[key] = {
            score: usageScore(entry, records, now) + 1,
            lastUsed: now
        }
        settings.launcherUsageData = JSON.stringify(records)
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

    function toggle() {
        if (opened) close()
        else open()
    }

    function open() {
        screenSelector.selectFocusedScreen()
        closing = false
        opened = true
        search.text = ""
        selectedIndex = 0
        keyboardNavigationActive = false
        pointerSceneX = NaN
        pointerSceneY = NaN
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
        recordUsage(entry)
        entry.execute()
        close()
    }

    property int selectedIndex: 0
    readonly property var applications: {
        DesktopEntries.applications.values.length
        root.settings.launcherUsageData
        const needle = search.text.trim().toLowerCase()
        const usage = root.usageRecords()
        const now = Date.now()
        const entries = DesktopEntries.applications.values
            .filter(entry => !entry.noDisplay)
            .filter(entry => {
                if (!needle) return true
                return ((entry.name || "") + " " + (entry.genericName || "") + " "
                    + (entry.comment || "") + " " + (entry.keywords || []).join(" "))
                    .toLowerCase().includes(needle)
            })
        entries.sort((a, b) => {
            const scoreDifference = root.usageScore(b, usage, now)
                - root.usageScore(a, usage, now)
            if (Math.abs(scoreDifference) > 0.000001) return scoreDifference
            return (a.name || "").localeCompare(b.name || "")
        })
        return entries
    }

    onApplicationsChanged: selectedIndex = Math.min(selectedIndex, Math.max(0, applications.length - 1))

    PanelWindow {
        id: window
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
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
                    color: "transparent"
                    border.width: search.activeFocus ? 1 : 0
                    border.color: root.colors.text

                    Text {
                        anchors { left: parent.left; leftMargin: 15; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                        text: "⌕"
                        font.pixelSize: 22
                    color: root.colors.text
                    }
                    TextInput {
                        id: search
                        anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        clip: true
                        color: root.colors.text
                        selectionColor: root.colors.text
                        selectedTextColor: root.colors.base
                        font.family: root.settings.fontFamily
                        font.pixelSize: 14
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

                    // Keep the launcher list as the only wheel target.  This
                    // prevents the wheel event from reaching an underlying
                    // Flickable when the launcher is opened over another
                    // scrollable surface.
                    WheelHandler {
                        blocking: true
                        onWheel: event => {
                            if (appList.contentHeight <= appList.height) return
                            const maximum = appList.contentHeight - appList.height
                            const delta = event.pixelDelta.y !== 0
                                ? event.pixelDelta.y : event.angleDelta.y
                            appList.contentY = Math.max(0, Math.min(maximum,
                                appList.contentY - delta))
                            event.accepted = true
                        }
                    }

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
                            readonly property bool hasIcon: Boolean(modelData.icon && modelData.icon.length > 0)
                            width: ListView.view.width
                            height: root.settings.launcherRowHeight
                            radius: 10
color: index === root.selectedIndex
                                || (!root.keyboardNavigationActive && appMouse.containsMouse)
                                ? root.colors.text : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }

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
                                            color: root.colors.text
                                        }
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: appRow.modelData.name || appRow.modelData.id; font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: appRow.color === root.colors.text ? root.colors.base : root.colors.text }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: appRow.modelData.genericName || appRow.modelData.comment || ""; font.family: root.settings.fontFamily; font.pixelSize: 8; color: appRow.color === root.colors.text ? root.colors.base : root.colors.subtext }
                                }
                            }
                            MouseArea {
                                id: appMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.handlePointerEvent(appMouse, index)
                                onPositionChanged: root.handlePointerEvent(appMouse, index)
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
