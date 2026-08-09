import QtCore
import Quickshell

Settings {
    // Fuori dalla directory della shell: scrivere le impostazioni non deve
    // innescare l'auto-reload di Quickshell.
    location: "file://" + Quickshell.statePath("bar-settings.ini")
    category: "QuickshellBar"

    property int barHeight: 36
    property string barPosition: "top"
    readonly property bool barAtBottom: barPosition === "bottom"
    property int topMargin: 10
    property int leftMargin: 10
    property int rightMargin: 4
    property int barRadius: 4
    property int contentMargin: 10
    property int itemSpacing: 24
    property int barIconSpacing: 24
    property real glassOpacity: 0.7
    property bool barGlassPills: false
    property real barPillOpacity: 0.7
    property int barBorderWidth: 0
    property real barBorderOpacity: 0.08
    property string fontFamily: "Geist Mono"
    property bool showWorkspaces: true
    property bool showTray: true
    property bool showClock: true
    property bool showLauncherButton: true
    property int launcherButtonSize: 46
    property int workspaceSpacing: 4
    property int workspaceFocusedWidth: 28
    property int workspaceOccupiedWidth: 10
    property int workspaceEmptyWidth: 8
    property int workspaceIndicatorHeight: 8
    property int trayItemSize: 22
    property int trayIconSize: 18
    property int clockTimeSize: 14
    property int clockDateSize: 9
    property string barLeftItems: "workspaces"
    property string barCenterItems: "launcher"
    property string barRightItems: "tray,clock,dashboard,menu,notifications"
    property string sectionPresetData: "{}"
    property int dashboardWidth: 640
    property int dashboardHeight: 480
    property int dashboardCornerRadius: 10
    property int dashboardCardRadius: 12
    property bool dashboardShowSeconds: false
    property int bluetoothWidth: 360
    property int bluetoothHeight: 480
    property int weatherRefreshMinutes: 10
    property string weatherLocation: "Padua"
    property int systemRefreshSeconds: 60
    property int mediaCardRadius: 16
    property int mediaCoverRadius: 14
    property int mediaCoverSize: 130
    property int mediaPositionInterval: 500
    property bool mediaDecorations: true
    property bool mediaAnimations: true
    property int nowPlayingIconSize: 13
    property int nowPlayingTitleSize: 11
    property int nowPlayingArtistSize: 10
    property int bluetoothIconSize: 17
    property int launcherWidth: 580
    property int launcherHeight: 420
    property int launcherRadius: 22
    property int launcherRowHeight: 38
    property int launcherOpenDuration: 360
    property int launcherDropDuration: 440
    property int launcherCloseDuration: 180
    property int launcherListResetDuration: 90
    property bool launcherAnimations: true
    // Archivio interno dei punteggi d'uso dell'App Launcher.
    property string launcherUsageData: "{}"
    // Archivio interno degli utilizzi dei dispositivi Bluetooth.
    property string bluetoothUsageData: "{}"
    property bool showOsd: true
    property int osdDuration: 1500
    property int osdTopOffset: 5
    property int osdCardHeight: 52
    property int osdCardRadius: 14
    property real osdBackgroundOpacity: 0.55
    property int osdIconSize: 28
    property int osdBarWidth: 120
    property int osdBarHeight: 8
    property int osdLabelSize: 12
    property int osdSpacing: 10
    property int osdSlideDuration: 200
    property int osdFadeDuration: 140
    property int osdFillDuration: 220
    property int openDuration: 260
    property int closeDuration: 220
    property string notificationDrawerSide: "right"
    property int notificationDrawerRadius: 10
    property int notificationPopupRadius: 12
    property int notificationPopupDecay: 5000
    property bool notificationPopupDecayEnabled: true
    property bool showDock: true
    property string dockItems: "zen,kitty,org.gnome.Nautilus,spotify,obsidian,steam"
    property int dockIconSize: 52
    property int dockSpacing: 6
    property int dockPanelHorizontalPadding: 12
    property int dockBottomMargin: 4
    property int dockIconRadius: 11
    property real dockScaleFactor: 0.38
    property int dockFalloff: 2
    property bool dockIconBackground: true
    property bool dockPanelBackground: false
    property real dockPanelOpacity: 0.7
    property int dockPanelRadius: 16
    property int dockPanelThickness: 3
    property real dockPanelWidth: 1.0
    property int dockPanelBottomMargin: 0
    property string dockPanelColor: "glass"
    property bool dockAutoHide: true
    property int dockRevealSize: 3
    property int dockAnimationDuration: 280
    property int dockSequentialDelay: 25

    // Settings precedenti potevano salvare l'etichetta tradotta invece del
    // valore stabile. Normalizzarla qui evita che una modalità sconosciuta
    // lasci la PanelWindow senza un ancoraggio verticale valido.
    onBarPositionChanged: {
        if (barPosition === "Basso") barPosition = "bottom"
        else if (barPosition !== "top" && barPosition !== "bottom") barPosition = "top"
    }

    readonly property var sectionPresetKeys: ({
        bar: [
            "barHeight", "barPosition", "topMargin", "leftMargin", "rightMargin", "barRadius",
            "contentMargin", "itemSpacing", "barIconSpacing", "glassOpacity", "barGlassPills", "barPillOpacity", "barBorderWidth",
            "barBorderOpacity"
        ],
        widgets: [
            "fontFamily", "showWorkspaces", "showTray", "showClock",
            "showLauncherButton", "launcherButtonSize", "workspaceSpacing",
            "workspaceFocusedWidth", "workspaceOccupiedWidth", "workspaceEmptyWidth",
            "workspaceIndicatorHeight", "trayItemSize", "trayIconSize",
            "clockTimeSize", "clockDateSize", "nowPlayingIconSize",
            "nowPlayingTitleSize", "nowPlayingArtistSize", "barLeftItems",
            "barCenterItems", "barRightItems"
        ],
        dashboard: [
            "dashboardWidth", "dashboardHeight", "dashboardCornerRadius",
            "dashboardCardRadius", "dashboardShowSeconds", "weatherRefreshMinutes",
            "weatherLocation", "systemRefreshSeconds", "mediaCardRadius",
            "mediaCoverRadius", "mediaCoverSize", "mediaPositionInterval",
            "mediaDecorations", "mediaAnimations", "openDuration", "closeDuration"
        ],
        launcher: [
            "launcherWidth", "launcherHeight", "launcherRadius", "launcherRowHeight",
            "launcherOpenDuration", "launcherDropDuration", "launcherCloseDuration",
            "launcherListResetDuration", "launcherAnimations"
        ],
        osd: [
            "showOsd", "osdDuration", "osdTopOffset", "osdCardHeight",
            "osdCardRadius", "osdBackgroundOpacity", "osdIconSize",
            "osdBarWidth", "osdBarHeight", "osdLabelSize", "osdSpacing",
            "osdSlideDuration", "osdFadeDuration", "osdFillDuration"
        ],
        dock: [
            "showDock", "dockItems", "dockIconSize", "dockSpacing",
            "dockPanelHorizontalPadding", "dockBottomMargin", "dockIconRadius",
            "dockScaleFactor", "dockFalloff", "dockIconBackground", "dockPanelBackground",
            "dockPanelOpacity", "dockPanelRadius", "dockPanelThickness", "dockPanelWidth",
            "dockPanelBottomMargin", "dockPanelColor", "dockAutoHide",
            "dockRevealSize", "dockAnimationDuration", "dockSequentialDelay"
        ],
        bluetooth: [
            "bluetoothWidth", "bluetoothHeight", "bluetoothIconSize"
        ],
        notifications: [
            "notificationDrawerSide", "notificationDrawerRadius", "notificationPopupRadius",
            "notificationPopupDecay", "notificationPopupDecayEnabled"
        ]
    })

    function _items(value) {
        return value.split(",").map(item => item.trim()).filter(item => item !== "")
    }
    // Il tipo Qt Settings salva le proprietà con un timer di ~500 ms. Se la
    // shell viene terminata (riavvio/reboot) in quella finestra la modifica
    // viene persa e il dock torna all'elenco precedente. Scrivere qui subito
    // il valore e sincronizzare il file elimina la finestra di perdita.
    function persistDockItems(value) {
        dockItems = value
        setValue("dockItems", value)
        sync()
    }
    function moveBarItem(item, zone, beforeItem) {
        const zones = {
            left: _items(barLeftItems),
            center: _items(barCenterItems),
            right: _items(barRightItems)
        }
        for (const name of ["left", "center", "right"])
            zones[name] = zones[name].filter(value => value !== item)

        // Prima rimuove il widget da tutte le zone. Evita che durante gli
        // aggiornamenti reattivi esistano due istanze (e due handler IPC).
        barLeftItems = zones.left.join(",")
        barCenterItems = zones.center.join(",")
        barRightItems = zones.right.join(",")

        const destination = zones[zone]
        const beforeIndex = beforeItem ? destination.indexOf(beforeItem) : -1
        if (beforeIndex >= 0) destination.splice(beforeIndex, 0, item)
        else destination.push(item)
        this["bar" + zone.charAt(0).toUpperCase() + zone.slice(1) + "Items"] = destination.join(",")

    }
    function removeBarItem(item) {
        barLeftItems = _items(barLeftItems).filter(value => value !== item).join(",")
        barCenterItems = _items(barCenterItems).filter(value => value !== item).join(",")
        barRightItems = _items(barRightItems).filter(value => value !== item).join(",")
    }
    function _sectionPresets() {
        try {
            return JSON.parse(sectionPresetData || "{}")
        } catch (error) {
            console.warn("BarSettings: archivio profili non valido", error)
            return {}
        }
    }
    function sectionPresetSaved(section, slot) {
        const presets = _sectionPresets()
        return Boolean(presets[section] && presets[section][slot])
    }
    function saveSectionPreset(section, slot) {
        const keys = sectionPresetKeys[section]
        if (!keys) return
        const snapshot = {}
        for (const key of keys) snapshot[key] = this[key]
        const presets = _sectionPresets()
        if (!presets[section]) presets[section] = {}
        presets[section][slot] = snapshot
        sectionPresetData = JSON.stringify(presets)
    }
    function loadSectionPreset(section, slot) {
        const keys = sectionPresetKeys[section]
        const presets = _sectionPresets()
        const snapshot = presets[section] ? presets[section][slot] : null
        if (!keys || !snapshot) return
        for (const key of keys) {
            if (snapshot[key] !== undefined) this[key] = snapshot[key]
        }
    }
    function resetDefaults() {
        barHeight = 36; barPosition = "top"; topMargin = 10; leftMargin = 10; rightMargin = 4
        barRadius = 4; contentMargin = 10; itemSpacing = 24; barIconSpacing = 24; glassOpacity = 0.7
        barGlassPills = false
        barPillOpacity = 0.7
        barBorderWidth = 0; barBorderOpacity = 0.08; fontFamily = "Geist Mono"
        showWorkspaces = true; showTray = true; showClock = true; showLauncherButton = true
        launcherButtonSize = 46; workspaceSpacing = 4; workspaceFocusedWidth = 28
        workspaceOccupiedWidth = 10; workspaceEmptyWidth = 8; workspaceIndicatorHeight = 8
        trayItemSize = 22; trayIconSize = 18; clockTimeSize = 14; clockDateSize = 9
        barLeftItems = "workspaces"; barCenterItems = "launcher"
        barRightItems = "tray,clock,dashboard,menu,notifications"
        dashboardWidth = 640; dashboardHeight = 480
        dashboardCornerRadius = 10; dashboardCardRadius = 12
        dashboardShowSeconds = false; weatherRefreshMinutes = 10
        weatherLocation = "Padua"; systemRefreshSeconds = 60; mediaCardRadius = 16; mediaCoverRadius = 14; mediaCoverSize = 130
        mediaPositionInterval = 500; mediaDecorations = true; mediaAnimations = true
        nowPlayingIconSize = 13; nowPlayingTitleSize = 11; nowPlayingArtistSize = 10
        bluetoothIconSize = 17
        bluetoothWidth = 360; bluetoothHeight = 480
        launcherWidth = 580; launcherHeight = 420; launcherRadius = 22
        launcherRowHeight = 38; launcherOpenDuration = 360; launcherDropDuration = 440
        launcherCloseDuration = 180; launcherListResetDuration = 90; launcherAnimations = true
        showOsd = true; osdDuration = 1500; osdTopOffset = 5; osdCardHeight = 52
        osdCardRadius = 14; osdBackgroundOpacity = 0.55; osdIconSize = 28
        osdBarWidth = 120; osdBarHeight = 8; osdLabelSize = 12; osdSpacing = 10
        osdSlideDuration = 200; osdFadeDuration = 140; osdFillDuration = 220
        openDuration = 260; closeDuration = 220
        notificationDrawerSide = "right"
        notificationDrawerRadius = 10; notificationPopupRadius = 12
        notificationPopupDecay = 5000; notificationPopupDecayEnabled = true
        showDock = true
        dockItems = "zen,kitty,org.gnome.Nautilus,spotify,obsidian,steam"
        dockIconSize = 52; dockSpacing = 6; dockPanelHorizontalPadding = 12
        dockBottomMargin = 4
        dockIconRadius = 11; dockScaleFactor = 0.38; dockFalloff = 2
        dockIconBackground = true
        dockPanelBackground = false; dockPanelOpacity = 0.7; dockPanelRadius = 16; dockPanelThickness = 3
        dockPanelWidth = 1.0; dockPanelBottomMargin = 0; dockPanelColor = "glass"
        dockAutoHide = true; dockRevealSize = 3
        dockAnimationDuration = 280
        dockSequentialDelay = 25
    }
}
