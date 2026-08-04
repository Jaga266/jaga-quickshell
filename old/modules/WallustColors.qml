// modules/WallustColors.qml
// Reads ~/.cache/wallust/colors.json via cat process. Hot-reloads every 2 s.

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root
    visible: false; width: 0; height: 0

    // ── Palette (Catppuccin Mocha fallbacks) ──────────────────
    property color base:        "#1e1e2e"
    property color surface0:    "#313244"
    property color surface1:    "#45475a"
    property color overlay0:    "#6c7086"
    property color text:        "#cdd6f4"
    property color subtext:     "#a6adc8"
    property color accent:      "#cba6f7"
    property color green:       "#a6e3a1"
    property color red:         "#f38ba8"
    property color yellow:      "#f9e2af"
    property color blue:        "#89b4fa"
    property color teal:        "#94e2d5"

    property color glass:       Qt.rgba(0x1e/255, 0x1e/255, 0x2e/255, 0.55)
    property color glassBorder: Qt.rgba(1, 1, 1, 0.08)
    property color glassHover:  Qt.rgba(1, 1, 1, 0.06)

    property string _colorsPath: StandardPaths.writableLocation(StandardPaths.HomeLocation) +
                                  "/.cache/wallust/colors.json"

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: catProc.running = true
    }

    Process {
        id: catProc
        command: ["cat", root._colorsPath]
        stdout: SplitParser {
            splitMarker: ""
            onRead: (data) => { if (data.trim()) root._parse(data) }
        }
    }

    function _parse(raw) {
        try {
            const j = JSON.parse(raw)
            if (j.background) root.base     = j.background
            if (j.foreground) root.text     = j.foreground
            if (j.color7)     root.subtext  = j.color7
            if (j.color0)     root.surface0 = j.color0
            if (j.color8)     root.surface1 = j.color8
            if (j.color4)     root.overlay0 = j.color4
            if (j.color5)     root.accent   = j.color5
            if (j.color2)     root.green    = j.color2
            if (j.color1)     root.red      = j.color1
            if (j.color3)     root.yellow   = j.color3
            if (j.color4)     root.blue     = j.color4
            if (j.color6)     root.teal     = j.color6
            const b = Qt.color(root.base)
            root.glass      = Qt.rgba(b.r, b.g, b.b, 0.55)
            root.glassBorder= Qt.rgba(1, 1, 1, 0.08)
            root.glassHover = Qt.rgba(1, 1, 1, 0.06)
        } catch(e) {
            console.warn("WallustColors: parse error —", e)
        }
    }
}
