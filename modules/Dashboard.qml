import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets

// Dashboard: pannello che si apre dal pulsante freccia in fondo alla barra.
// Struttura simile al riferimento: barra di navigazione in alto + pannelli
// (Dashboard: orologio/calendario/meteo/sistema; Media: player MPRIS;
//  Workspaces: elenco workspace Hyprland).
Item {
    id: root
    clip: true
    signal closeAnimationFinished
    signal settingsRequested
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property string dashboardPosition: "right"
    property int currentTab: 0
    readonly property int cornerRadius: settings.dashboardCornerRadius
    readonly property int connectorWidth: cornerRadius
    readonly property bool leftConnector: dashboardPosition !== "left"
    readonly property bool rightConnector: dashboardPosition !== "right"
    property int calendarOffset: 0
    property int calendarSelectedDay: 0
    readonly property var calendarDate: new Date(now.getFullYear(), now.getMonth() + calendarOffset, 1)

    // Orologio (aggiornato ogni secondo).
    property var now: new Date()
    Timer {
        interval: 1000; repeat: true; running: true
        onTriggered: root.now = new Date()
    }
    property string timeStr: {
        const h = String(now.getHours()).padStart(2, "0")
        const m = String(now.getMinutes()).padStart(2, "0")
        const s = String(now.getSeconds()).padStart(2, "0")
        return h + ":" + m + (settings.dashboardShowSeconds ? ":" + s : "")
    }
    property string dayName: {
        const d = ["Domenica", "Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato"]
        return d[now.getDay()]
    }
    property string dateStr: {
        const m = ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"]
        return dayName + " " + now.getDate() + " " + m[now.getMonth()]
    }

    // Calendario del mese corrente (settimane lun-first, cella 0 = vuota).
    property var monthCells: {
        const y = calendarDate.getFullYear(), mo = calendarDate.getMonth()
        const first = (new Date(y, mo, 1).getDay() + 6) % 7   // 0 = lunedì
        const days = new Date(y, mo + 1, 0).getDate()
        const cells = []
        for (let i = 0; i < first; i++) cells.push(0)
        for (let d = 1; d <= days; d++) cells.push(d)
        return cells
    }
    property string monthName: {
        const m = ["Gennaio", "Febbraio", "Marzo", "Aprile", "Maggio", "Giugno",
                   "Luglio", "Agosto", "Settembre", "Ottobre", "Novembre", "Dicembre"]
        return m[calendarDate.getMonth()] + " " + calendarDate.getFullYear()
    }

    function changeMonth(delta) {
        calendarOffset += delta
        calendarSelectedDay = 0
    }

    function goToToday() {
        calendarOffset = 0
        calendarSelectedDay = now.getDate()
    }

    function refreshWeather() {
        if (!weatherProc.running) weatherProc.running = true
    }

    function refreshSystem() {
        if (!upProc.running) upProc.running = true
    }

    // Meteo (best effort via wttr.in, ogni 10 minuti).
    property string weatherLoc: "—"
    property string weatherTemp: "—"
    property string weatherCond: "—"
    Timer {
        interval: root.settings.weatherRefreshMinutes * 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }
    Process {
        id: weatherProc
        command: ["curl", "-s", "--max-time", "5",
            "https://wttr.in/" + encodeURIComponent(root.settings.weatherLocation.trim())
                + "?format=%l|%t|%C"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: (data) => {
                const parts = data.trim().split("|")
                if (parts.length === 3) {
                    root.weatherLoc = parts[0].split(",")[0].trim()
                    root.weatherTemp = parts[1].trim()
                    root.weatherCond = parts[2].trim()
                }
            }
        }
    }
    Connections {
        target: root.settings
        function onWeatherLocationChanged() {
            root.weatherLoc = "—"
            root.weatherTemp = "—"
            root.weatherCond = "—"
            root.refreshWeather()
        }
    }

    // Uptime del sistema (da /proc/uptime, ogni minuto).
    property string uptimeStr: "—"
    Timer {
        interval: root.settings.systemRefreshSeconds * 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: upProc.running = true
    }
    Process {
        id: upProc
        command: ["cat", "/proc/uptime"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: (data) => {
                const s = parseFloat(data.trim().split(" ")[0])
                if (isFinite(s)) {
                    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
                    root.uptimeStr = h + "h " + m + "m"
                }
            }
        }
    }

    // Player musicali (MPRIS): un tab per ogni player con una traccia caricata.
    // players è un UntypedObjectModel: NON ha .length/.count, ma ha .values
    // (array JS reattivo, come Hyprland.workspaces.values) — va usato quello.
    property var players: Mpris.players.values
    property var mediaPlayers: root.players.filter(p => p.trackTitle && p.trackTitle !== "")
    // Player selezionato dentro il tab Media (sub-tab, uno per media in riproduzione).
    property int mediaTabIndex: 0

    // Metriche sistema per la tab Performance.
    property real cpuUsage: 0
    property real previousCpuTotal: 0
    property real previousCpuIdle: 0
    property real memoryTotal: 0
    property real memoryUsed: 0
    property bool memoryAsUnits: true
    property var partitions: []
    property var dashboardThemes: []
    property int dashboardThemeIndex: 0
    property string dashboardThemeSearch: ""
    property bool dashboardThemeKeyboardNavigationActive: false
    property real dashboardThemePointerSceneX: NaN
    property real dashboardThemePointerSceneY: NaN
    readonly property var filteredDashboardThemes: {
        const needle = dashboardThemeSearch.trim().toLowerCase()
        return needle ? dashboardThemes.filter(theme => theme.name.toLowerCase().includes(needle)) : dashboardThemes
    }

    function handleDashboardThemePointerEvent(area, index) {
        const point = area.mapToItem(null, area.mouseX, area.mouseY)
        const hasPreviousPosition = Number.isFinite(dashboardThemePointerSceneX)
            && Number.isFinite(dashboardThemePointerSceneY)
        const pointerMoved = hasPreviousPosition
            && (Math.abs(point.x - dashboardThemePointerSceneX) > 0.5
                || Math.abs(point.y - dashboardThemePointerSceneY) > 0.5)
        dashboardThemePointerSceneX = point.x
        dashboardThemePointerSceneY = point.y
        if (!dashboardThemeKeyboardNavigationActive || pointerMoved) {
            dashboardThemeKeyboardNavigationActive = false
            dashboardThemeIndex = index
        }
    }

    // Tab della barra di navigazione (fissi): Dashboard, Media, Workspaces.
    // I singoli player sono sub-tab DENTRO il tab Media.
    property var tabs: ["Dashboard", "Media", "Workspaces", "Performance", "Themes", "Settings"]
    // Se un player scompare, clampa l'indice del sub-tab Media.
    onMediaPlayersChanged: {
        if (root.mediaTabIndex > root.mediaPlayers.length - 1)
            root.mediaTabIndex = Math.max(0, root.mediaPlayers.length - 1)
    }

    // Aggiorna classi, workspace e lista dei toplevel usati dalle icone della
    // tab Workspaces. refreshToplevels interroga j/clients in modo asincrono.
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: Hyprland.refreshToplevels()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.currentTab === 3
        triggeredOnStart: true
        onTriggered: root.refreshPerformance()
    }

    onCurrentTabChanged: {
        if (currentTab === 3) refreshPerformance()
        if (currentTab === 4) {
            dashboardThemeKeyboardNavigationActive = false
            dashboardThemePointerSceneX = NaN
            dashboardThemePointerSceneY = NaN
            if (dashboardThemes.length === 0 && !dashboardThemeListProc.running)
                dashboardThemeListProc.running = true
        }
    }

    onVisibleChanged: {
        if (visible) {
            dashboardThemeKeyboardNavigationActive = false
            dashboardThemePointerSceneX = NaN
            dashboardThemePointerSceneY = NaN
        }
    }

    onFilteredDashboardThemesChanged: dashboardThemeIndex = Math.min(
        dashboardThemeIndex, Math.max(0, filteredDashboardThemes.length - 1))

    function applyDashboardTheme(theme) {
        if (!theme || !theme.name || dashboardThemeApplyProc.running) return
        dashboardThemeApplyProc.command = [
            "/home/jaga/.config/script/themes/theme.sh", "set", theme.name
        ]
        dashboardThemeApplyProc.running = true
    }

    Process {
        id: dashboardThemeListProc
        command: ["sh", "-c", "'/home/jaga/.config/script/themes/theme.sh' list | while IFS= read -r name; do preview=''; for ext in png jpg jpeg; do file=\"$HOME/.cache/thumbnails/wal_selector/$name.$ext\"; if [ -f \"$file\" ]; then preview=$file; break; fi; done; printf '%s\\t%s\\n' \"$name\" \"$preview\"; done"]
        stdout: SplitParser {
            onRead: line => {
                const separator = line.indexOf("\t")
                if (separator < 1) return
                const path = line.slice(separator + 1)
                root.dashboardThemes = root.dashboardThemes.concat([{
                    name: line.slice(0, separator),
                    preview: path ? "file://" + path : ""
                }])
            }
        }
    }
    Process { id: dashboardThemeApplyProc }

    function refreshPerformance() {
        if (!cpuProc.running) cpuProc.running = true
        if (!memoryProc.running) memoryProc.running = true
        if (!diskProc.running) diskProc.running = true
    }

    Process {
        id: cpuProc
        command: ["cat", "/proc/stat"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const line = data.split("\n")[0].trim().split(/\s+/)
                if (line[0] !== "cpu" || line.length < 6) return
                const values = line.slice(1).map(Number)
                const total = values.reduce((sum, value) => sum + value, 0)
                const idle = (values[3] || 0) + (values[4] || 0)
                if (root.previousCpuTotal > 0) {
                    const totalDelta = total - root.previousCpuTotal
                    const idleDelta = idle - root.previousCpuIdle
                    if (totalDelta > 0)
                        root.cpuUsage = Math.max(0, Math.min(100, 100 * (totalDelta - idleDelta) / totalDelta))
                }
                root.previousCpuTotal = total
                root.previousCpuIdle = idle
            }
        }
    }

    Process {
        id: memoryProc
        command: ["cat", "/proc/meminfo"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const values = {}
                data.split("\n").forEach(line => {
                    const match = line.match(/^(\w+):\s+(\d+)/)
                    if (match) values[match[1]] = Number(match[2]) * 1024
                })
                root.memoryTotal = values.MemTotal || 0
                root.memoryUsed = Math.max(0, root.memoryTotal - (values.MemAvailable || 0))
            }
        }
    }

    Process {
        id: diskProc
        command: ["findmnt", "-rn", "-b", "-o", "SOURCE,TARGET,SIZE,USED,AVAIL,USE%"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const rows = data.trim().split("\n")
                root.partitions = rows.map(line => {
                    const fields = line.trim().split(/\s+/)
                    if (fields.length < 6) return null
                    return {
                        device: fields[0],
                        mount: fields[1].replace(/\\x20/g, " "),
                        total: Number(fields[2]), used: Number(fields[3]),
                        available: Number(fields[4]), percent: parseInt(fields[5]) || 0
                    }
                }).filter(row => row && row.device.startsWith("/dev/")
                    && row.device.indexOf("[") === -1 && row.total > 0)
            }
        }
    }

    // Avviata esplicitamente da DashboardButton dopo che il popup è stato mappato.
    // Component.onCompleted non va usato qui: il componente esiste già prima del click.
    function prepareOpenAnimation() {
        closeAnim.stop()
        openAnim.stop()
        slideTransform.y = root.settings.barAtBottom ? root.height : -root.height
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
            to: root.settings.barAtBottom ? root.height : -root.height
        duration: root.settings.closeDuration
        easing.type: Easing.InCubic
        onFinished: root.closeAnimationFinished()
    }

    Item {
        id: slidingContent
        anchors.fill: parent
        transform: Translate {
            id: slideTransform
            y: root.settings.barAtBottom ? root.height : -root.height
        }

    // ---------- aspetto ----------
    // Un'unica sagoma contiene raccordo e pannello. Come i BlobGroup usati da
    // Caelestia, la superficie viene unita prima del rendering: non rimane una
    // cucitura tra un triangolo curvo e un Rectangle separato.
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

            // Lo stesso quarto di cerchio degli angoli inferiori, usato al
            // negativo per raccordare la barra al lato sinistro del pannello.
            PathLine { x: root.leftConnector ? 0 : panelBackground.bodyLeft; y: 0 }
            PathArc {
                x: panelBackground.bodyLeft
                y: root.leftConnector ? root.connectorWidth : 0
                radiusX: root.leftConnector ? root.cornerRadius : 0.01
                radiusY: root.leftConnector ? root.cornerRadius : 0.01
                direction: PathArc.Clockwise
            }

            // Corpo del pannello e due angoli inferiori arrotondati.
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

        // ----- Barra di navigazione -----
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.tabs.slice(0, 5)
                delegate: Item {
                    required property int index
                    required property string modelData
                    width: modelData === "Performance" ? 112 : 88
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: root.currentTab === index ? root.colors.text : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: root.currentTab === index ? root.colors.base : root.colors.subtext
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.currentTab = index
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Item {
                implicitWidth: 34
                implicitHeight: 30

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: root.currentTab === 5 ? root.colors.text : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                Text {
                    anchors.centerIn: parent
                    text: "⚙"
                    font.pixelSize: 16
                    color: root.currentTab === 5 ? root.colors.base : root.colors.subtext
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.settingsRequested()
                }
            }
        }

        // ----- Contenuto del tab selezionato -----
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: Math.min(root.currentTab, root.tabs.length - 1)

            // ============ TAB DASHBOARD ============
            Loader {
                active: root.visible && root.currentTab === 0
                sourceComponent: Component { Item {
                GridLayout {
                    anchors.fill: parent
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    Rectangle {
                        id: clockCard
                        Layout.fillWidth: true; Layout.preferredWidth: 390
                        Layout.preferredHeight: 112
                        radius: root.settings.dashboardCardRadius
                        color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 150; height: 150; radius: 75
                            anchors { right: parent.right; top: parent.top; rightMargin: -62; topMargin: -70 }
                            color: Qt.alpha(root.colors.surface1, 0.10)
                        }
                        RowLayout {
                            anchors { fill: parent; margins: 14 }
                            ColumnLayout {
                                spacing: 1
                                Text { text: root.timeStr; font.family: root.settings.fontFamily; font.pixelSize: 38; font.weight: Font.Medium; color: root.colors.text }
                                Text { text: root.dayName; font.family: root.settings.fontFamily; font.pixelSize: 12; color: root.colors.subtext }
                                Text { text: root.dateStr; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
                            }
                            Item { Layout.fillWidth: true }
                            Column {
                                spacing: 2
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "◷"; font.pixelSize: 34; color: root.colors.text }
                                Text { text: root.settings.dashboardShowSeconds ? "nascondi secondi" : "mostra secondi"; font.family: root.settings.fontFamily; font.pixelSize: 7; color: root.colors.subtext }
                            }
                        }
                        MouseArea { id: clockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.settings.dashboardShowSeconds = !root.settings.dashboardShowSeconds }
                    }

                    Rectangle {
                        id: weatherCard
                        Layout.fillWidth: true; Layout.preferredWidth: 190
                        Layout.preferredHeight: 112
                        radius: root.settings.dashboardCardRadius
                        color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 105; height: 105; radius: 52
                            anchors { right: parent.right; bottom: parent.bottom; rightMargin: -42; bottomMargin: -44 }
                            color: Qt.alpha(root.colors.surface1, 0.11)
                        }
                        ColumnLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 1
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: root.weatherLoc; elide: Text.ElideRight; Layout.fillWidth: true; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
                                Text {
                                    text: weatherProc.running ? "↻" : "⟳"
                                    font.pixelSize: 14; color: root.colors.text
                                    RotationAnimation on rotation { running: weatherProc.running; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            Text { text: root.weatherTemp; font.family: root.settings.fontFamily; font.pixelSize: 25; font.weight: Font.Medium; color: root.colors.text }
                            Text { text: root.weatherCond; elide: Text.ElideRight; Layout.fillWidth: true; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
                        }
                        MouseArea { id: weatherMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.refreshWeather() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.preferredWidth: 390
                        radius: root.settings.dashboardCardRadius; color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 190; height: 190; radius: 95
                            anchors { left: parent.left; bottom: parent.bottom; leftMargin: -92; bottomMargin: -96 }
                            color: Qt.alpha(root.colors.surface1, 0.08)
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 3
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8
                                Text { width: 22; text: "‹"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 18; color: prevMonthMouse.containsMouse ? root.colors.text : root.colors.subtext; MouseArea { id: prevMonthMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.changeMonth(-1) } }
                                Text { width: 130; horizontalAlignment: Text.AlignHCenter; text: root.monthName; font.family: root.settings.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: root.colors.text; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.goToToday() } }
                                Text { width: 22; text: "›"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 18; color: nextMonthMouse.containsMouse ? root.colors.text : root.colors.subtext; MouseArea { id: nextMonthMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.changeMonth(1) } }
                            }
                            Row {
                                spacing: 3
                                Repeater {
                                    model: ["L", "M", "M", "G", "V", "S", "D"]
                                    delegate: Text { required property string modelData; width: 24; height: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.subtext }
                                }
                            }
                            Grid {
                                columns: 7; spacing: 3
                                Repeater {
                                    model: root.monthCells
                                    delegate: Rectangle {
                                        id: dayCell
                                        required property int modelData
                                        width: 24; height: 24; radius: 6
                                        readonly property bool isToday: root.calendarOffset === 0 && modelData === root.now.getDate()
                                        readonly property bool selected: modelData !== 0 && modelData === root.calendarSelectedDay
                                        color: modelData === 0 ? "transparent"
                                            : isToday || selected || dayMouse.containsMouse ? root.colors.text : root.colors.glassHover
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                        Text { visible: modelData !== 0; anchors.centerIn: parent; text: modelData || ""; font.family: root.settings.fontFamily; font.pixelSize: 10; color: dayCell.isToday || dayCell.selected || dayMouse.containsMouse ? root.colors.base : root.colors.text }
                                        MouseArea { id: dayMouse; anchors.fill: parent; enabled: modelData !== 0; hoverEnabled: true; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.calendarSelectedDay = modelData }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: systemCard
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.preferredWidth: 190
                        radius: root.settings.dashboardCardRadius; color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 135; height: 135; radius: 67
                            anchors { right: parent.right; top: parent.top; rightMargin: -60; topMargin: -55 }
                            color: Qt.alpha(root.colors.surface1, 0.09)
                        }
                        ColumnLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 5
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "SISTEMA"; Layout.fillWidth: true; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: root.colors.subtext }
                                Text { text: upProc.running ? "↻" : "⟳"; font.pixelSize: 13; color: root.colors.subtext; RotationAnimation on rotation { running: upProc.running; loops: Animation.Infinite; from: 0; to: 360; duration: 800 } }
                            }
                            Item { Layout.fillHeight: true }
                            Text { text: "Arch Linux"; font.family: root.settings.fontFamily; font.pixelSize: 13; color: root.colors.text }
                            Text { text: "Hyprland"; font.family: root.settings.fontFamily; font.pixelSize: 11; color: root.colors.subtext }
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.surface1 }
                            Text { text: "Uptime"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                            Text { text: root.uptimeStr; font.family: root.settings.fontFamily; font.pixelSize: 12; color: root.colors.text }
                            Item { Layout.fillHeight: true }
                        }
                        MouseArea { id: systemMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.refreshSystem() }
                    }
                }
                } }
            }

            // ============ TAB MEDIA (sub-tab per player) ============
            Loader {
                active: root.visible && root.currentTab === 1
                sourceComponent: Component { Item {
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12

                    // Sub-tab: una pill per ogni player attivo (tutti visibili, si seleziona).
                    Row {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: root.mediaPlayers
                            delegate: Rectangle {
                                required property int index
                                required property var modelData
                                readonly property bool selected: root.mediaTabIndex === index
                                height: 30
                                radius: 15
                                        color: selected ? root.colors.text : root.colors.glassHover
                                border.width: selected ? 1 : 0
                                border.color: root.colors.glassBorder
                                scale: playerMouse.pressed ? 0.96 : playerMouse.containsMouse ? 1.025 : 1
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                // Padding simmetrico di 6px. Il pallino e il suo
                                // spacing occupano spazio soltanto in riproduzione.
                                implicitWidth: nameText.implicitWidth
                                    + (modelData.isPlaying ? 12 : 0) + 12
                                Row {
                                    anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
                                    spacing: 6
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 6; height: 6; radius: 3
                                        visible: modelData.isPlaying
                                        opacity: 1
                                        color: selected ? root.colors.glass : root.colors.text
                                        SequentialAnimation on opacity {
                                            running: modelData.isPlaying && selected
                                            loops: Animation.Infinite
                                            NumberAnimation { to: 0.3; duration: 650 }
                                            NumberAnimation { to: 1; duration: 650 }
                                        }
                                    }
                                    Text {
                                        id: nameText
                                        text: modelData.identity || modelData.desktopEntry || "Player"
                                        font.family: root.settings.fontFamily
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: selected ? root.colors.base : root.colors.subtext
                                    }
                                }
                                MouseArea {
                                    id: playerMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.mediaTabIndex = index
                                }
                            }
                        }
                    }

                    // Contenuto del player selezionato (o stato vuoto).
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        MediaPanel {
                            anchors.fill: parent
                            visible: root.mediaPlayers.length > 0
                            player: root.mediaPlayers.length > 0
                                ? root.mediaPlayers[Math.min(root.mediaTabIndex, root.mediaPlayers.length - 1)]
                                : null
                            colors: root.colors
                            settings: root.settings
                        }
                        Column {
                            visible: root.mediaPlayers.length === 0
                            anchors.centerIn: parent
                            spacing: 10
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "♫"
                                font.pixelSize: 44
                                color: root.colors.surface1
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Nessun player attivo"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: root.colors.text
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Avvia una riproduzione per vederla qui"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 9
                                color: root.colors.subtext
                            }
                        }
                    }
                }
                } }
            }
            // ============ TAB WORKSPACES ============
            Loader {
                active: root.visible && root.currentTab === 2
                sourceComponent: Component { Item {
                Column {
                    id: wsCol
                    anchors.fill: parent
                    spacing: 6

                    Text {
                        width: parent.width
                        text: "Workspaces"
                        font.family: root.settings.fontFamily; font.pixelSize: 11
                        color: root.colors.subtext
                        visible: false
                    }
                    Rectangle {
                        width: parent.width
                        height: 42
                        radius: 10
                        color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 125; height: 125; radius: 62
                            anchors { right: parent.right; top: parent.top; rightMargin: -48; topMargin: -42 }
                            color: Qt.alpha(root.colors.surface1, 0.09)
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                            text: "Workspaces"
                            font.family: root.settings.fontFamily; font.pixelSize: 11
                            font.weight: Font.Medium
                            color: root.colors.text
                        }
                    }

                    // Un riga per ogni workspace (ordinati per id).
                    Repeater {
                        model: {
                            const arr = Hyprland.workspaces.values.slice()
                            arr.sort((a, b) => a.id - b.id)
                            return arr
                        }
                        delegate: Rectangle {
                            id: workspaceRow
                            required property var modelData
                            readonly property bool selected: Hyprland.focusedWorkspace?.id === modelData.id
                            readonly property var windows: Hyprland.toplevels.values.filter(
                                window => window.workspace?.id === modelData.id)
                            readonly property var appIcons: {
                                // Mantiene intenzionalmente i duplicati: una entry per finestra.
                                DesktopEntries.applications.values.length
                                return windows
                                    .map(window => window.lastIpcObject?.class)
                                    .filter(windowClass => windowClass)
                                    .map(windowClass => DesktopEntries.heuristicLookup(windowClass))
                                    .filter(entry => entry?.icon)
                                    .map(entry => entry.icon)
                            }
                            width: wsCol.width
                            height: 34
                            radius: 8
                            clip: true
                            border.width: 1
                            border.color: root.colors.glassBorder
                            color: {
                                if (workspaceRow.selected || mouseArea.containsMouse) return root.colors.text
                                return root.colors.glass
                            }
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Rectangle {
                                width: 76; height: 76; radius: 38
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: -34 }
                                color: Qt.alpha(root.colors.surface1, 0.07)
                            }

                            Row {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 10
                                Text {
                                    text: "WS " + modelData.id
                                    font.family: root.settings.fontFamily; font.pixelSize: 12; font.weight: Font.Medium
                                    color: workspaceRow.selected || mouseArea.containsMouse ? root.colors.base : root.colors.text
                                }
                                Text {
                                    text: modelData.monitor?.name ? "(" + modelData.monitor.name + ")" : ""
                                    font.family: root.settings.fontFamily; font.pixelSize: 10
                                    color: workspaceRow.selected || mouseArea.containsMouse ? root.colors.base : root.colors.subtext
                                }
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5
                                    Repeater {
                                        model: workspaceRow.appIcons
                                        delegate: IconImage {
                                            required property string modelData
                                            width: 20
                                            height: 20
                                            source: "image://icon/" + modelData
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: mouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
                            }
                        }
                    }
                }
                } }
            }

            // ============ TAB PERFORMANCE ==========
            Loader {
                active: root.visible && root.currentTab === 3
                sourceComponent: Component { Item {
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 108
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 108
                            radius: root.settings.dashboardCardRadius
                            color: root.colors.glass
                            clip: true
                            Rectangle {
                                width: 130; height: 130; radius: 65
                                anchors { right: parent.right; top: parent.top; rightMargin: -55; topMargin: -60 }
                                color: Qt.alpha(root.colors.surface1, 0.08)
                            }
                            Column {
                                anchors { fill: parent; margins: 14 }
                                spacing: 8
                                Row {
                                    width: parent.width
                                    Text { text: "CPU"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.text }
                                    Text { width: parent.width - implicitWidth; horizontalAlignment: Text.AlignRight; text: Math.round(root.cpuUsage) + "%"; font.family: root.settings.fontFamily; font.pixelSize: 21; font.weight: Font.DemiBold; color: root.colors.text }
                                }
                                Rectangle {
                                    width: parent.width; height: 7; radius: 4; color: root.colors.glassHover
                                    Rectangle {
                                        width: parent.width * root.cpuUsage / 100; height: parent.height; radius: 4
                                        color: root.colors.text
                                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                    }
                                }
                                Text { text: "utilizzo complessivo"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.subtext }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 108
                            radius: root.settings.dashboardCardRadius
                            color: root.colors.glass
                            clip: true
                            Rectangle {
                                width: 150; height: 150; radius: 75
                                anchors { left: parent.left; bottom: parent.bottom; leftMargin: -70; bottomMargin: -76 }
                                color: Qt.alpha(root.colors.surface1, 0.08)
                            }
                            Column {
                                anchors { fill: parent; margins: 14 }
                                spacing: 8
                                Row {
                                    width: parent.width
                                    Text { text: "RAM"; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: root.colors.text }
                                    Text {
                                        width: parent.width - implicitWidth; horizontalAlignment: Text.AlignRight
                                        text: root.memoryAsUnits
                                            ? root.fmtBytes(root.memoryUsed) + " / " + root.fmtBytes(root.memoryTotal)
                                            : Math.round(root.memoryTotal > 0 ? root.memoryUsed * 100 / root.memoryTotal : 0) + "%"
                                        font.family: root.settings.fontFamily; font.pixelSize: root.memoryAsUnits ? 12 : 21; font.weight: Font.DemiBold; color: root.colors.text
                                    }
                                }
                                Rectangle {
                                    width: parent.width; height: 7; radius: 4; color: root.colors.glassHover
                                    Rectangle {
                                        width: parent.width * (root.memoryTotal > 0 ? root.memoryUsed / root.memoryTotal : 0)
                                        height: parent.height; radius: 4; color: root.colors.text
                                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                    }
                                }
                                Text { text: root.memoryAsUnits ? "clicca per percentuale" : "clicca per unità"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.subtext }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.memoryAsUnits = !root.memoryAsUnits }
                        }
                    }

                    Text {
                        text: "PARTIZIONI"
                        font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold
                        color: root.colors.text
                    }

                    Flickable {
                        id: partitionFlickable
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: partitionColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: partitionColumn
                            width: partitionFlickable.width
                            spacing: 7
                            Repeater {
                                model: root.partitions
                                delegate: Rectangle {
                                    id: partitionRow
                                    required property var modelData
                                    property bool showUnits: true
                                    width: partitionColumn.width
                                    height: 55
                                    radius: 10
                                    color: root.colors.glass

                                    Column {
                                        anchors { fill: parent; margins: 9 }
                                        spacing: 5
                                        Row {
                                            width: parent.width
                                            spacing: 8
                                            Text { width: 105; elide: Text.ElideMiddle; text: partitionRow.modelData.mount; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: root.colors.text }
                                            Text { width: parent.width - 113; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: partitionRow.showUnits ? root.fmtBytes(partitionRow.modelData.used) + " / " + root.fmtBytes(partitionRow.modelData.total) : partitionRow.modelData.percent + "%  ·  " + partitionRow.modelData.device; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                                        }
                                        Rectangle {
                                            width: parent.width; height: 5; radius: 3; color: root.colors.glassHover
                                            Rectangle { width: parent.width * partitionRow.modelData.percent / 100; height: parent.height; radius: 3; color: root.colors.text; Behavior on width { NumberAnimation { duration: 300 } } }
                                        }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: partitionRow.showUnits = !partitionRow.showUnits }
                                }
                            }
                        }
                    }
                }
                } }
            }

            // ============ TAB THEMES ============
            Loader {
                active: root.visible && root.currentTab === 4
                sourceComponent: Component { Item {
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: 10
                        color: root.colors.glass
                        clip: true
                        Rectangle {
                            width: 110; height: 110; radius: 55
                            anchors { right: parent.right; top: parent.top; rightMargin: -44; topMargin: -35 }
                            color: Qt.alpha(root.colors.surface1, 0.09)
                        }
                        border.width: themeSearch.activeFocus ? 1 : 0
                        border.color: root.colors.glassBorder

                        Text {
                            anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                            text: "◈"
                            font.pixelSize: 16
                            color: root.colors.text
                        }
                        TextInput {
                            id: themeSearch
                            anchors { left: parent.left; right: parent.right; leftMargin: 42; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            clip: true
                            color: root.colors.text
                            selectionColor: root.colors.surface1
                            selectedTextColor: root.colors.base
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            text: root.dashboardThemeSearch
                            onTextChanged: root.dashboardThemeSearch = text
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Down) {
                                    root.dashboardThemeKeyboardNavigationActive = true
                                    root.dashboardThemeIndex = Math.min(root.filteredDashboardThemes.length - 1, root.dashboardThemeIndex + 3); event.accepted = true
                                } else if (event.key === Qt.Key_Up) {
                                    root.dashboardThemeKeyboardNavigationActive = true
                                    root.dashboardThemeIndex = Math.max(0, root.dashboardThemeIndex - 3); event.accepted = true
                                } else if (event.key === Qt.Key_Right) {
                                    root.dashboardThemeKeyboardNavigationActive = true
                                    root.dashboardThemeIndex = Math.min(root.filteredDashboardThemes.length - 1, root.dashboardThemeIndex + 1); event.accepted = true
                                } else if (event.key === Qt.Key_Left) {
                                    root.dashboardThemeKeyboardNavigationActive = true
                                    root.dashboardThemeIndex = Math.max(0, root.dashboardThemeIndex - 1); event.accepted = true
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    root.applyDashboardTheme(root.filteredDashboardThemes[root.dashboardThemeIndex]); event.accepted = true
                                }
                            }
                            Text {
                                visible: themeSearch.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Cerca un tema…"
                                font: themeSearch.font
                                color: root.colors.subtext
                            }
                        }
                    }

                    GridView {
                        id: dashboardThemeGrid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredDashboardThemes
                        currentIndex: root.dashboardThemeIndex
                        cellWidth: width / 3
                        cellHeight: cellWidth

                        delegate: Rectangle {
                            id: dashboardThemeCard
                            required property int index
                            required property var modelData
                            width: GridView.view.cellWidth - 5
                            height: GridView.view.cellHeight - 5
                            radius: root.settings.dashboardCardRadius
                            color: root.colors.glass
                            border.width: index === root.dashboardThemeIndex ? 2 : 0
                            border.color: root.colors.glassBorder

                            ClippingRectangle {
                                anchors { fill: parent; margins: 6 }
                                radius: Math.max(0, root.settings.dashboardCardRadius - 4)
                                color: root.colors.surface1
                                Image {
                                    anchors.fill: parent
                                    source: dashboardThemeCard.modelData.preview
                                    asynchronous: true
                                    cache: false
                                    sourceSize: Qt.size(width, height)
                                    fillMode: Image.PreserveAspectCrop
                                }
                                Rectangle {
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                    height: 28
                                    color: root.colors.scrim
                                    Text {
                                        anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        text: dashboardThemeCard.modelData.name
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignHCenter
                                        font.family: root.settings.fontFamily
                                        font.pixelSize: 9
                                        color: root.colors.text
                                    }
                                }
                            }
                            MouseArea {
                                id: dashboardThemeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.handleDashboardThemePointerEvent(dashboardThemeMouse, index)
                                onPositionChanged: root.handleDashboardThemePointerEvent(dashboardThemeMouse, index)
                                onClicked: root.applyDashboardTheme(dashboardThemeCard.modelData)
                            }
                        }

                        Text {
                            visible: root.filteredDashboardThemes.length === 0
                            anchors.centerIn: parent
                            text: dashboardThemeListProc.running ? "Caricamento temi…" : "Nessun tema trovato"
                            font.family: root.settings.fontFamily
                            font.pixelSize: 10
                            color: root.colors.subtext
                        }
                    }
                }
                } }
            }

            // ============ TAB SETTINGS ============
            Loader {
                active: root.visible && root.currentTab === 5
                sourceComponent: Component { Item {
                Flickable {
                    anchors.fill: parent
                    contentHeight: settingsColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: settingsColumn
                        width: parent.width
                        spacing: 8

                        Rectangle {
                            width: settingsColumn.width
                            height: 42
                            radius: 10
                            color: root.colors.glass
                            clip: true
                            Rectangle {
                                width: 120; height: 120; radius: 60
                                anchors { left: parent.left; top: parent.top; leftMargin: -54; topMargin: -44 }
                                color: Qt.alpha(root.colors.surface1, 0.08)
                            }
                            Text {
                                anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                                text: "Aspetto e geometria"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: root.colors.text
                            }
                        }

                        Text {
                            visible: false
                            font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                            color: root.colors.text
                        }

                        BarLayoutEditor {
                            width: settingsColumn.width
                            colors: root.colors
                            settings: root.settings
                        }

                        Rectangle {
                            width: settingsColumn.width
                            height: 58
                            radius: 10
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; top: parent.top; topMargin: 9 }
                                text: "Posizione barra"
                                font.family: root.settings.fontFamily; font.pixelSize: 9
                                color: root.colors.text
                            }
                            ComboBox {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                height: 28
                                model: ["Alto", "Basso"]
                                currentIndex: root.settings.barAtBottom ? 1 : 0
                                onActivated: selectedIndex => root.settings.barPosition = selectedIndex === 1 ? "bottom" : "top"
                                palette.text: root.colors.text
                                palette.buttonText: root.colors.text
                                palette.button: root.colors.glassHover
                                palette.base: root.colors.glassHover
                                palette.highlight: root.colors.text
                                palette.highlightedText: root.colors.base
                            }
                        }

                        Rectangle {
                            width: settingsColumn.width
                            height: 46
                            radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: "Pills glass per i componenti"
                                font.family: root.settings.fontFamily; font.pixelSize: 10
                                color: root.colors.text
                            }
                            Switch {
                                id: barGlassPillsSwitch
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                checked: root.settings.barGlassPills
                                onToggled: root.settings.barGlassPills = checked
                                palette.accent: root.colors.text
                                palette.highlight: root.colors.text
                            }
                        }

                        Rectangle {
                            width: settingsColumn.width
                            height: 58
                            radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; top: parent.top; topMargin: 9 }
                                text: "Lato drawer notifiche"
                                font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.text
                            }
                            ComboBox {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                height: 28
                                model: ["Sinistra", "Destra"]
                                currentIndex: root.settings.notificationDrawerSide === "left" ? 0 : 1
                                onActivated: index => root.settings.notificationDrawerSide = index === 0 ? "left" : "right"
                                palette.text: root.colors.text
                                palette.buttonText: root.colors.text
                                palette.button: root.colors.glassHover
                                palette.base: root.colors.glassHover
                                palette.highlight: root.colors.text
                                palette.highlightedText: root.colors.base
                            }
                        }

                        Repeater {
                            model: [
                                { label: "Raggio drawer notifiche", key: "notificationDrawerRadius", from: 0, to: 32, step: 1, suffix: " px" },
                                { label: "Raggio popup notifiche", key: "notificationPopupRadius", from: 0, to: 32, step: 1, suffix: " px" },
                                { label: "Decay popup notifiche", key: "notificationPopupDecay", from: 1000, to: 15000, step: 250, suffix: " ms" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: settingsColumn.width; height: 48; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text
                                }
                                Text {
                                    anchors { right: notificationSettingSlider.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: Math.round(notificationSettingSlider.value) + modelData.suffix
                                    font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext
                                }
                                Slider {
                                    id: notificationSettingSlider
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 180
                                    from: modelData.from; to: modelData.to; stepSize: modelData.step
                                    value: root.settings[modelData.key]
                                    wheelEnabled: false
                                    onMoved: root.settings[modelData.key] = value
                                    palette.accent: root.colors.text
                                    palette.highlight: root.colors.text
                                    palette.button: root.colors.glassHover
                                }
                            }
                        }
                        Rectangle {
                            width: settingsColumn.width; height: 42; radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: "Decay automatico popup"
                                font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text
                            }
                            Switch {
                                id: notificationDecaySwitch
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                checked: root.settings.notificationPopupDecayEnabled
                                palette.accent: root.colors.text
                                palette.highlight: root.colors.text
                                onToggled: root.settings.notificationPopupDecayEnabled = checked
                            }
                        }

                        Repeater {
                            model: [
                                { label: "Altezza barra", key: "barHeight", from: 28, to: 56, step: 1, suffix: " px" },
                                { label: "Margine superiore", key: "topMargin", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Margine sinistro", key: "leftMargin", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Margine destro", key: "rightMargin", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Raggio barra", key: "barRadius", from: 0, to: 18, step: 1, suffix: " px" },
                                { label: "Raggio raccordo dashboard", key: "dashboardCornerRadius", from: 4, to: 28, step: 1, suffix: " px" },
                                { label: "Raggio card dashboard", key: "dashboardCardRadius", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Padding interno", key: "contentMargin", from: 4, to: 24, step: 1, suffix: " px" },
                                { label: "Spazio tra icone barra", key: "barIconSpacing", from: 0, to: 40, step: 1, suffix: " px" },
                                { label: "Spessore bordo", key: "barBorderWidth", from: 0, to: 3, step: 1, suffix: " px" },
                                { label: "Opacità bordo", key: "barBorderOpacity", from: 0, to: 0.35, step: 0.01, suffix: "", percent: true },
                                { label: "Opacità barra", key: "glassOpacity", from: 0.1, to: 1, step: 0.05, suffix: "", percent: true },
                                { label: "Opacità box", key: "barPillOpacity", from: 0.1, to: 1, step: 0.05, suffix: "", percent: true },
                                { label: "Larghezza pulsante launcher", key: "launcherButtonSize", from: 28, to: 80, step: 1, suffix: " px" },
                                { label: "Spazio workspace", key: "workspaceSpacing", from: 0, to: 14, step: 1, suffix: " px" },
                                { label: "Workspace attivo", key: "workspaceFocusedWidth", from: 12, to: 52, step: 1, suffix: " px" },
                                { label: "Workspace occupato", key: "workspaceOccupiedWidth", from: 6, to: 28, step: 1, suffix: " px" },
                                { label: "Workspace vuoto", key: "workspaceEmptyWidth", from: 4, to: 20, step: 1, suffix: " px" },
                                { label: "Altezza indicatori", key: "workspaceIndicatorHeight", from: 4, to: 16, step: 1, suffix: " px" },
                                { label: "Area icona tray", key: "trayItemSize", from: 16, to: 34, step: 1, suffix: " px" },
                                { label: "Dimensione icona tray", key: "trayIconSize", from: 12, to: 28, step: 1, suffix: " px" },
                                { label: "Dimensione ora", key: "clockTimeSize", from: 9, to: 22, step: 1, suffix: " px" },
                                { label: "Dimensione data", key: "clockDateSize", from: 7, to: 16, step: 1, suffix: " px" },
                                { label: "Icona now playing", key: "nowPlayingIconSize", from: 9, to: 20, step: 1, suffix: " px" },
                                { label: "Titolo now playing", key: "nowPlayingTitleSize", from: 8, to: 18, step: 1, suffix: " px" },
                                { label: "Artista now playing", key: "nowPlayingArtistSize", from: 7, to: 16, step: 1, suffix: " px" },
                                { label: "Icona bluetooth", key: "bluetoothIconSize", from: 11, to: 24, step: 1, suffix: " px" },
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                property bool optionVisible: modelData.key !== "barPillOpacity" || root.settings.barGlassPills
                                width: settingsColumn.width; height: optionVisible ? 48 : 0; visible: optionVisible; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text
                                }
                                Text {
                                    anchors { right: settingSlider.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: modelData.percent ? Math.round(settingSlider.value * 100) + "%" : Math.round(settingSlider.value) + modelData.suffix
                                    font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext
                                }
                                Slider {
                                    id: settingSlider
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 180
                                    from: modelData.from; to: modelData.to; stepSize: modelData.step
                                    value: root.settings[modelData.key]
                                    wheelEnabled: false
                                    onMoved: root.settings[modelData.key] = value
                                    palette.accent: root.colors.text
                                    palette.highlight: root.colors.text
                                    palette.button: root.colors.glassHover
                                }
                            }
                        }

                        Text {
                            text: "Widget"
                            font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                            color: root.colors.text
                        }
                        Repeater {
                            model: [
                                { label: "Secondi nella dashboard", key: "dashboardShowSeconds" },
                                { label: "Decorazioni Media", key: "mediaDecorations" },
                                { label: "Animazioni Media", key: "mediaAnimations" },
                                { label: "Animazioni launcher", key: "launcherAnimations" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: settingsColumn.width; height: 42; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text
                                }
                                Switch {
                                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    checked: root.settings[modelData.key]
                                    palette.accent: root.colors.text
                                    palette.highlight: root.colors.text
                                    onToggled: root.settings[modelData.key] = checked
                                }
                            }
                        }

                        Text {
                            text: "Dashboard e animazioni"
                            font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                            color: root.colors.text
                        }
                        Rectangle {
                            width: settingsColumn.width; height: 48; radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: "Località meteo"
                                font.family: root.settings.fontFamily; font.pixelSize: 10
                                color: root.colors.text
                            }
                            CitySelector {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                width: 230; height: 34
                                colors: root.colors
                                settings: root.settings
                            }
                        }
                        Repeater {
                            model: [
                                { label: "Larghezza", key: "dashboardWidth", from: 520, to: 900, step: 10, suffix: " px" },
                                { label: "Altezza", key: "dashboardHeight", from: 400, to: 700, step: 10, suffix: " px" },
                                { label: "Apertura", key: "openDuration", from: 100, to: 600, step: 10, suffix: " ms" },
                                { label: "Chiusura", key: "closeDuration", from: 100, to: 600, step: 10, suffix: " ms" },
                                { label: "Refresh meteo", key: "weatherRefreshMinutes", from: 1, to: 60, step: 1, suffix: " min" },
                                { label: "Refresh sistema", key: "systemRefreshSeconds", from: 10, to: 300, step: 10, suffix: " s" },
                                { label: "Raggio card Media", key: "mediaCardRadius", from: 0, to: 28, step: 1, suffix: " px" },
                                { label: "Raggio cover Media", key: "mediaCoverRadius", from: 0, to: 32, step: 1, suffix: " px" },
                                { label: "Dimensione cover Media", key: "mediaCoverSize", from: 90, to: 150, step: 2, suffix: " px" },
                                { label: "Aggiornamento timestamp", key: "mediaPositionInterval", from: 100, to: 2000, step: 100, suffix: " ms" },
                                { label: "Larghezza launcher", key: "launcherWidth", from: 420, to: 900, step: 10, suffix: " px" },
                                { label: "Altezza launcher", key: "launcherHeight", from: 300, to: 700, step: 10, suffix: " px" },
                                { label: "Raggio launcher", key: "launcherRadius", from: 0, to: 40, step: 1, suffix: " px" },
                                { label: "Altezza riga launcher", key: "launcherRowHeight", from: 30, to: 58, step: 1, suffix: " px" },
                                { label: "Apertura launcher", key: "launcherOpenDuration", from: 80, to: 800, step: 10, suffix: " ms" },
                                { label: "Elasticità goccia", key: "launcherDropDuration", from: 100, to: 1000, step: 10, suffix: " ms" },
                                { label: "Chiusura launcher", key: "launcherCloseDuration", from: 60, to: 500, step: 10, suffix: " ms" },
                                { label: "Reset lista launcher", key: "launcherListResetDuration", from: 0, to: 500, step: 10, suffix: " ms" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: settingsColumn.width; height: 48; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10; color: root.colors.text
                                }
                                Text {
                                    anchors { right: dashSlider.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: Math.round(dashSlider.value) + modelData.suffix
                                    font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext
                                }
                                Slider {
                                    id: dashSlider
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 180
                                    from: modelData.from; to: modelData.to; stepSize: modelData.step
                                    value: root.settings[modelData.key]
                                    wheelEnabled: false
                                    onMoved: root.settings[modelData.key] = value
                                    palette.accent: root.colors.text
                                    palette.highlight: root.colors.text
                                    palette.button: root.colors.glassHover
                                }
                            }
                        }

                        Text {
                            text: "OSD"
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: root.colors.text
                        }
                        Rectangle {
                            width: settingsColumn.width; height: 42; radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: "Mostra OSD"
                                font.family: root.settings.fontFamily
                                font.pixelSize: 10
                                color: root.colors.text
                            }
                            Switch {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                checked: root.settings.showOsd
                                palette.accent: root.colors.text
                                palette.highlight: root.colors.text
                                onToggled: root.settings.showOsd = checked
                            }
                        }
                        Repeater {
                            model: [
                                { label: "Durata visualizzazione", key: "osdDuration", from: 300, to: 5000, step: 100, suffix: " ms" },
                                { label: "Distanza dalla barra", key: "osdTopOffset", from: 0, to: 80, step: 1, suffix: " px" },
                                { label: "Altezza card", key: "osdCardHeight", from: 38, to: 90, step: 1, suffix: " px" },
                                { label: "Raggio card", key: "osdCardRadius", from: 0, to: 30, step: 1, suffix: " px" },
                                { label: "Opacità sfondo", key: "osdBackgroundOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
                                { label: "Dimensione icona", key: "osdIconSize", from: 16, to: 32, step: 1, suffix: " px" },
                                { label: "Larghezza barra", key: "osdBarWidth", from: 60, to: 300, step: 5, suffix: " px" },
                                { label: "Altezza barra", key: "osdBarHeight", from: 2, to: 20, step: 1, suffix: " px" },
                                { label: "Dimensione valore", key: "osdLabelSize", from: 8, to: 18, step: 1, suffix: " px" },
                                { label: "Spaziatura contenuto", key: "osdSpacing", from: 2, to: 24, step: 1, suffix: " px" },
                                { label: "Animazione entrata", key: "osdSlideDuration", from: 0, to: 800, step: 10, suffix: " ms" },
                                { label: "Dissolvenza", key: "osdFadeDuration", from: 0, to: 800, step: 10, suffix: " ms" },
                                { label: "Riempimento barra", key: "osdFillDuration", from: 0, to: 800, step: 10, suffix: " ms" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: settingsColumn.width; height: 48; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 10
                                    color: root.colors.text
                                }
                                Text {
                                    anchors { right: osdSlider.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: modelData.percent
                                        ? Math.round(osdSlider.value * 100) + "%"
                                        : Math.round(osdSlider.value) + (modelData.suffix || "")
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 9
                                    color: root.colors.subtext
                                }
                                Slider {
                                    id: osdSlider
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 180
                                    from: modelData.from; to: modelData.to; stepSize: modelData.step
                                    value: root.settings[modelData.key]
                                    wheelEnabled: false
                                    onMoved: root.settings[modelData.key] = value
                                    palette.accent: root.colors.text
                                    palette.highlight: root.colors.text
                                    palette.button: root.colors.glassHover
                                }
                            }
                        }

                        Text {
                            text: "Dock"
                            font.family: root.settings.fontFamily; font.pixelSize: 11; font.weight: Font.Medium
                            color: root.colors.text
                        }
                        DockAppSelector {
                            width: settingsColumn.width
                            colors: root.colors
                            settings: root.settings
                        }
                        Repeater {
                            model: [
                                { label: "Mostra dock", key: "showDock" },
                                { label: "Sfondo delle icone", key: "dockIconBackground" },
                                { label: "Barretta glass sotto il dock", key: "dockPanelBackground" },
                                { label: "Ritrazione automatica", key: "dockAutoHide" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: settingsColumn.width; height: 42; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10
                                    color: root.colors.text
                                }
                                Switch {
                                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    checked: root.settings[modelData.key]
                                palette.accent: root.colors.text
                                palette.highlight: root.colors.text
                                    onToggled: root.settings[modelData.key] = checked
                                }
                            }
                        }
                        Rectangle {
                            visible: root.settings.dockPanelBackground
                            width: settingsColumn.width
                            height: visible ? 58 : 0
                            radius: 9
                            color: root.colors.glass
                            Text {
                                anchors { left: parent.left; leftMargin: 12; top: parent.top; topMargin: 9 }
                                text: "Colore barretta dock"
                                font.family: root.settings.fontFamily; font.pixelSize: 9
                                color: root.colors.text
                            }
                            ComboBox {
                                id: dockPanelColorBoxDashboard
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                height: 28
                                model: [
                                    { value: "glass", label: "Glass" },
                                    { value: "surface0", label: "Surface 0" },
                                    { value: "surface1", label: "Surface 1" },
                                    { value: "accent", label: "Accent" },
                                    { value: "text", label: "Testo" },
                                    { value: "blue", label: "Blu" },
                                    { value: "teal", label: "Teal" },
                                    { value: "green", label: "Verde" },
                                    { value: "yellow", label: "Giallo" },
                                    { value: "red", label: "Rosso" }
                                ]
                                textRole: "label"
                                valueRole: "value"
                                currentIndex: Math.max(0, model.findIndex(option => option.value === root.settings.dockPanelColor))
                                onActivated: index => root.settings.dockPanelColor = model[index].value
                                palette.text: root.colors.text
                                palette.buttonText: root.colors.text
                                palette.button: root.colors.glassHover
                                palette.base: root.colors.glassHover
                                palette.highlight: root.colors.text
                                palette.highlightedText: root.colors.base
                            }
                        }
                        Repeater {
                            model: [
                                { label: "Dimensione icone", key: "dockIconSize", from: 28, to: 72, step: 1, suffix: " px" },
                                { label: "Spaziatura", key: "dockSpacing", from: 0, to: 20, step: 1, suffix: " px" },
                                { label: "Padding laterale pannello", key: "dockPanelHorizontalPadding", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Distanza dal bordo", key: "dockBottomMargin", from: 0, to: 40, step: 1, suffix: " px" },
                                { label: "Raggio icone", key: "dockIconRadius", from: 0, to: 24, step: 1, suffix: " px" },
                                { label: "Opacità barretta dock", key: "dockPanelOpacity", from: 0.1, to: 1, step: 0.05, suffix: "", percent: true },
                                { label: "Raggio barretta dock", key: "dockPanelRadius", from: 0, to: 40, step: 1, suffix: " px" },
                                { label: "Spessore barretta dock", key: "dockPanelThickness", from: 1, to: 12, step: 1, suffix: " px" },
                                { label: "Larghezza barretta dock", key: "dockPanelWidth", from: 0.2, to: 1, step: 0.05, suffix: "", percent: true },
                                { label: "Distanza dal fondo", key: "dockPanelBottomMargin", from: 0, to: 30, step: 1, suffix: " px" },
                                { label: "Ingrandimento", key: "dockScaleFactor", from: 0, to: 0.8, step: 0.02, suffix: "" },
                                { label: "Raggio influenza", key: "dockFalloff", from: 0, to: 5, step: 1, suffix: "" },
                                { label: "Zona di attivazione", key: "dockRevealSize", from: 1, to: 10, step: 1, suffix: " px" },
                                { label: "Animazione espansione", key: "dockAnimationDuration", from: 60, to: 600, step: 10, suffix: " ms" },
                                { label: "Ritardo sequenziale", key: "dockSequentialDelay", from: 0, to: 100, step: 5, suffix: " ms" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                property bool optionVisible: modelData.key !== "dockPanelOpacity"
                                    && modelData.key !== "dockPanelRadius"
                                    && modelData.key !== "dockPanelThickness"
                                    && modelData.key !== "dockPanelWidth"
                                    && modelData.key !== "dockPanelBottomMargin"
                                    || root.settings.dockPanelBackground
                                width: settingsColumn.width; height: optionVisible ? 48 : 0
                                visible: optionVisible; radius: 9
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: modelData.label
                                    font.family: root.settings.fontFamily; font.pixelSize: 10
                                    color: root.colors.text
                                }
                                Text {
                                    anchors { right: dockSlider.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: modelData.key === "dockScaleFactor" || modelData.key === "dockPanelWidth"
                                        ? Math.round(dockSlider.value * 100) + "%"
                                        : Math.round(dockSlider.value) + modelData.suffix
                                    font.family: root.settings.fontFamily; font.pixelSize: 9
                                    color: root.colors.subtext
                                }
                                Slider {
                                    id: dockSlider
                                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                    width: 180
                                    from: modelData.from; to: modelData.to; stepSize: modelData.step
                                    value: root.settings[modelData.key]
                                    wheelEnabled: false
                                    onMoved: root.settings[modelData.key] = value
                                palette.accent: root.colors.text
                                palette.highlight: root.colors.text
                                    palette.button: root.colors.glassHover
                                }
                            }
                        }

                        Text {
                            text: "Profili per sezione"
                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: root.colors.text
                        }
                        Repeater {
                            model: [
                                { key: "bar", title: "Barra" },
                                { key: "widgets", title: "Widget" },
                                { key: "dashboard", title: "Dashboard" },
                                { key: "launcher", title: "Launcher" },
                                { key: "osd", title: "OSD" },
                                { key: "dock", title: "Dock" }
                            ]
                            delegate: SettingsProfiles {
                                required property var modelData
                                width: settingsColumn.width
                                colors: root.colors
                                settings: root.settings
                                sectionKey: modelData.key
                                sectionTitle: modelData.title
                            }
                        }

                        Button {
                            width: settingsColumn.width; height: 38
                            text: "Ripristina valori predefiniti"
                            onClicked: root.settings.resetDefaults()
                        }
                    }
                }
                } }
            }
        }
    }
    }

    // Formatta una durata in secondi come "m:ss".
    function fmtDur(secs) {
        if (!isFinite(secs) || secs <= 0) return "0:00"
        const m = Math.floor(secs / 60), s = Math.floor(secs % 60)
        return m + ":" + String(s).padStart(2, "0")
    }

    function fmtBytes(bytes) {
        if (!isFinite(bytes) || bytes <= 0) return "0 B"
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        const index = Math.min(units.length - 1, Math.floor(Math.log(bytes) / Math.log(1024)))
        const value = bytes / Math.pow(1024, index)
        return value.toFixed(index >= 3 ? 1 : 0) + " " + units[index]
    }
}
