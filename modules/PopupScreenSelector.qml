import QtQuick
import Quickshell
import Quickshell.Hyprland

QtObject {
    id: root

    property int fallbackMonitorIndex: 0
    property var selectedScreen: fallbackScreen()

    function fallbackScreen() {
        return Quickshell.screens[root.fallbackMonitorIndex] || Quickshell.screens[0] || null
    }

    function selectFocusedScreen() {
        const focusedMonitor = Hyprland.focusedMonitor
        if (focusedMonitor) {
            const screens = Quickshell.screens
            for (let index = 0; index < screens.length; ++index) {
                const monitor = Hyprland.monitorFor(screens[index])
                if (monitor && monitor.name === focusedMonitor.name) {
                    root.selectedScreen = screens[index]
                    return
                }
            }
        }

        root.selectedScreen = fallbackScreen()
    }
}
