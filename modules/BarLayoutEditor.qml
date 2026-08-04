import QtQuick
import QtQuick.Layouts

Item {
    id: root
    required property var colors
    required property var settings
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
        ramUsage: "Uso RAM"
    })
    readonly property var allItems: [
        "workspaces", "launcher", "tray", "clock", "dashboard",
        "themes", "power", "menu", "nowPlaying", "cpuUsage", "ramUsage"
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
        ramUsage: "󰘚"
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
                    color: zoneDrop.containsDrag ? Qt.alpha(root.colors.accent, 0.12) : root.colors.surface0
                    border.width: zoneDrop.containsDrag ? 1 : 0
                    border.color: root.colors.accent

                    Text {
                        anchors { top: parent.top; left: parent.left; topMargin: 10; leftMargin: 11 }
                        text: zoneCard.modelData.label
                        font.family: root.settings.fontFamily; font.pixelSize: 9; font.weight: Font.Medium
                        color: root.colors.accent
                    }

                    Column {
                        id: chipColumn
                        z: 1
                        anchors { top: parent.top; topMargin: 34; left: parent.left; right: parent.right; leftMargin: 7; rightMargin: 7 }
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
                                border.color: root.colors.accent
                                z: Drag.active ? 100 : 1

                                Drag.active: chipMouse.drag.active
                                Drag.source: chip
                                Drag.hotSpot.x: width / 2
                                Drag.hotSpot.y: height / 2

                                RowLayout {
                                    anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                                    spacing: 7
                                    Text { Layout.alignment: Qt.AlignVCenter; text: "⠿"; font.pixelSize: 10; color: root.colors.subtext }
                                    Text { Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: 14; horizontalAlignment: Text.AlignHCenter; text: root.icons[chip.itemKey] || "·"; font.family: "FiraCode Nerd Font Mono"; font.pixelSize: 11; color: root.colors.accent }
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
                                        cursorShape = Qt.OpenHandCursor
                                    }
                                    onCanceled: {
                                        Qt.callLater(() => {
                                            chip.x = chip.dragStartX
                                            chip.y = chip.dragStartY
                                        })
                                        cursorShape = Qt.OpenHandCursor
                                    }
                                }
                            }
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
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            radius: 11
            color: unusedDrop.containsDrag
                ? Qt.alpha(root.colors.accent, 0.12) : root.colors.surface0
            border.width: unusedDrop.containsDrag ? 1 : 0
            border.color: root.colors.accent

            Text {
                anchors { top: parent.top; left: parent.left; topMargin: 8; leftMargin: 11 }
                text: "Non utilizzati"
                font.family: root.settings.fontFamily; font.pixelSize: 9; font.weight: Font.Medium
                color: root.colors.accent
            }

            Text {
                visible: root.unusedItems.length === 0
                anchors { left: parent.left; leftMargin: 11; bottom: parent.bottom; bottomMargin: 10 }
                text: "Tutti i moduli sono nella barra"
                font.family: root.settings.fontFamily; font.pixelSize: 8
                color: root.colors.subtext
            }

            Row {
                id: unusedRow
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
                spacing: 6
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
                        border.color: root.colors.accent
                        z: Drag.active ? 100 : 1

                        Drag.active: unusedMouse.drag.active
                        Drag.source: unusedChip
                        Drag.hotSpot.x: width / 2
                        Drag.hotSpot.y: height / 2

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { Layout.alignment: Qt.AlignVCenter; text: "⠿"; font.pixelSize: 10; color: root.colors.subtext }
                            Text { Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: 14; horizontalAlignment: Text.AlignHCenter; text: root.icons[unusedChip.itemKey] || "·"; font.family: "FiraCode Nerd Font Mono"; font.pixelSize: 11; color: root.colors.accent }
                            Text { id: unusedLabel; Layout.alignment: Qt.AlignVCenter; text: root.labels[unusedChip.itemKey] || unusedChip.itemKey; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.text }
                        }
                        MouseArea {
                            id: unusedMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.OpenHandCursor
                            drag.target: unusedChip
                            onPressed: {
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
                                cursorShape = Qt.OpenHandCursor
                            }
                            onCanceled: {
                                Qt.callLater(() => {
                                    unusedChip.x = unusedChip.dragStartX
                                    unusedChip.y = unusedChip.dragStartY
                                })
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
        }

    }
}
