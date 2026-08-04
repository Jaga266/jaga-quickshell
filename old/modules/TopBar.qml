// modules/TopBar.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import "."

Item {
    id: root
    required property var colors
    property int notifCount: 0
    signal launcherToggled

    // ── Background ────────────────────────────────────────────
    GlassRect {
        anchors.fill: parent
        anchors.margins: 4
        radius: 12
        colors: root.colors
    }

    // ── LEFT ─────────────────────────────────────────────────
    RowLayout {
        id: leftSection
        anchors {
            left: parent.left
            leftMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 6

        BarButton {
            colors: root.colors
            icon: "󰣨"
            tooltip: "Applications"
            onClicked: root.launcherToggled()
        }

        WorkspaceBar { colors: root.colors }
    }

    // ── CENTER — Clock (truly centered) ──────────────────────
    ClockWidget {
        colors: root.colors
        anchors.centerIn: parent
    }

    // ── RIGHT ─────────────────────────────────────────────────
    RowLayout {
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 2

        NowPlaying   { colors: root.colors }
        VolumeWidget { colors: root.colors }
        NetworkWidget{ colors: root.colors }
        BatteryWidget{ colors: root.colors }
        NotifButton  { colors: root.colors; notifCount: root.notifCount }
    }
}
