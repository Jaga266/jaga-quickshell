import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets

Item {
    id: root
    required property var colors
    required property var settings
    implicitHeight: 390
    property string query: ""

    readonly property var selectedKeys: settings.dockItems.split(",")
        .map(value => value.trim()).filter(value => value !== "")
    readonly property var applications: {
        DesktopEntries.applications.values.length
        const needle = query.trim().toLowerCase()
        const result = DesktopEntries.applications.values
            .filter(entry => entry && entry.name && entry.icon && !entry.noDisplay)
            .filter(entry => !needle || ((entry.name || "") + " "
                + (entry.genericName || "")).toLowerCase().includes(needle))
        result.sort((a, b) => (a.name || "").localeCompare(b.name || ""))
        return result
    }
    readonly property var selectedEntries: selectedKeys.map(key => ({
        key: key,
        entry: DesktopEntries.heuristicLookup(key)
    }))

    function entryKey(entry) {
        return entry.id || entry.name
    }
    function selected(entry) {
        return selectedKeys.includes(entryKey(entry))
    }
    function toggle(entry) {
        const key = entryKey(entry)
        const items = selectedKeys.slice()
        const position = items.indexOf(key)
        if (position >= 0) items.splice(position, 1)
        else items.push(key)
        settings.dockItems = items.join(",")
    }
    function moveSelected(key, beforeKey) {
        const items = selectedKeys.filter(value => value !== key)
        const beforeIndex = beforeKey ? items.indexOf(beforeKey) : -1
        if (beforeIndex >= 0) items.splice(beforeIndex, 0, key)
        else items.push(key)
        settings.dockItems = items.join(",")
    }
    function removeSelected(key) {
        settings.dockItems = selectedKeys.filter(value => value !== key).join(",")
    }

    Rectangle {
        id: applicationPicker
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: 270
        radius: 11
        color: root.colors.surface0

        TextField {
            id: searchField
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 8 }
            height: 34
            placeholderText: "Cerca applicazioni…"
            selectByMouse: true
            font.family: root.settings.fontFamily; font.pixelSize: 9
            onTextChanged: root.query = text
        }

        GridView {
            id: appGrid
            anchors { top: searchField.bottom; bottom: parent.bottom; left: parent.left; right: parent.right; margins: 8; topMargin: 6 }
            clip: true
            cellWidth: width / 2
            cellHeight: 42
            boundsBehavior: Flickable.StopAtBounds
            model: root.applications

            delegate: Item {
                id: appDelegate
                required property var modelData
                width: appGrid.cellWidth
                height: appGrid.cellHeight
                readonly property bool isSelected: root.selected(modelData)

                Rectangle {
                    anchors { fill: parent; margins: 2 }
                    radius: 8
                    color: appDelegate.isSelected
                        ? Qt.alpha(root.colors.accent, 0.16)
                        : appMouse.containsMouse ? root.colors.glassHover : "transparent"
                    Row {
                        anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        height: 22
                        spacing: 7
                        IconImage { width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter; source: Quickshell.iconPath(appDelegate.modelData.icon) }
                        Text {
                            width: parent.width - 57
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            text: appDelegate.modelData.name
                            font.family: root.settings.fontFamily; font.pixelSize: 8
                            color: root.colors.text
                        }
                        Text {
                            width: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: appDelegate.isSelected ? "✓" : "+"
                            horizontalAlignment: Text.AlignHCenter
                            color: appDelegate.isSelected ? root.colors.accent : root.colors.subtext
                        }
                    }
                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggle(appDelegate.modelData)
                    }
                }
            }
        }
    }

    Rectangle {
        id: orderPanel
        anchors { top: applicationPicker.bottom; left: parent.left; right: parent.right; topMargin: 8 }
        height: 112
        radius: 11
        color: root.colors.surface0

        Text {
            anchors { top: parent.top; left: parent.left; topMargin: 8; leftMargin: 11 }
            text: "Ordine applicazioni nel dock"
            font.family: root.settings.fontFamily
            font.pixelSize: 9
            font.weight: Font.Medium
            color: root.colors.accent
        }

        Flickable {
            id: selectedFlickable
            anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 26; leftMargin: 8; rightMargin: 8 }
            height: 42
            contentWidth: selectedRow.width
            contentHeight: height
            clip: false
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: selectedRow
                spacing: 6

                Repeater {
                    model: root.selectedEntries
                    delegate: Rectangle {
                        id: selectedChip
                        required property var modelData
                        property string itemKey: modelData.key
                        property bool dropAccepted: false
                        property real dragStartX: 0
                        property real dragStartY: 0
                        width: Math.min(150, Math.max(84, chipLabel.implicitWidth + 54))
                        height: 36
                        radius: 8
                        color: chipMouse.containsMouse || Drag.active
                            ? root.colors.surface1 : root.colors.glassHover
                        border.width: Drag.active || chipDrop.containsDrag ? 1 : 0
                        border.color: root.colors.accent
                        z: Drag.active ? 100 : 1

                        Drag.active: chipMouse.drag.active
                        Drag.source: selectedChip
                        Drag.hotSpot.x: width / 2
                        Drag.hotSpot.y: height / 2

                        Row {
                            anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "⠿"
                                font.pixelSize: 10
                                color: root.colors.subtext
                            }
                            IconImage {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20; height: 20
                                source: selectedChip.modelData.entry
                                    ? Quickshell.iconPath(selectedChip.modelData.entry.icon) : ""
                            }
                            Text {
                                id: chipLabel
                                anchors.verticalCenter: parent.verticalCenter
                                width: selectedChip.width - 54
                                elide: Text.ElideRight
                                text: selectedChip.modelData.entry?.name || selectedChip.itemKey
                                font.family: root.settings.fontFamily
                                font.pixelSize: 8
                                color: root.colors.text
                            }
                        }

                        DropArea {
                            id: chipDrop
                            anchors.fill: parent
                            onDropped: drop => {
                                if (!drop.source || drop.source.itemKey === selectedChip.itemKey) return
                                drop.source.dropAccepted = true
                                drop.acceptProposedAction()
                                root.moveSelected(drop.source.itemKey, selectedChip.itemKey)
                            }
                        }

                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            preventStealing: true
                            cursorShape: Qt.OpenHandCursor
                            drag.target: selectedChip
                            onPressed: {
                                selectedChip.dragStartX = selectedChip.x
                                selectedChip.dragStartY = selectedChip.y
                                selectedChip.dropAccepted = false
                                cursorShape = Qt.ClosedHandCursor
                            }
                            onReleased: {
                                const chip = selectedChip
                                const startX = chip.dragStartX
                                const startY = chip.dragStartY
                                chip.Drag.drop()
                                Qt.callLater(() => {
                                    if (!chip) return
                                    chip.x = startX
                                    chip.y = startY
                                })
                                cursorShape = Qt.OpenHandCursor
                            }
                            onCanceled: {
                                const chip = selectedChip
                                const startX = chip.dragStartX
                                const startY = chip.dragStartY
                                Qt.callLater(() => {
                                    if (!chip) return
                                    chip.x = startX
                                    chip.y = startY
                                })
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: removeTray
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
            height: 30
            radius: 8
            color: removeDrop.containsDrag ? Qt.alpha(root.colors.red, 0.18) : root.colors.glassHover
            border.width: removeDrop.containsDrag ? 1 : 0
            border.color: root.colors.red

            Text {
                anchors.centerIn: parent
                text: "Trascina qui per rimuovere"
                font.family: root.settings.fontFamily
                font.pixelSize: 8
                color: removeDrop.containsDrag ? root.colors.red : root.colors.subtext
            }
            DropArea {
                id: removeDrop
                anchors.fill: parent
                onDropped: drop => {
                    if (!drop.source || !drop.source.itemKey) return
                    drop.source.dropAccepted = true
                    drop.acceptProposedAction()
                    root.removeSelected(drop.source.itemKey)
                }
            }
        }
    }
}
