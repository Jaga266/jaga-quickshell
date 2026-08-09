import QtQuick
import Quickshell
import Quickshell.Io

import "."

Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    required property var notificationService
    property int monitorIndex: 0
    property bool barVisible: true
    property real visualOpacity: 1
    opacity: visualOpacity
    property int settingsSection: 0
    property string pendingMenuTarget: ""
    property var dashboardButton: null
    readonly property bool dashboardOpen: dashboardButton ? dashboardButton.isOpen : false
    readonly property Item dashboardItem: dashboardButton ? dashboardButton.dashboardItem : null
    property var launcherButton: null
    readonly property bool launcherOpen: launcherButton ? launcherButton.isOpen : false
    readonly property Item launcherItem: launcherButton ? launcherButton.launcherItem : null
    readonly property string launcherPosition: launcherButton ? launcherButton.panelPosition : "center"
    property var bluetoothButton: null
    property var audioButton: null
    property var menuButton: null
    readonly property bool menuOpen: menuButton ? menuButton.isOpen : false
    readonly property Item menuItem: menuButton ? menuButton.menuItem : null
    readonly property string menuPosition: menuButton ? menuButton.panelPosition : "right"
    readonly property bool bluetoothOpen: bluetoothButton ? bluetoothButton.isOpen : false
    readonly property Item bluetoothItem: bluetoothButton ? bluetoothButton.bluetoothItem : null
    readonly property string bluetoothPosition: bluetoothButton ? bluetoothButton.panelPosition : "right"
    readonly property bool audioOpen: audioButton ? audioButton.isOpen : false
    readonly property string audioPosition: audioButton ? audioButton.panelPosition : "right"
    property var notificationButton: null
    readonly property bool notificationOpen: notificationButton ? notificationButton.isOpen : false
    readonly property Item notificationItem: notificationButton ? notificationButton.notificationItem : null
    readonly property string notificationPosition: notificationButton ? notificationButton.panelPosition : "right"
    readonly property string dashboardPosition: {
        if (zoneItems(root.settings.barLeftItems).includes("dashboard")) return "left"
        if (zoneItems(root.settings.barCenterItems).includes("dashboard")) return "center"
        return "right"
    }

    function zoneItems(value) {
        return value.split(",").map(item => item.trim()).filter(item => item !== "")
    }
    function componentFor(key) {
        if (key === "workspaces") return workspaceComponent
        if (key === "tray") return trayComponent
        if (key === "clock") return clockComponent
        if (key === "dashboard") return dashboardComponent
        if (key === "launcher") return launcherComponent
        if (key === "themes") return themesComponent
        if (key === "power") return powerComponent
        if (key === "menu") return menuComponent
        if (key === "emoji") return emojiComponent
        if (key === "nowPlaying") return nowPlayingComponent
        if (key === "bluetooth") return bluetoothComponent
        if (key === "audio") return audioComponent
        if (key === "notifications") return notificationsComponent
        if (key === "cpuUsage") return cpuUsageComponent
        if (key === "ramUsage") return ramUsageComponent
        return null
    }

    function openPendingMenuTarget() {
        const target = pendingMenuTarget
        pendingMenuTarget = ""
        if (target === "launcher") appLauncherController.open()
        else if (target === "clipboard") clipboardLauncherController.open()
        else if (target === "theme") themeLauncherController.open()
        else if (target === "settings") settingsLauncherController.open()
        else if (target === "bluetooth-window") bluetoothLauncherController.open()
        else if (target === "audio-window") Qt.callLater(() => audioLauncherController.open())
        else if (target === "power") powerMenuController.open()
        else if (target === "emoji") emojiLauncherController.open()
    }

    Timer {
        id: menuTargetTimer
        interval: 16
        onTriggered: root.openPendingMenuTarget()
    }

    IpcHandler {
        target: root.monitorIndex === 0 ? "dashboardPrimary" : "dashboardExtra"
        function toggle(): void { if (root.dashboardButton) root.dashboardButton.toggle(false) }
        function open(): void {
            if (root.dashboardButton && !root.dashboardButton.isOpen)
                root.dashboardButton.toggle(false)
        }
        function close(): void {
            if (root.dashboardButton) root.dashboardButton.closeDashboard()
        }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "bluetoothPrimary" : "bluetoothExtra"
        function toggle(): void { if (root.bluetoothButton) root.bluetoothButton.toggle(false) }
        function open(): void {
            if (root.bluetoothButton && !root.bluetoothButton.isOpen)
                root.bluetoothButton.toggle(false)
        }
        function close(): void {
            if (root.bluetoothButton) root.bluetoothButton.closePanel()
        }
    }

    component BarZone: Row {
        id: barZone
        property string zonePosition: "right"
        spacing: root.settings.barIconSpacing
        Repeater {
            model: parent.zoneModel
            delegate: Item {
                required property string modelData
                width: widgetLoader.item && widgetLoader.item.visible
                    ? pill.implicitWidth : 0
                height: root.settings.barHeight
                visible: !widgetLoader.item || widgetLoader.item.visible

                Rectangle {
                    id: pill
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        bottom: parent.bottom
                        topMargin: root.settings.barGlassPills ? 4 : 0
                        bottomMargin: root.settings.barGlassPills ? 4 : 0
                    }
                    implicitWidth: widgetLoader.item
                        ? widgetLoader.item.implicitWidth + (root.settings.barGlassPills ? 16 : 0)
                        : 0
                    radius: root.settings.barRadius
                    color: root.settings.barGlassPills
                        ? Qt.rgba(0, 0, 0, pillHover.hovered
                            ? Math.min(1, root.settings.barPillOpacity + 0.12)
                            : root.settings.barPillOpacity)
                        : "transparent"
                    border.width: root.settings.barGlassPills ? 1 : 0
                    border.color: root.settings.barGlassPills && pillHover.hovered
                        ? Qt.rgba(root.colors.text.r, root.colors.text.g, root.colors.text.b, 0.22)
                        : root.colors.glassBorder
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    HoverHandler { id: pillHover }
                }

                Loader {
                    id: widgetLoader
                    anchors.centerIn: parent
                    width: item ? item.implicitWidth : 0
                    height: item ? item.implicitHeight : 0
                    sourceComponent: root.componentFor(modelData)

                    Binding {
                        target: widgetLoader.item
                        property: "zonePosition"
                        value: barZone.zonePosition
                        when: modelData === "tray" && widgetLoader.item !== null
                    }
                    Binding {
                        target: widgetLoader.item
                        property: "panelPosition"
                        value: barZone.zonePosition
                        when: modelData === "notifications" && widgetLoader.item !== null
                    }
                }
            }
        }
    }

    BarZone {
        zonePosition: "left"
        property var zoneModel: root.zoneItems(root.settings.barLeftItems)
        anchors { left: parent.left; leftMargin: root.settings.contentMargin; verticalCenter: parent.verticalCenter }
    }
    BarZone {
        zonePosition: "center"
        property var zoneModel: root.zoneItems(root.settings.barCenterItems)
        anchors.centerIn: parent
    }
    BarZone {
        zonePosition: "right"
        property var zoneModel: root.zoneItems(root.settings.barRightItems)
        anchors { right: parent.right; rightMargin: root.settings.contentMargin; verticalCenter: parent.verticalCenter }
    }

    Component {
        id: workspaceComponent
        WorkspaceBar {
            visible: root.settings.showWorkspaces
            colors: root.colors
            settings: root.settings
            monitorIndex: root.monitorIndex
        }
    }
    Component {
        id: trayComponent
        SystemTray {
            showTray: root.settings.showTray
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            bluetoothLauncherController: bluetoothLauncherController
            audioLauncherController: audioLauncherController
        }
    }
    Component {
        id: clockComponent
        ClockWidget {
            visible: root.settings.showClock
            colors: root.colors
            settings: root.settings
        }
    }
    Component {
        id: dashboardComponent
        DashboardButton {
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            settingsController: settingsLauncherController
            Component.onCompleted: root.dashboardButton = this
            Component.onDestruction: {
                if (root.dashboardButton === this) root.dashboardButton = null
            }
        }
    }
    Component {
        id: launcherComponent
        AppLauncherButton {
            visible: root.settings.showLauncherButton
            colors: root.colors
            settings: root.settings
            launcherController: appLauncherController
            barWindow: root.barWindow
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            independentController: appLauncherController
            Component.onCompleted: root.launcherButton = this
            Component.onDestruction: {
                if (root.launcherButton === this) root.launcherButton = null
            }
        }
    }
    Component {
        id: themesComponent
        BarActionButton {
            colors: root.colors
            controller: themeLauncherController
            symbol: "◈"
        }
    }
    Component {
        id: powerComponent
        BarActionButton {
            colors: root.colors
            controller: powerMenuController
            symbol: "⏻"
            powerIcon: true
        }
    }
    Component {
        id: menuComponent
        BarMenuButton {
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            independentController: commandCenterController
            onTargetRequested: target => {
                root.pendingMenuTarget = target
                menuTargetTimer.restart()
            }
            Component.onCompleted: root.menuButton = this
            Component.onDestruction: {
                if (root.menuButton === this) root.menuButton = null
            }
        }
    }
    Component {
        id: emojiComponent
        BarActionButton {
            colors: root.colors
            controller: emojiLauncherController
            symbol: "☺"
        }
    }
    Component {
        id: nowPlayingComponent
        NowPlayingBar { colors: root.colors; settings: root.settings }
    }
    Component {
        id: bluetoothComponent
        BluetoothButton {
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            launcherController: bluetoothLauncherController
            Component.onCompleted: root.bluetoothButton = this
            Component.onDestruction: {
                if (root.bluetoothButton === this) root.bluetoothButton = null
            }
        }
    }
    Component {
        id: audioComponent
        AudioButton {
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            launcherController: audioLauncherController
            Component.onCompleted: root.audioButton = this
            Component.onDestruction: { if (root.audioButton === this) root.audioButton = null }
        }
    }
    Component {
        id: notificationsComponent
        NotificationBarButton {
            colors: root.colors
            settings: root.settings
            barWindow: root.barWindow
            service: root.notificationService
            monitorIndex: root.monitorIndex
            barVisible: root.barVisible
            panelPosition: "right"
            Component.onCompleted: root.notificationButton = this
            Component.onDestruction: {
                if (root.notificationButton === this) root.notificationButton = null
            }
        }
    }
    Component {
        id: cpuUsageComponent
        SystemUsageBar { colors: root.colors; settings: root.settings; metric: "cpu" }
    }
    Component {
        id: ramUsageComponent
        SystemUsageBar { colors: root.colors; settings: root.settings; metric: "ram" }
    }

    Component {
        id: appLauncherOverlay
        AppLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    Component {
        id: clipboardOverlay
        ClipboardLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    Component {
        id: emojiOverlay
        EmojiLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    Component {
        id: themeOverlay
        ThemeLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    Component {
        id: settingsOverlay
        SettingsLauncher {
            colors: root.colors
            settings: root.settings
            monitorIndex: root.monitorIndex
            section: root.settingsSection
            onSectionChanged: root.settingsSection = section
        }
    }
    Component {
        id: powerOverlay
        PowerMenu { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    Component {
        id: menuOverlay
        // La destinazione viene aperta dopo che la finestra del menu è scaricata.
        CommandCenter {
            colors: root.colors
            settings: root.settings
            monitorIndex: root.monitorIndex
            onTargetRequested: target => {
                root.pendingMenuTarget = target
                menuTargetTimer.restart()
            }
        }
    }

    LazyOverlayController { id: appLauncherController; sourceComponent: appLauncherOverlay }
    LazyOverlayController { id: clipboardLauncherController; sourceComponent: clipboardOverlay }
    LazyOverlayController { id: emojiLauncherController; sourceComponent: emojiOverlay }
    LazyOverlayController { id: themeLauncherController; sourceComponent: themeOverlay }
    LazyOverlayController { id: settingsLauncherController; sourceComponent: settingsOverlay }
    Component {
        id: bluetoothOverlay
        BluetoothLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    LazyOverlayController { id: bluetoothLauncherController; sourceComponent: bluetoothOverlay }
    Component {
        id: audioOverlay
        AudioLauncher { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }
    LazyOverlayController { id: audioLauncherController; sourceComponent: audioOverlay }
    LazyOverlayController { id: powerMenuController; sourceComponent: powerOverlay }
    LazyOverlayController { id: commandCenterController; sourceComponent: menuOverlay }

    IpcHandler {
        target: root.monitorIndex === 0 ? "launcherPrimary" : "launcherExtra"
        function toggle(): void { appLauncherController.toggle() }
        function open(): void { appLauncherController.open() }
        function close(): void { appLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "clipboardPrimary" : "clipboardExtra"
        function toggle(): void { clipboardLauncherController.toggle() }
        function open(): void { clipboardLauncherController.open() }
        function close(): void { clipboardLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "emojiPrimary" : "emojiExtra"
        function toggle(): void { emojiLauncherController.toggle() }
        function open(): void { emojiLauncherController.open() }
        function close(): void { emojiLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "themePrimary" : "themeExtra"
        function toggle(): void { themeLauncherController.toggle() }
        function open(): void { themeLauncherController.open() }
        function close(): void { themeLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "settingsPrimary" : "settingsExtra"
        function toggle(): void { settingsLauncherController.toggle() }
        function open(): void { settingsLauncherController.open() }
        function close(): void { settingsLauncherController.close() }
        function widgets(): void { settingsLauncherController.invoke("widgets") }
        function dock(): void { settingsLauncherController.invoke("dock") }
        function osd(): void { settingsLauncherController.invoke("osd") }
        function dashboardleft(): void { root.settings.moveBarItem("dashboard", "left", "") }
        function dashboardcenter(): void { root.settings.moveBarItem("dashboard", "center", "") }
        function dashboardright(): void { root.settings.moveBarItem("dashboard", "right", "") }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "bluetoothWindowPrimary" : "bluetoothWindowExtra"
        function toggle(): void { bluetoothLauncherController.toggle() }
        function open(): void { bluetoothLauncherController.open() }
        function close(): void { bluetoothLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "audioPrimary" : "audioExtra"
        function toggle(): void { audioLauncherController.toggle() }
        function open(): void { audioLauncherController.open() }
        function close(): void { audioLauncherController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "powerPrimary" : "powerExtra"
        function toggle(): void { powerMenuController.toggle() }
        function open(): void { powerMenuController.open() }
        function close(): void { powerMenuController.close() }
    }
    IpcHandler {
        target: root.monitorIndex === 0 ? "menuPrimary" : "menuExtra"
        function toggle(): void { commandCenterController.toggle() }
        function open(): void { commandCenterController.open() }
        function close(): void { commandCenterController.close() }
    }
}
