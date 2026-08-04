import QtQuick
import Quickshell
import Quickshell.Io

import "."

Item {
    id: root
    required property var colors
    required property var settings
    required property var barWindow
    property int monitorIndex: 0
    property int settingsSection: 0
    property var dashboardButton: null
    readonly property bool dashboardOpen: dashboardButton ? dashboardButton.isOpen : false
    readonly property Item dashboardItem: dashboardButton ? dashboardButton.dashboardItem : null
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
        if (key === "nowPlaying") return nowPlayingComponent
        if (key === "cpuUsage") return cpuUsageComponent
        if (key === "ramUsage") return ramUsageComponent
        return null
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

    component BarZone: Row {
        spacing: root.settings.itemSpacing
        Repeater {
            model: parent.zoneModel
            delegate: Item {
                required property string modelData
                width: widgetLoader.item && widgetLoader.item.visible
                    ? widgetLoader.item.implicitWidth : 0
                height: root.settings.barHeight
                visible: !widgetLoader.item || widgetLoader.item.visible

                Loader {
                    id: widgetLoader
                    anchors.centerIn: parent
                    width: item ? item.implicitWidth : 0
                    height: item ? item.implicitHeight : 0
                    sourceComponent: root.componentFor(modelData)
                }
            }
        }
    }

    BarZone {
        property var zoneModel: root.zoneItems(root.settings.barLeftItems)
        anchors { left: parent.left; leftMargin: root.settings.contentMargin; verticalCenter: parent.verticalCenter }
    }
    BarZone {
        property var zoneModel: root.zoneItems(root.settings.barCenterItems)
        anchors.centerIn: parent
    }
    BarZone {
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
            visible: root.settings.showTray
            colors: root.colors
            settings: root.settings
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
            monitorIndex: root.monitorIndex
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
        BarActionButton {
            colors: root.colors
            controller: commandCenterController
            symbol: "⋯"
            symbolSize: 18
        }
    }
    Component {
        id: nowPlayingComponent
        NowPlayingBar { colors: root.colors; settings: root.settings }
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
        CommandCenter { colors: root.colors; settings: root.settings; monitorIndex: root.monitorIndex }
    }

    LazyOverlayController { id: appLauncherController; sourceComponent: appLauncherOverlay }
    LazyOverlayController { id: clipboardLauncherController; sourceComponent: clipboardOverlay }
    LazyOverlayController { id: themeLauncherController; sourceComponent: themeOverlay }
    LazyOverlayController { id: settingsLauncherController; sourceComponent: settingsOverlay }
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
        function dashboardleft(): void { root.settings.moveBarItem("dashboard", "left", "") }
        function dashboardcenter(): void { root.settings.moveBarItem("dashboard", "center", "") }
        function dashboardright(): void { root.settings.moveBarItem("dashboard", "right", "") }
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
