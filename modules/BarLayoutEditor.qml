import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Item {
    id: root
    required property var colors
    required property var settings
    property var activeDrag: null
    property string activeDragOrigin: ""
    property bool innerScrollActive: false
    implicitHeight: 276

    readonly property var zones: [
        { key: "left", label: "Sinistra", propertyName: "barLeftItems" },
        { key: "center", label: "Centro", propertyName: "barCenterItems" },
        { key: "right", label: "Destra", propertyName: "barRightItems" }
    ]
    readonly property var labels: ({
        workspaces: "Workspace",
        launcher: "Launcher",
        tray: "System tray",
        clock: "Orologio",
        dashboard: "Dashboard",
        themes: "Temi",
        power: "Spegnimento",
        menu: "Menu generale",
        nowPlaying: "Now playing",
        cpuUsage: "Uso CPU",
        ramUsage: "Uso RAM",
        bluetooth: "Bluetooth",
        audio: "Audio",
        notifications: "Notifiche"
    })
    readonly property var allItems: [
        "workspaces", "launcher", "tray", "clock", "dashboard",
        "themes", "power", "menu", "nowPlaying", "cpuUsage", "ramUsage",
        "bluetooth", "audio", "notifications"
    ]
    readonly property var icons: ({
        workspaces: "󰍹",
        launcher: "󰀻",
        tray: "󰇙",
        clock: "󰥔",
        dashboard: "󰕮",
        themes: "󰏘",
        power: "󰐥",
        menu: "󰍜",
        nowPlaying: "󰎈",
        cpuUsage: "󰍛",
        ramUsage: "󰘚",
        bluetooth: "󰂯",
        audio: "󰕾",
        notifications: "󰂚"
    })
    readonly property var unusedItems: allItems.filter(item =>
        !items(settings.barLeftItems).includes(item)
        && !items(settings.barCenterItems).includes(item)
        && !items(settings.barRightItems).includes(item))

    function items(value) {
        return value.split(",").map(item => item.trim()).filter(item => item !== "")
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 9

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Layout barra"
                font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold
                color: root.colors.text
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "trascina i widget tra le zone"
                font.family: root.settings.fontFamily; font.pixelSize: 8
                color: root.colors.subtext
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 174
            spacing: 8

            Repeater {
                model: root.zones
                delegate: Rectangle {
                    id: zoneCard
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: (zoneDrop.containsDrag || zoneOuterDrop.containsDrag)
                        ? root.colors.surface1 : root.colors.glass
                    border.width: (zoneDrop.containsDrag || zoneOuterDrop.containsDrag) ? 1 : 0
                    border.color: root.colors.glassBorder

                    Text {
                        anchors { top: parent.top; left: parent.left; topMargin: 10; leftMargin: 11 }
                        text: zoneCard.modelData.label
                        font.family: root.settings.fontFamily; font.pixelSize: 9; font.weight: Font.Medium
                        color: root.colors.text
                    }

                    Flickable {
                        id: zoneFlick
                        z: 1
                        anchors { top: parent.top; topMargin: 34; bottom: parent.bottom; bottomMargin: 7; left: parent.left; right: parent.right; leftMargin: 7; rightMargin: 7 }
                        clip: root.activeDrag === null
                        contentWidth: width
                        contentHeight: chipColumn.implicitHeight
                        interactive: root.activeDrag === null && contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        WheelHandler {
                            blocking: true
                            onWheel: event => {
                                if (zoneFlick.contentHeight <= zoneFlick.height) return
                                const maximum = zoneFlick.contentHeight - zoneFlick.height
                                zoneFlick.contentY = Math.max(0, Math.min(maximum,
                                    zoneFlick.contentY - event.angleDelta.y))
                                event.accepted = true
                            }
                        }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered) root.innerScrollActive = zoneFlick.contentHeight > zoneFlick.height
                                else if (root.innerScrollActive) root.innerScrollActive = false
                            }
                        }

                        DropArea {
                            id: zoneDrop
                            z: 0
                            anchors.fill: parent
                            onDropped: drop => {
                                if (drop.source && drop.source.itemKey) {
                                    drop.source.dropAccepted = true
                                    drop.acceptProposedAction()
                                    root.settings.moveBarItem(drop.source.itemKey, zoneCard.modelData.key, "")
                                }
                            }
                        }

                        Column {
                            id: chipColumn
                            z: 1
                            width: zoneFlick.width
                            spacing: 5

                            Repeater {
                                model: root.items(root.settings[zoneCard.modelData.propertyName])
                                delegate: Rectangle {
                                    id: chip
                                    required property string modelData
                                    property string itemKey: modelData
                                    property bool dropAccepted: false
                                    property real dragStartX: 0
                                    property real dragStartY: 0
                                    width: chipColumn.width
                                    height: 24
                                    radius: 7
                                    color: chipMouse.containsMouse || Drag.active
                                        ? root.colors.surface1 : root.colors.glassHover
                                    border.width: Drag.active || chipDrop.containsDrag ? 1 : 0
                                    border.color: root.colors.glassBorder
                                    z: Drag.active ? 100 : 1

                                    Drag.active: chipMouse.drag.active
                                    Drag.source: chip
                                    Drag.hotSpot.x: width / 2
                                    Drag.hotSpot.y: height / 2

                                    RowLayout {
                                        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                                        spacing: 7
                                        Text { Layout.alignment: Qt.AlignVCenter; text: "⠿"; font.pixelSize: 10; color: root.colors.subtext }
                                        Text { Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: 14; horizontalAlignment: Text.AlignHCenter; text: root.icons[chip.itemKey] || "·"; font.family: "FiraCode Nerd Font Mono"; font.pixelSize: 11; color: root.colors.text }
                                        Text { Layout.alignment: Qt.AlignVCenter; text: root.labels[chip.itemKey] || chip.itemKey; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.text }
                                    }

                                    DropArea {
                                        id: chipDrop
                                        z: 2
                                        anchors.fill: parent
                                        onDropped: drop => {
                                            if (drop.source && drop.source.itemKey !== chip.itemKey) {
                                                drop.source.dropAccepted = true
                                                drop.acceptProposedAction()
                                                root.settings.moveBarItem(drop.source.itemKey, zoneCard.modelData.key, chip.itemKey)
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: chipMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.OpenHandCursor
                                        drag.target: chip
                                        onPressed: {
                                            root.activeDrag = chip
                                            root.activeDragOrigin = zoneCard.modelData.key
                                            chip.dragStartX = chip.x
                                            chip.dragStartY = chip.y
                                            chip.dropAccepted = false
                                            cursorShape = Qt.ClosedHandCursor
                                        }
                                        onReleased: {
                                            chip.Drag.drop()
                                            if (!chip.dropAccepted) {
                                                Qt.callLater(() => {
                                                    chip.x = chip.dragStartX
                                                    chip.y = chip.dragStartY
                                                })
                                            }
                                            Qt.callLater(() => {
                                                if (root.activeDrag === chip) {
                                                    root.activeDrag = null
                                                    root.activeDragOrigin = ""
                                                }
                                            })
                                            cursorShape = Qt.OpenHandCursor
                                        }
                                        onCanceled: {
                                            Qt.callLater(() => {
                                                chip.x = chip.dragStartX
                                                chip.y = chip.dragStartY
                                            })
                                            if (root.activeDrag === chip) {
                                                root.activeDrag = null
                                                root.activeDragOrigin = ""
                                            }
                                            cursorShape = Qt.OpenHandCursor
                                        }
                                    }
                                }
                            }
                        }
                    }

                    DropArea {
                        id: zoneOuterDrop
                        z: 3
                        anchors.fill: parent
                        visible: root.activeDrag !== null
                            && root.activeDragOrigin !== zoneCard.modelData.key
                        onDropped: drop => {
                            if (drop.source && drop.source.itemKey) {
                                drop.source.dropAccepted = true
                                drop.acceptProposedAction()
                                root.settings.moveBarItem(drop.source.itemKey, zoneCard.modelData.key, "")
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            radius: 11
            color: (unusedDrop.containsDrag || unusedOuterDrop.containsDrag)
                ? root.colors.surface1 : root.colors.glass
            border.width: (unusedDrop.containsDrag || unusedOuterDrop.containsDrag) ? 1 : 0
            border.color: root.colors.glassBorder

            Text {
                anchors { top: parent.top; left: parent.left; topMargin: 8; leftMargin: 11 }
                text: "Non utilizzati"
                font.family: root.settings.fontFamily; font.pixelSize: 9; font.weight: Font.Medium
                color: root.colors.text
            }

            Text {
                visible: root.unusedItems.length === 0
                anchors { left: parent.left; leftMargin: 11; bottom: parent.bottom; bottomMargin: 10 }
                text: "Tutti i moduli sono nella barra"
                font.family: root.settings.fontFamily; font.pixelSize: 8
                color: root.colors.subtext
            }

            Flickable {
                id: unusedFlick
                z: 1
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
                height: 24
                clip: root.activeDrag === null
                contentWidth: unusedRow.implicitWidth
                contentHeight: height
                interactive: root.activeDrag === null && contentWidth > width
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

                WheelHandler {
                    blocking: true
                    onWheel: event => {
                        if (unusedFlick.contentWidth <= unusedFlick.width) return
                        const maximum = unusedFlick.contentWidth - unusedFlick.width
                        const delta = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y
                        unusedFlick.contentX = Math.max(0, Math.min(maximum,
                            unusedFlick.contentX - delta))
                        event.accepted = true
                    }
                }

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) root.innerScrollActive = unusedFlick.contentWidth > unusedFlick.width
                        else if (root.innerScrollActive) root.innerScrollActive = false
                    }
                }

                Row {
                    id: unusedRow
                    width: implicitWidth
                    height: unusedFlick.height
                    spacing: 6
                    z: 1
                Repeater {
                    model: root.unusedItems
                    delegate: Rectangle {
                        id: unusedChip
                        required property string modelData
                        property string itemKey: modelData
                        property bool dropAccepted: false
                        property real dragStartX: 0
                        property real dragStartY: 0
                        width: unusedLabel.implicitWidth + 48
                        height: 24
                        radius: 7
                        color: unusedMouse.containsMouse || Drag.active
                            ? root.colors.surface1 : root.colors.glassHover
                        border.width: Drag.active ? 1 : 0
                            border.color: root.colors.glassBorder
                        z: Drag.active ? 100 : 1

                        Drag.active: unusedMouse.drag.active
                        Drag.source: unusedChip
                        Drag.hotSpot.x: width / 2
                        Drag.hotSpot.y: height / 2

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { Layout.alignment: Qt.AlignVCenter; text: "⠿"; font.pixelSize: 10; color: root.colors.subtext }
                            Text { Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: 14; horizontalAlignment: Text.AlignHCenter; text: root.icons[unusedChip.itemKey] || "·"; font.family: "FiraCode Nerd Font Mono"; font.pixelSize: 11; color: root.colors.text }
                            Text { id: unusedLabel; Layout.alignment: Qt.AlignVCenter; text: root.labels[unusedChip.itemKey] || unusedChip.itemKey; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.text }
                        }
                        MouseArea {
                            id: unusedMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.OpenHandCursor
                            drag.target: unusedChip
                            onPressed: {
                                root.activeDrag = unusedChip
                                root.activeDragOrigin = "unused"
                                unusedChip.dragStartX = unusedChip.x
                                unusedChip.dragStartY = unusedChip.y
                                unusedChip.dropAccepted = false
                                cursorShape = Qt.ClosedHandCursor
                            }
                            onReleased: {
                                unusedChip.Drag.drop()
                                if (!unusedChip.dropAccepted) {
                                    Qt.callLater(() => {
                                        unusedChip.x = unusedChip.dragStartX
                                        unusedChip.y = unusedChip.dragStartY
                                    })
                                }
                                Qt.callLater(() => {
                                    if (root.activeDrag === unusedChip) {
                                        root.activeDrag = null
                                        root.activeDragOrigin = ""
                                    }
                                })
                                cursorShape = Qt.OpenHandCursor
                            }
                            onCanceled: {
                                Qt.callLater(() => {
                                    unusedChip.x = unusedChip.dragStartX
                                    unusedChip.y = unusedChip.dragStartY
                                })
                                if (root.activeDrag === unusedChip) {
                                    root.activeDrag = null
                                    root.activeDragOrigin = ""
                                }
                                cursorShape = Qt.OpenHandCursor
                            }
                        }
                    }
                    }
                }

                DropArea {
                    id: unusedDrop
                    z: 0
                    anchors.fill: parent
                    onDropped: drop => {
                        if (drop.source && drop.source.itemKey) {
                            drop.source.dropAccepted = true
                            drop.acceptProposedAction()
                            root.settings.removeBarItem(drop.source.itemKey)
                        }
                    }
                }

                DropArea {
                    id: unusedOuterDrop
                    z: 3
                    anchors.fill: parent
                    visible: root.activeDrag !== null && root.activeDragOrigin !== "unused"
                    onDropped: drop => {
                        if (drop.source && drop.source.itemKey) {
                            drop.source.dropAccepted = true
                            drop.acceptProposedAction()
                            root.settings.removeBarItem(drop.source.itemKey)
                        }
                    }
                }
            }
        }

    }
}
