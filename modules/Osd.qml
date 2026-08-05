import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Overlay OSD: mostra OsdBar al centro dello schermo quando si cambia
// volume o luminosità, leggendo lo stato reale da wpctl/brightnessctl.
// Si attiva via IPC (target osdPrimary/osdExtra) e si nasconde da solo.
Scope {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0

    // --- stato condiviso con l'overlay ---
    property bool active: false
    property bool windowVisible: false
    property string icon: ""
    property real percent: 0          // 0.0 - 1.0
    property string valueText: ""
    property bool warmingUp: false

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property string sink: "@DEFAULT_AUDIO_SINK@"
    readonly property string volumeMutedIcon: ""
    readonly property string volumeOffIcon: ""
    readonly property string volumeLowIcon: ""
    readonly property string volumeHighIcon: ""
    readonly property string brightnessIcon: ""

    function focus() { // noop: l'OSD non deve rubare la tastiera
    }

    function show(iconText, percentValue, text) {
        if (!root.settings.showOsd) return
        screenSelector.selectFocusedScreen()
        icon = iconText
        percent = Math.max(0, Math.min(1, percentValue))
        valueText = text

        if (!windowVisible) {
            active = false
            windowVisible = true
            Qt.callLater(function() {
                if (!root.windowVisible) return
                root.active = true
                hideTimer.restart()
            })
        } else {
            active = true
            hideTimer.restart()
        }
    }

    // --- volume (reattivo via pactl subscribe, niente polling) ---
    property bool volumeMuted: false
    property real lastVolume: -1

    function volume() {
        root.warmingUp = true
        if (!volumeSubProc.running) volumeSubProc.running = true
    }

    // Processo persistente che ascolta gli eventi WirePlumber. Appena il
    // volume del sink cambia arriva "Event 'change' on sink", che innesca
    // una sola lettura di wpctl: lazy (reagisce solo ai cambi reali) e
    // immediato, invece di un polling a tempo.
    Process {
        id: volumeSubProc
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.trim().match(/Event 'change' on sink\b/))
                    volumeProc.running = true
            }
        }
    }

    Process {
        id: volumeProc
        command: ["wpctl", "get-volume", root.sink]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const match = data.trim().match(/Volume:\s*([0-9.]+)(?:\s*\[(MUTED)\])?/)
                if (!match) return
                const muted = match[2] === "MUTED"
                const value = Math.max(0, Math.min(1, parseFloat(match[1])))
                const changed = root.lastVolume !== value || root.volumeMuted !== muted
                root.lastVolume = value
                root.volumeMuted = muted
                if (!changed) return
                root.show(muted ? root.volumeMutedIcon
                          : (value <= 0 ? root.volumeOffIcon
                          : (value < 0.5 ? root.volumeLowIcon : root.volumeHighIcon)),
                          muted ? 0 : value,
                          muted ? "Muto" : Math.round(value * 100) + "%")
            }
        }
    }

    // --- luminosità ---
    function brightness() {
        root.warmingUp = true
        brightnessMaxProc.running = true
    }

    Process {
        id: brightnessMaxProc
        command: ["brightnessctl", "max"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const max = parseInt(data.trim())
                if (!isNaN(max) && max > 0) root._maxBrightness = max
                brightnessGetProc.running = true
            }
        }
    }

    property int _maxBrightness: 100
    Process {
        id: brightnessGetProc
        command: ["brightnessctl", "get"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const current = parseInt(data.trim())
                if (!isNaN(current) && root._maxBrightness > 0)
                    root.show(root.brightnessIcon, current / root._maxBrightness,
                              Math.round(100 * current / root._maxBrightness) + "%")
            }
        }
    }

    Timer {
        id: hideTimer
        interval: root.settings.osdDuration
        onTriggered: root.active = false
    }

    Connections {
        target: root.settings
        function onShowOsdChanged() {
            if (!root.settings.showOsd) root.active = false
        }
    }

    // Avvia il conto alla rovescia anche se l'OSD non è mai stato mostrato
    // prima (warmingUp -> active) mantenendo lo stato coerente.
    onWarmingUpChanged: {
        if (root.warmingUp) hideTimer.restart()
    }

    PanelWindow {
        id: osdWindow
        visible: root.windowVisible
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:osd:primary" : "shell:osd:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        // L'OSD è solo visivo: una regione vuota lascia passare tutti gli
        // input del puntatore alle finestre sottostanti.
        mask: Region {}

        // Sfondo scuro che copre l'intero schermo con `root.active`.
        // Non intercetta input: la barra OSD non deve bloccare nulla.
        Item {
            anchors.fill: parent

            Rectangle {
                id: card
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: root.settings.topMargin + root.settings.barHeight
                    + root.settings.osdTopOffset
                color: Qt.alpha(root.colors.base, root.settings.osdBackgroundOpacity)
                radius: root.settings.osdCardRadius
                implicitWidth: osdBarContent.implicitWidth + 26
                implicitHeight: root.settings.osdCardHeight
                opacity: root.active ? 1 : 0

                transform: Translate {
                    id: cardTranslate
                    y: root.active ? 0
                        : -(root.settings.barHeight / 2 + root.settings.osdTopOffset)

                    Behavior on y {
                        NumberAnimation {
                            duration: root.settings.osdSlideDuration
                            easing.type: Easing.Linear
                            onFinished: {
                                if (!root.active)
                                    root.windowVisible = false
                            }
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: root.settings.osdFadeDuration
                        easing.type: root.active ? Easing.InExpo : Easing.OutExpo
                    }
                }

                OsdBar {
                    id: osdBarContent
                    anchors.centerIn: parent
                    colors: root.colors
                    settings: root.settings
                    icon: root.icon
                    percent: root.percent
                    valueText: root.valueText
                }
            }
        }
    }

    // --- IPC ---
    IpcHandler {
        target: root.monitorIndex === 0 ? "osdPrimary" : "osdExtra"
        function volume(): void { root.volume() }
        function brightness(): void { root.brightness() }
        function close(): void { root.active = false }
    }
}
