import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

Item {
    id: root
    clip: true
    required property var colors
    required property var settings
    property bool standalone: false
    property string panelPosition: "right"
    property bool panelReady: false
    signal closeAnimationFinished
    signal closeRequested

    property real volume: 0
    property bool muted: false
    property string defaultSinkId: ""
    property string defaultSinkName: "Nessun dispositivo"
    property string defaultSourceId: ""
    property string defaultSourceName: "Nessun ingresso"
    property string pendingCommand: ""
    property var pendingSinks: []
    property var pendingSources: []
    property var currentNode: null
    readonly property int cornerRadius: settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property bool leftConnector: !root.standalone && panelPosition !== "left"
    readonly property bool rightConnector: !root.standalone && panelPosition !== "right"

    ListModel { id: sinkModel }
    ListModel { id: sourceModel }

    function refresh() {
        volumeProcess.running = false
        volumeProcess.running = true
        if (!sinkProcess.running) {
            root.pendingSinks = []
            root.pendingSources = []
            root.currentNode = null
        }
        if (!sinkProcess.running) sinkProcess.running = true
        if (!defaultSinkProcess.running) defaultSinkProcess.running = true
        if (!defaultSourceProcess.running) defaultSourceProcess.running = true
    }
    function setVolume(value) {
        runCommand(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(value * 100) + "%"])
    }
    function toggleMute() {
        runCommand(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    }
    function selectSink(id) {
        root.defaultSinkId = id
        for (let index = 0; index < sinkModel.count; ++index)
            sinkModel.setProperty(index, "selected", sinkModel.get(index).id === id)
        runCommand(["pactl", "set-default-sink", id])
    }
    function selectSource(id) {
        root.defaultSourceId = id
        for (let index = 0; index < sourceModel.count; ++index)
            sourceModel.setProperty(index, "selected", sourceModel.get(index).id === id)
        runCommand(["pactl", "set-default-source", id])
    }
    function runCommand(command) {
        commandProcess.running = false
        commandProcess.command = command
        commandProcess.running = true
        commandRefreshTimer.restart()
    }
    function prepareOpenAnimation() {
        closeAnim.stop()
        openAnim.stop()
        root.refresh()
        slideTransform.y = root.standalone ? -root.height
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

    Process {
        id: volumeProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const match = data.trim().match(/Volume:\s*([0-9.]+)(?:\s*\[(MUTED)\])?/)
                if (!match) return
                root.volume = Math.max(0, Math.min(1, parseFloat(match[1])))
                root.muted = match[2] === "MUTED"
            }
        }
    }

    Process {
        id: sinkProcess
        command: ["pactl", "list"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const header = line.match(/^\s*(Sink|Source) #(\d+)\s*$/)
                if (header) {
                    root.finishCurrentNode()
                    root.currentNode = { type: header[1], index: header[2] }
                    return
                }
                if (!root.currentNode) return
                const name = line.match(/^\s*Name:\s*(.+)$/)
                const description = line.match(/^\s*Description:\s*(.+)$/)
                if (name) root.currentNode.name = name[1].trim()
                if (description) root.currentNode.description = description[1].trim()
            }
        }
        onExited: {
            root.finishCurrentNode()
            const sinks = root.pendingSinks
            const sources = root.pendingSources
            if (sinks.length || sources.length) {
                sinkModel.clear()
                for (const sink of sinks) {
                    sinkModel.append({ id: sink.name, name: sink.description || sink.name, selected: sink.name === root.defaultSinkId })
                    if (sink.name === root.defaultSinkId) root.defaultSinkName = sink.description || sink.name
                }
                sourceModel.clear()
                for (const source of sources) {
                    sourceModel.append({ id: source.name, name: source.description || source.name, selected: source.name === root.defaultSourceId })
                    if (source.name === root.defaultSourceId) root.defaultSourceName = source.description || source.name
                }
            }
            root.pendingSinks = []
            root.pendingSources = []
            root.currentNode = null
        }
    }

    function finishCurrentNode() {
        if (!root.currentNode || !root.currentNode.name) return
        if (root.currentNode.type === "Sink") root.pendingSinks = root.pendingSinks.concat([root.currentNode])
        else root.pendingSources = root.pendingSources.concat([root.currentNode])
        root.currentNode = null
    }

    Process {
        id: defaultSourceProcess
        command: ["pactl", "get-default-source"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const name = data.trim()
                if (!name) return
                root.defaultSourceId = name
                for (let index = 0; index < sourceModel.count; ++index)
                    sourceModel.setProperty(index, "selected", sourceModel.get(index).id === name)
                for (let index = 0; index < sourceModel.count; ++index) {
                    const item = sourceModel.get(index)
                    if (item.id === name) {
                        root.defaultSourceName = item.name
                        break
                    }
                }
            }
        }
    }

    Process {
        id: defaultSinkProcess
        command: ["pactl", "get-default-sink"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const name = data.trim()
                if (!name) return
                root.defaultSinkId = name
                for (let index = 0; index < sinkModel.count; ++index)
                    sinkModel.setProperty(index, "selected", sinkModel.get(index).id === name)
                for (let index = 0; index < sinkModel.count; ++index) {
                    const item = sinkModel.get(index)
                    if (item.id === name) {
                        root.defaultSinkName = item.name
                        break
                    }
                }
            }
        }
    }

    Process { id: commandProcess; running: false }

    Timer {
        id: commandRefreshTimer
        interval: 180
        onTriggered: root.refresh()
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.refresh()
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
        to: root.standalone ? -root.height
            : root.settings.barAtBottom ? root.height : -root.height
        duration: root.settings.closeDuration
        easing.type: Easing.InCubic
        onFinished: root.closeAnimationFinished()
    }

    Item {
        id: slidingContent
        anchors.fill: parent
        transform: Translate {
            id: slideTransform
            y: root.standalone ? -root.height
                : root.settings.barAtBottom ? root.height : -root.height
        }

        Rectangle {
            visible: root.standalone
            anchors.fill: parent
            radius: 24
            color: root.colors.glass
            border.width: 1
            border.color: root.colors.glassBorder
        }

        Shape {
            id: audioBackground
            visible: !root.standalone
            anchors.fill: parent
            antialiasing: true
            transform: Scale {
                origin.y: audioBackground.height / 2
                yScale: root.settings.barPosition === "bottom" || root.settings.barPosition === "Basso" ? -1 : 1
            }
            readonly property real bodyLeft: root.leftConnector ? root.connectorWidth : 0
            readonly property real bodyRight: width - (root.rightConnector ? root.connectorWidth : 0)

            ShapePath {
                fillColor: root.colors.glass
                strokeColor: "transparent"
                startX: audioBackground.bodyLeft
                startY: 0
                PathLine { x: root.leftConnector ? 0 : audioBackground.bodyLeft; y: 0 }
                PathArc {
                    x: audioBackground.bodyLeft
                    y: root.leftConnector ? root.connectorWidth : 0
                    radiusX: root.leftConnector ? root.cornerRadius : 0.01
                    radiusY: root.leftConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: audioBackground.bodyLeft; y: audioBackground.height - root.cornerRadius }
                PathArc {
                    x: audioBackground.bodyLeft + root.cornerRadius
                    y: audioBackground.height
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: audioBackground.bodyRight - root.cornerRadius; y: audioBackground.height }
                PathArc {
                    x: audioBackground.bodyRight
                    y: audioBackground.height - root.cornerRadius
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: audioBackground.bodyRight; y: root.rightConnector ? root.connectorWidth : 0 }
                PathArc {
                    x: root.rightConnector ? audioBackground.width : audioBackground.bodyRight
                    y: 0
                    radiusX: root.rightConnector ? root.cornerRadius : 0.01
                    radiusY: root.rightConnector ? root.cornerRadius : 0.01
                    direction: PathArc.Clockwise
                }
                PathLine { x: audioBackground.bodyLeft; y: 0 }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: 14
            anchors.bottomMargin: 14
            anchors.leftMargin: 18 + (root.leftConnector ? root.connectorWidth : 0)
            anchors.rightMargin: 18 + (root.rightConnector ? root.connectorWidth : 0)
            spacing: 13

            RowLayout {
                Layout.fillWidth: true
                implicitHeight: 42
                spacing: 11
                Rectangle {
                    implicitWidth: 40; implicitHeight: 40; radius: 12
                    color: root.colors.glassHover
                    Text { anchors.centerIn: parent; text: root.muted ? "󰖁" : "󰕾"; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 18; color: root.colors.text }
                }
                ColumnLayout {
                    spacing: 1
                    Text { text: "Audio"; font.family: root.settings.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.colors.text }
                    Text { text: root.defaultSinkName; elide: Text.ElideRight; Layout.fillWidth: true; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    visible: root.standalone
                    implicitWidth: 32; implicitHeight: 32; radius: 10
                    color: closeMouse.containsMouse ? root.colors.surface1 : "transparent"
                    Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 20; color: closeMouse.containsMouse ? root.colors.base : root.colors.subtext }
                    MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 92
                radius: root.settings.dashboardCardRadius
                color: root.colors.glassHover
                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 13; anchors.rightMargin: 13
                    anchors.topMargin: 10; anchors.bottomMargin: 8
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: root.muted ? "Muto" : "Volume"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.text }
                        Item { Layout.fillWidth: true }
                        Text { text: root.muted ? "—" : Math.round(root.volume * 100) + "%"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.text }
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 24
                        Slider {
                        id: volumeSlider
                        anchors.fill: parent
                        from: 0; to: 1; stepSize: 0.01
                        value: root.volume
                        palette.accent: root.colors.accent
                        palette.highlight: root.colors.accent
                        palette.button: root.colors.glass
                        palette.base: root.colors.glassHover
                        palette.text: root.colors.text
                        background: Rectangle {
                            id: volumeSliderBackground
                            property int tickCount: 21
                            x: volumeSlider.leftPadding
                            y: (volumeSlider.height - height) / 2
                            width: volumeSlider.availableWidth
                            height: 4
                            radius: 2
                            color: root.colors.glassHover
                            Rectangle {
                                width: volumeSlider.visualPosition * parent.width
                                height: parent.height
                                radius: parent.radius
                                color: root.colors.surface1
                            }
                            Repeater {
                                model: volumeSliderBackground.tickCount
                                delegate: Rectangle {
                                    required property int index
                                    width: 1
                                    height: 5
                                    radius: 1
                                    x: index / Math.max(1, volumeSliderBackground.tickCount - 1)
                                        * (volumeSlider.availableWidth - width)
                                    y: -0.5
                                    color: root.colors.glassBorder
                                }
                            }
                        }
                        handle: Rectangle {
                            x: volumeSlider.leftPadding + volumeSlider.visualPosition
                                * (volumeSlider.availableWidth - width)
                            y: (volumeSlider.height - height) / 2
                            width: 14
                            height: 14
                            radius: 7
                            color: volumeSlider.pressed ? root.colors.text
                                : volumeSlider.hovered ? root.colors.surface1 : root.colors.subtext
                            border.width: 1
                            border.color: root.colors.glassBorder
                        }
                        onMoved: root.setVolume(value)
                        }
                        MouseArea {
                            anchors.fill: parent
                            z: 10
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            function updateValue(position) {
                                const ratio = Math.max(0, Math.min(1, position / width))
                                let value = volumeSlider.from
                                    + ratio * (volumeSlider.to - volumeSlider.from)
                                const snapStep = 0.05
                                const snapThreshold = 0.005
                                const snapped = Math.round(value / snapStep) * snapStep
                                if (Math.abs(value - snapped) <= snapThreshold)
                                    value = snapped
                                volumeSlider.value = value
                                root.setVolume(volumeSlider.value)
                            }
                            onPressed: mouse => updateValue(mouse.x)
                            onPositionChanged: mouse => {
                                if (pressed) updateValue(mouse.x)
                            }
                        }
                    }
                    Button {
                        Layout.alignment: Qt.AlignRight
                        text: root.muted ? "Riattiva audio" : "Disattiva audio"
                        hoverEnabled: true
                        font.family: root.settings.fontFamily
                        font.pixelSize: 9
                        palette.accent: root.colors.accent
                        palette.highlight: root.colors.accent
                        palette.button: root.colors.glass
                        palette.buttonText: root.colors.text
                        palette.base: root.colors.glassHover
                        palette.text: root.colors.text
                        palette.highlightedText: root.colors.base
                        background: Rectangle {
                            implicitWidth: 112
                            implicitHeight: 26
                            radius: 7
                            color: parent.pressed ? root.colors.surface1
                                : parent.hovered ? root.colors.glassHover : root.colors.glass
                            border.width: 1
                            border.color: parent.pressed ? root.colors.accent : root.colors.glassBorder
                        }
                        contentItem: Text {
                            text: parent.text
                            font: parent.font
                            color: parent.pressed ? root.colors.base : root.colors.text
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        onClicked: root.toggleMute()
                    }
                }
            }

            Text { text: "USCITE AUDIO"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.subtext }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: sinkColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: sinkColumn
                    width: parent.width
                    spacing: 7
                    Repeater {
                        model: sinkModel
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 52
                            radius: root.settings.dashboardCardRadius
                            color: modelData.selected ? root.colors.surface1 : sinkMouse.containsMouse ? root.colors.glassHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                spacing: 10
                                Text { text: "󰓃"; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 16; color: modelData.selected ? root.colors.base : root.colors.text }
                                Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; font.family: root.settings.fontFamily; font.pixelSize: 11; color: modelData.selected ? root.colors.base : root.colors.text }
                                Text { text: modelData.selected ? "selezionato" : ""; font.family: root.settings.fontFamily; font.pixelSize: 8; color: modelData.selected ? root.colors.base : root.colors.subtext }
                            }
                            MouseArea {
                                id: sinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectSink(modelData.id)
                            }
                        }
                    }
                    Text { visible: sinkModel.count === 0; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Nessuna uscita audio disponibile"; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }

                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }
                    Text { text: "INGRESSI AUDIO"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.subtext }
                    Repeater {
                        model: sourceModel
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 52
                            radius: root.settings.dashboardCardRadius
                            color: modelData.selected ? root.colors.surface1 : sourceMouse.containsMouse ? root.colors.glassHover : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                spacing: 10
                                Text { text: "󰍬"; font.family: "Symbols Nerd Font Mono"; font.pixelSize: 16; color: modelData.selected ? root.colors.base : root.colors.text }
                                Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; font.family: root.settings.fontFamily; font.pixelSize: 11; color: modelData.selected ? root.colors.base : root.colors.text }
                                Text { text: modelData.selected ? "selezionato" : ""; font.family: root.settings.fontFamily; font.pixelSize: 8; color: modelData.selected ? root.colors.base : root.colors.subtext }
                            }
                            MouseArea {
                                id: sourceMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectSource(modelData.id)
                            }
                        }
                    }
                    Text { visible: sourceModel.count === 0; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Nessun ingresso audio disponibile"; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
                }
            }
        }
    }
}
