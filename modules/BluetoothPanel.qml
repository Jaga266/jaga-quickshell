import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Bluetooth

// Pannello Bluetooth: stesso profilo estetico della Dashboard, ma autonomo e
// separato. Vive dentro la PanelWindow della barra (come la Dashboard): apre
// gli stessi angoli a raccordo in base alla zona in cui è posizionato il
// pulsante nel gestore del layout (sinistra/centro/destra).
Item {
    id: root
    clip: true
    signal closeAnimationFinished
    signal closeRequested
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property string panelPosition: "right"
    readonly property int cornerRadius: settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property bool leftConnector: panelPosition !== "left" && panelPosition !== "standalone"
    readonly property bool rightConnector: panelPosition !== "right" && panelPosition !== "standalone"

    property var adapter: Bluetooth.defaultAdapter
    property string adapterName: adapter ? adapter.name : "Nessun adattatore"
    property int deviceCount: pairedModel.count + availableModel.count
    property var observedConnections: ({})

    ListModel { id: pairedModel }
    ListModel { id: availableModel }

    function usageRecords() {
        try {
            return JSON.parse(root.settings.bluetoothUsageData || "{}")
        } catch (error) {
            console.warn("BluetoothPanel: archivio utilizzi non valido", error)
            return {}
        }
    }

    function usageKey(device) {
        return device && (device.address || device.name) || ""
    }

    function usageScore(device, records) {
        const record = records[usageKey(device)]
        return record && Number.isFinite(record.score) ? record.score : 0
    }

    function recordUsage(device) {
        const key = usageKey(device)
        if (!key) return
        const records = usageRecords()
        const current = records[key]
        records[key] = { score: current && Number.isFinite(current.score) ? current.score + 1 : 1 }
        root.settings.bluetoothUsageData = JSON.stringify(records)
    }

    function sortDevices(devices, records) {
        return devices.slice().sort((a, b) => {
            if (Boolean(a.connected) !== Boolean(b.connected))
                return a.connected ? -1 : 1
            const usageDifference = usageScore(b, records) - usageScore(a, records)
            if (usageDifference !== 0) return usageDifference
            return String(a.name || a.address).localeCompare(String(b.name || b.address))
        })
    }

    function refreshLists() {
        pairedModel.clear()
        availableModel.clear()
        const rawDevices = root.adapter ? root.adapter.devices.values : []
        const currentConnections = ({})
        for (const device of rawDevices) {
            const key = root.usageKey(device)
            currentConnections[key] = Boolean(device.connected)
            if (device.connected && root.observedConnections[key] !== true)
                root.recordUsage(device)
        }
        root.observedConnections = currentConnections
        const devs = root.sortDevices(rawDevices, root.usageRecords())
        for (const d of devs) {
            const entry = {
                address: d.address,
                name: (d.name || d.address),
                icon: root.iconGlyph(d.icon),
                connected: d.connected,
                paired: d.paired,
                batteryAvailable: d.batteryAvailable,
                battery: d.battery,
                device: d
            }
            if (d.paired) pairedModel.append(entry)
            else availableModel.append(entry)
        }
    }

    function iconGlyph(icon) {
        const map = {
            "audio-headset": "󰋎",
            "audio-headphones": "󰋋",
            "audio-card": "󰋼",
            "audio-avr": "󱍔",
            "input-gaming": "󰊕",
            "input-keyboard": "󰌌",
            "input-mouse": "󰍽",
            "phone": "󰏲",
            "computer": "󰌢",
            "camera-video": "󰖨"
        }
        return map[icon] || "󰂯"
    }

    function formatBattery(value) { return Math.round(value * 100) + "%" }

    function pair(entry) {
        if (!entry) return
        root.recordUsage(entry)
        entry.pair()
    }
    function forget(entry) { if (entry) entry.forget() }
    function toggleConnect(entry) {
        if (!entry) return
        if (entry.connected) entry.disconnect()
        else {
            root.recordUsage(entry)
            entry.connect()
        }
    }

    function prepareOpenAnimation() {
        closeAnim.stop()
        openAnim.stop()
        root.refreshLists()
        slideTransform.y = root.panelPosition === "standalone" ? -root.height
            : root.settings.barAtBottom ? root.height : -root.height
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
    NumberAnimation {
        id: openAnim
        target: slideTransform
        property: "y"
        to: 0
        duration: root.settings.openDuration
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: closeAnim
        target: slideTransform
        property: "y"
        to: root.panelPosition === "standalone" ? -root.height
            : root.settings.barAtBottom ? root.height : -root.height
        duration: root.settings.closeDuration
        easing.type: Easing.InCubic
        onFinished: root.closeAnimationFinished()
    }

    Timer {
        interval: 1000; repeat: true; running: true
        onTriggered: root.refreshLists()
    }

    Item {
        id: slidingContent
        anchors.fill: parent
        transform: Translate {
            id: slideTransform
            y: root.panelPosition === "standalone" ? -root.height
                : root.settings.barAtBottom ? root.height : -root.height
        }

        // Un'unica sagoma contiene raccordo e pannello (come la Dashboard).
        Shape {
            id: panelBackground
            anchors.fill: parent
            antialiasing: true

            transform: Scale {
                origin.y: panelBackground.height / 2
                yScale: root.settings.barPosition === "bottom" || root.settings.barPosition === "Basso" ? -1 : 1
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

        ColumnLayout {
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                right: parent.right
                topMargin: 14
                bottomMargin: 14
                leftMargin: 14 + (root.leftConnector ? root.connectorWidth : 0)
                rightMargin: 14 + (root.rightConnector ? root.connectorWidth : 0)
            }
            spacing: 12

            // Intestazione adattatore
            RowLayout {
                Layout.fillWidth: true
                implicitHeight: 44
                spacing: 11
                Rectangle {
                    implicitWidth: 40; implicitHeight: 40; radius: 12
                    color: root.colors.glassHover
                    Text {
                        anchors.centerIn: parent
                        text: "󰂯"
                        font.family: "Symbols Nerd Font Mono"
                        font.pixelSize: 17
                        color: root.colors.text
                    }
                }
                ColumnLayout {
                    spacing: 1
                    Text {
                        text: "Bluetooth"
                        font.family: root.settings.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold
                        color: root.colors.text
                    }
                    Text {
                        text: root.adapterName
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        font.family: root.settings.fontFamily; font.pixelSize: 9
                        color: root.colors.subtext
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.adapter && root.adapter.enabled ? "on" : "off"
                    font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold
                    color: root.adapter && root.adapter.enabled ? root.colors.green : root.colors.subtext
                }
                Rectangle {
                    visible: root.panelPosition === "standalone"
                    implicitWidth: 32; implicitHeight: 32; radius: 10
                    color: closeMouse.containsMouse ? root.colors.surface1 : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        font.pixelSize: 20
                        color: closeMouse.containsMouse ? root.colors.base : root.colors.subtext
                    }
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeRequested()
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

            // Comandi adattatore
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: root.settings.dashboardCardRadius
                    color: root.colors.glassHover
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        Text { text: "Adattatore"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.text }
                        Item { Layout.fillWidth: true }
                        Switch {
                            id: adapterSwitch
                            checked: root.adapter ? root.adapter.enabled : false
                            onToggled: { if (root.adapter) root.adapter.enabled = checked }
                            indicator: Rectangle {
                                implicitWidth: 40; implicitHeight: 22
                                x: adapterSwitch.leftPadding
                                y: adapterSwitch.topPadding + (adapterSwitch.availableHeight - height) / 2
                                radius: height / 2
                                color: adapterSwitch.checked ? root.colors.surface1 : root.colors.glassHover
                                border.width: 1; border.color: root.colors.glassBorder
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    x: adapterSwitch.checked ? parent.width - width - 3 : 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: adapterSwitch.checked ? root.colors.base : root.colors.subtext
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: root.settings.dashboardCardRadius
                    color: root.colors.glassHover
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        Text { text: "Scansione"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.text }
                        Item { Layout.fillWidth: true }
                        Switch {
                            id: discoverySwitch
                            checked: root.adapter ? root.adapter.discovering : false
                            onToggled: { if (root.adapter) root.adapter.discovering = checked }
                            indicator: Rectangle {
                                implicitWidth: 40; implicitHeight: 22
                                x: discoverySwitch.leftPadding
                                y: discoverySwitch.topPadding + (discoverySwitch.availableHeight - height) / 2
                                radius: height / 2
                                color: discoverySwitch.checked ? root.colors.surface1 : root.colors.glassHover
                                border.width: 1; border.color: root.colors.glassBorder
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    x: discoverySwitch.checked ? parent.width - width - 3 : 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: discoverySwitch.checked ? root.colors.base : root.colors.subtext
                                }
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

            // Lista dispositivi scrollabile (accoppiati + disponibili).
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; palette.base: root.colors.glassHover; palette.highlight: root.colors.surface1 }
                contentWidth: width
                contentHeight: deviceColumn.implicitHeight

                ColumnLayout {
                    id: deviceColumn
                    width: parent.width
                    spacing: 8

                    Text { text: "ACCOPPIATI"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.subtext }
                    Repeater { model: pairedModel; delegate: devRow }
                    Text {
                        visible: pairedModel.count === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Nessun dispositivo accoppiato"
                        font.family: root.settings.fontFamily; font.pixelSize: 10
                        color: root.colors.subtext
                    }

                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

                    Text { text: "DISPONIBILI"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.subtext }
                    Repeater { model: availableModel; delegate: devRow }
                    Text {
                        visible: availableModel.count === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: "Avvia la scansione per scoprire nuovi dispositivi"
                        font.family: root.settings.fontFamily; font.pixelSize: 10
                        color: root.colors.subtext
                    }
                }
            }

            Component {
                id: devRow
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(46, nameText.implicitHeight + 18)
                    radius: root.settings.dashboardCardRadius
                    color: rowMouse.containsMouse ? root.colors.surface1 : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; top: parent.top; bottom: parent.bottom }
                        spacing: 10
                        Text {
                            text: icon
                            font.family: "Symbols Nerd Font Mono"
                            font.pixelSize: 16
                            color: rowMouse.containsMouse ? root.colors.base : root.colors.text
                        }
                        Text {
                            id: nameText
                            text: name
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                            font.family: root.settings.fontFamily; font.pixelSize: 12
                            color: rowMouse.containsMouse ? root.colors.base : root.colors.text
                        }
                        Text {
                            visible: batteryAvailable
                            text: root.formatBattery(battery)
                            font.family: root.settings.fontFamily; font.pixelSize: 9; font.weight: Font.DemiBold
                            color: battery < 0.2 ? root.colors.red : root.colors.green
                        }
                        RowLayout {
                            spacing: 4
                            Rectangle {
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: 8
                                color: connMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                                Behavior on color { ColorAnimation { duration: 120 } }
                                visible: paired
                                Text {
                                    anchors.centerIn: parent
                                    text: connected ? String.fromCodePoint(0xF00B2) : String.fromCodePoint(0xF00B1)
                                    font.family: "Symbols Nerd Font Mono"
                                    font.pixelSize: 14
                                    color: connMouse.containsMouse ? root.colors.base : root.colors.text
                                }
                                MouseArea {
                                    id: connMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.toggleConnect(device)
                                }
                            }
                            Rectangle {
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: 8
                                color: forgetMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                                Behavior on color { ColorAnimation { duration: 120 } }
                                visible: paired
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF01B4)
                                    font.family: "Symbols Nerd Font Mono"
                                    font.pixelSize: 13
                                    color: forgetMouse.containsMouse ? root.colors.base : root.colors.text
                                }
                                MouseArea {
                                    id: forgetMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.forget(device)
                                }
                            }
                            Rectangle {
                                implicitWidth: 28
                                implicitHeight: 28
                                radius: 8
                                color: pairMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                                Behavior on color { ColorAnimation { duration: 120 } }
                                visible: !paired
                                Text {
                                    anchors.centerIn: parent
                                    text: String.fromCodePoint(0xF00B1)
                                    font.family: "Symbols Nerd Font Mono"
                                    font.pixelSize: 13
                                    color: pairMouse.containsMouse ? root.colors.base : root.colors.text
                                }
                                MouseArea {
                                    id: pairMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.pair(device)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
