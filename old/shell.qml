// ╔══════════════════════════════════════════════════════════╗
// ║           QuickShell Config — Wallust + Glassmorphism    ║
// ║           Hyprland · playerctl · Sidebar Launcher        ║
// ╚══════════════════════════════════════════════════════════╝

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

import "modules"

ShellRoot {
    id: shell

    property bool launcherOpen: false

    // ── Primary top bar ───────────────────────────────────────
    PanelWindow {
        id: primaryBar
        screen: Quickshell.screens[0]

        anchors { top: true; left: true; right: true }
        implicitHeight: 40
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: 40
        WlrLayershell.namespace: "shell:bar:primary"

        WallustColors { id: wallust }

        TopBar {
            anchors.fill: parent
            colors: wallust
            notifCount: notifCenter.unreadCount
            onLauncherToggled: shell.launcherOpen = !shell.launcherOpen
        }
    }

    // ── Top bar on extra screens ──────────────────────────────
    Variants {
        model: Quickshell.screens.filter(s => s !== Quickshell.screens[0])

        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 40
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.exclusiveZone: 40
            WlrLayershell.namespace: "shell:bar:extra"

            TopBar {
                anchors.fill: parent
                colors: wallust
                onLauncherToggled: shell.launcherOpen = !shell.launcherOpen
            }
        }
    }

    // ── Launcher sidebar ──────────────────────────────────────
    PanelWindow {
        screen: Quickshell.screens[0]
        anchors { top: true; left: true; bottom: true }

        implicitWidth: shell.launcherOpen ? 320 : 0
        color: "transparent"
        visible: shell.launcherOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: shell.launcherOpen ? 320 : 0
        WlrLayershell.namespace: "shell:launcher"
        WlrLayershell.keyboardFocus: shell.launcherOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        Behavior on implicitWidth {
            NumberAnimation { duration: 260; easing.type: Easing.OutExpo }
        }

        AppLauncher {
            anchors.fill: parent
            colors: wallust
            onClose: shell.launcherOpen = false
        }
    }

    // ── Notification overlay ──────────────────────────────────
    PanelWindow {
        screen: Quickshell.screens[0]
        anchors { top: true; right: true }
        implicitWidth: 360
        implicitHeight: 600
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "shell:notifications"

        NotificationCenter {
            id: notifCenter
            anchors.fill: parent
            anchors.topMargin: 48
            anchors.rightMargin: 8
            colors: wallust
        }
    }
}
