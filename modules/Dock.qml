import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Dock adattata dall'implementazione di widgets-collection: ogni delegate
// anima la propria altezza, lasciando da chiuso soltanto la fascia sensibile.
PanelWindow {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property int currentIndex: -1
    property int hoveredItem: -1
    property bool evoked: false
    property bool panelExpanded: !settings.dockAutoHide
    property int pendingIndex: 0
    readonly property var requestedItems: settings.dockItems.split(",")
        .map(value => value.trim()).filter(value => value !== "")

    readonly property var applications: {
        if (!evoked) return []
        DesktopEntries.applications.values.length
        return requestedItems
            .map(value => DesktopEntries.heuristicLookup(value))
            .filter(entry => entry && entry.name && entry.icon && !entry.noDisplay)
    }
    readonly property int itemBreadth: settings.dockIconSize + settings.dockSpacing
    readonly property int panelHeight: settings.dockIconSize + 4
    readonly property int iconRenderSize: Math.ceil(
        settings.dockIconSize * (1 + settings.dockScaleFactor) * 2)
    readonly property real maximumSpacingExpansion: {
        let weight = 1
        for (let distance = 1; distance <= settings.dockFalloff; ++distance)
            weight += 2 * Math.pow(0.55, distance)
        return settings.dockIconSize * settings.dockScaleFactor * weight * 0.5
    }
    readonly property int maximumHeight: Math.max(
        settings.dockIconSize + settings.dockSpacing + settings.dockRevealSize + 8,
        Math.ceil(settings.dockIconSize * (1 + settings.dockScaleFactor)) + 8)

    function expand(startIndex) {
        unloadTimer.stop()
        pendingIndex = Math.max(0, Math.min(requestedItems.length - 1, startIndex))
        currentIndex = pendingIndex
        if (!evoked) {
            evoked = true
            panelExpanded = false
            firstOpenTimer.restart()
            return
        }
        panelExpanded = true
        applyExpandTimer.restart()
    }

    function applyExpansion() {
        for (let i = 0; i < applications.length; ++i) {
            const item = appRepeater.itemAt(i)
            if (item) item.schedule(settings.dockIconSize + settings.dockSpacing, pendingIndex)
        }
    }

    function collapse(startIndex) {
        firstOpenTimer.stop()
        applyExpandTimer.stop()
        currentIndex = -1
        panelExpanded = false
        for (let i = 0; i < applications.length; ++i) {
            const item = appRepeater.itemAt(i)
            if (item) item.schedule(0, startIndex)
        }
        unloadTimer.restart()
    }

    function panelColor() {
        const colors = {
            glass: root.colors.glass,
            surface0: root.colors.surface0,
            surface1: root.colors.surface1,
            accent: root.colors.accent,
            text: root.colors.text,
            blue: root.colors.blue,
            teal: root.colors.teal,
            green: root.colors.green,
            yellow: root.colors.yellow,
            red: root.colors.red
        }
        return colors[root.settings.dockPanelColor] || root.colors.glass
    }

    Timer {
        id: firstOpenTimer
        interval: 16
        repeat: false
        onTriggered: {
            root.panelExpanded = true
            applyExpandTimer.restart()
        }
    }

    Timer {
        id: applyExpandTimer
        interval: 0
        repeat: false
        onTriggered: root.applyExpansion()
    }

    screen: Quickshell.screens[monitorIndex]
    visible: settings.showDock && requestedItems.length > 0
    anchors { bottom: true }
    margins { bottom: 0 }
    implicitWidth: itemBreadth * requestedItems.length
        + settings.dockPanelHorizontalPadding * 2 + maximumSpacingExpansion
    implicitHeight: maximumHeight + settings.dockBottomMargin
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: monitorIndex === 0
        ? "shell:dock:primary" : "shell:dock:extra"

    mask: Region {
        Region { item: dockRow }
        Region { item: panelBackground; intersection: Intersection.Combine }
        Region { item: activationArea; intersection: Intersection.Combine }
    }

    Item {
        id: activationArea
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.settings.dockBottomMargin + root.settings.dockRevealSize

        MouseArea {
            id: activationMouse
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
                const target = Math.max(0, Math.min(root.requestedItems.length - 1,
                    Math.floor((mouseX - root.settings.dockPanelHorizontalPadding
                        - root.maximumSpacingExpansion / 2)
                        / root.itemBreadth)))
                root.expand(target)
            }
            onExited: Qt.callLater(() => {
                if (root.settings.dockAutoHide && root.hoveredItem < 0
                        && !panelHover.hovered)
                    root.collapse(root.currentIndex < 0 ? 0 : root.currentIndex)
            })
        }
    }

    Timer {
        id: unloadTimer
        interval: root.settings.dockAnimationDuration
            + root.requestedItems.length * root.settings.dockSequentialDelay + 40
        repeat: false
        onTriggered: {
            if (root.hoveredItem < 0 && !activationMouse.containsMouse
                    && !panelHover.hovered)
                root.evoked = false
        }
    }

    Component.onCompleted: {
        if (!settings.dockAutoHide) evoked = true
    }
    Connections {
        target: root.settings
        function onDockAutoHideChanged() {
            if (root.settings.dockAutoHide) root.collapse(Math.max(0, root.currentIndex))
            else {
                root.evoked = true
                Qt.callLater(() => root.expand(Math.floor(root.requestedItems.length / 2)))
            }
        }
    }

    Rectangle {
        id: panelBackground
        visible: root.evoked
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            bottomMargin: 0
        }
        height: root.panelExpanded ? root.panelHeight : root.settings.dockRevealSize
        radius: 0
        color: "transparent"
        border.width: 0
        opacity: root.panelExpanded ? 1 : 0

        HoverHandler {
            id: panelHover
            onHoveredChanged: {
                if (hovered) {
                    unloadTimer.stop()
                    if (!root.evoked) root.expand(Math.max(0, root.currentIndex))
                } else if (root.settings.dockAutoHide) {
                    Qt.callLater(() => {
                        if (root.hoveredItem < 0 && !activationMouse.containsMouse)
                            root.collapse(root.currentIndex < 0 ? 0 : root.currentIndex)
                    })
                }
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: root.settings.dockAnimationDuration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: root.settings.dockAnimationDuration }
        }
    }

    Rectangle {
        id: dockUnderline
        visible: root.settings.dockPanelBackground && root.panelExpanded
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: root.settings.dockPanelBottomMargin
        }
        width: Math.max(1, dockRow.width * root.settings.dockPanelWidth)
        height: root.settings.dockPanelThickness
        radius: Math.min(height / 2, root.settings.dockPanelRadius)
        color: {
            const selected = root.panelColor()
            return Qt.rgba(selected.r, selected.g, selected.b, root.settings.dockPanelOpacity)
        }
        opacity: root.panelExpanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.settings.dockAnimationDuration } }
    }

    Row {
        id: dockRow
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: root.settings.dockBottomMargin
        }
        spacing: 0

        Repeater {
            id: appRepeater
            model: root.applications
            onItemAdded: (itemIndex, item) => {
                if (root.panelExpanded)
                    item.schedule(root.settings.dockIconSize + root.settings.dockSpacing,
                        root.pendingIndex)
            }

            delegate: Item {
                id: dockItem
                required property int index
                required property var modelData
                property int expandedHeight: root.panelExpanded || !root.settings.dockAutoHide
                    ? root.settings.dockIconSize + root.settings.dockSpacing : 0
                readonly property real pseudoScale: {
                    if (root.currentIndex < 0) return 0
                    const distance = Math.abs(index - root.currentIndex)
                    if (distance > root.settings.dockFalloff) return 0
                    return root.settings.dockScaleFactor * Math.pow(0.55, distance)
                }

                width: root.itemBreadth
                    + root.settings.dockIconSize * pseudoScale * 0.5
                height: root.settings.dockRevealSize
                    + (root.settings.dockAutoHide ? expandedHeight
                        : root.settings.dockIconSize + root.settings.dockSpacing)

                function schedule(targetHeight, originIndex) {
                    changeTimer.stop()
                    changeTimer.targetHeight = targetHeight
                    changeTimer.interval = Math.abs(index - originIndex)
                        * root.settings.dockSequentialDelay
                    changeTimer.start()
                }

                Timer {
                    id: changeTimer
                    property int targetHeight: 0
                    repeat: false
                    onTriggered: dockItem.expandedHeight = targetHeight
                }

                Item {
                    width: root.settings.dockIconSize
                    height: dockItem.height
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }

                    Rectangle {
                        id: iconCard
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            top: parent.top
                            topMargin: root.settings.dockRevealSize
                                + root.settings.dockSpacing
                        }
                        width: root.settings.dockIconSize
                        height: width
                        radius: root.settings.dockIconRadius
                        // Disattivato per evitare il bordo chiaro premoltiplicato
                        // sui pixel trasparenti della card glass.
                        antialiasing: false
                        color: root.settings.dockIconBackground
                            ? (itemMouse.containsMouse ? root.colors.glassHover : root.colors.glass)
                            : "transparent"
                        border.width: itemMouse.pressed ? 1 : 0
                        border.color: root.colors.accent
                        scale: (root.currentIndex === dockItem.index
                            ? 1 + root.settings.dockScaleFactor : 1)
                            * (itemMouse.pressed ? 0.92 : 1)
                        transformOrigin: Item.Bottom

                        Behavior on scale {
                            NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
                        }

                        IconImage {
                            anchors { fill: parent; margins: root.settings.dockIconBackground ? 5 : 1 }
                            source: Quickshell.iconPath(dockItem.modelData.icon)
                            backer.sourceSize.width: root.iconRenderSize
                            backer.sourceSize.height: root.iconRenderSize
                            backer.smooth: true
                            mipmap: true
                            antialiasing: true
                        }
                    }

                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: dockItem.expandedHeight > 0
                        ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onEntered: {
                        root.hoveredItem = dockItem.index
                        root.currentIndex = dockItem.index
                        if (root.settings.dockAutoHide) root.expand(dockItem.index)
                    }
                    onExited: {
                        if (root.hoveredItem === dockItem.index) root.hoveredItem = -1
                        Qt.callLater(() => {
                            if (root.hoveredItem < 0) {
                                if (panelHover.hovered || activationMouse.containsMouse) {
                                    root.currentIndex = -1
                                } else if (root.settings.dockAutoHide) {
                                    root.collapse(dockItem.index)
                                } else {
                                    root.currentIndex = -1
                                }
                            }
                        })
                    }
                    onClicked: if (dockItem.expandedHeight > 0) dockItem.modelData.execute()
                }

                Behavior on height {
                    NumberAnimation {
                        duration: root.settings.dockAnimationDuration
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on width {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
                }
            }
        }
    }
}
