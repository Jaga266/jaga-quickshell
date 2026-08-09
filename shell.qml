//@ pragma UseQApplication
// ^ Quickshell deve usare QApplication (serve per la system tray e certi servizi Qt).

// Import dei moduli di Quickshell e Qt.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Import del modulo "modules" (la cartella modules/ nella stessa directory).
// QML auto-importa tutti i file .qml della cartella come componenti.
import "modules"

// ShellRoot = contenitore radice dell'intera shell Quickshell.
ShellRoot {
    id: shellRoot
    property bool barsVisible: true
    // Derivata direttamente dal valore persistito: durante il caricamento
    // delle Settings anche il vecchio valore "Basso" deve ancorare subito la
    // superficie al bordo inferiore.
    readonly property bool barAtBottom: barSettings.barPosition === "bottom"
        || barSettings.barPosition === "Basso"
    property real barVisualOpacity: barsVisible ? 1 : 0
    Behavior on barVisualOpacity {
        NumberAnimation {
            duration: 100
            easing.type: Easing.InOutCubic
        }
    }
    // Crea UN'unica istanza del componente Colors (vedi modules/Colors.qml),
    // che legge colors.json (generato da Wallust) e fornisce la palette.
    // È "nascosto" (visible:false) ma condiviso da tutte le barre.
    Colors { id: themeColors }
    BarSettings { id: barSettings }
    NotificationService { id: notificationsStore; colors: themeColors }
    Binding { target: themeColors; property: "glassOpacity"; value: barSettings.glassOpacity }

    NotificationDrawer {
        colors: themeColors
        settings: barSettings
        service: notificationsStore
    }

    NotificationPopupStack {
        colors: themeColors
        settings: barSettings
        service: notificationsStore
        screenTarget: Quickshell.screens[0]
    }

    Variants {
        model: Quickshell.screens.slice(1)
        NotificationPopupStack {
            required property var modelData
            colors: themeColors
            settings: barSettings
            service: notificationsStore
            screenTarget: modelData
        }
    }

    Dock {
        colors: themeColors
        settings: barSettings
        monitorIndex: 0
    }

    Variants {
        model: Quickshell.screens.slice(1).map((screen, index) => index + 1)
        Dock {
            required property int modelData
            colors: themeColors
            settings: barSettings
            monitorIndex: modelData
        }
    }

    Osd {
        colors: themeColors
        settings: barSettings
        monitorIndex: 0
    }

    // ---------------------------------------------------------------
    // BARRA PRIMARIA (monitor 0)
    // ---------------------------------------------------------------
    PanelWindow {
        id: primaryBarWindow
        screen: Quickshell.screens[0]   // primo monitor della lista
        anchors {
            // La superficie è ancorata a un solo bordo verticale. In basso
            // cresce verso l'alto; in alto cresce verso il basso.
            top: !shellRoot.barAtBottom
            bottom: shellRoot.barAtBottom
            left: true; right: true
        }
        margins {
            top: !shellRoot.barAtBottom ? barSettings.topMargin : 0
            bottom: shellRoot.barAtBottom ? barSettings.topMargin : 0
            left: barSettings.leftMargin; right: barSettings.rightMargin
        }
        // Un'unica layer surface contiene barra e dashboard. L'exclusive zone
        // resta limitata alla barra, mentre il resto è un overlay.
        // La finestra resta sempre mappata e a dimensione piena; nasconderla
        // avviene mantenendo l'albero QML montato, dipingendo trasparente il
        // contenuto e azzerando
        // exclusiveZone/mask. NON usare `visible` sulla finestra (al re-show
        // lascia un frame stantio) né collassare l'altezza a 0 (alla riespansione
        // il compositor mostra per un frame il vecchio buffer: pannello nero).
        implicitHeight: barSettings.barHeight + barSettings.dashboardHeight
        color: "transparent"            // finestra trasparente: gli angoli arrotondati lasciano vedere lo sfondo

        // Integrazione WlrLayershell: come si piazza la finestra nel compositor.
        WlrLayershell.layer: WlrLayer.Top     // livello "top" (sopra le altre finestre)
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        // Quando la barra è nascosta si rilascia lo spazio, si ignora
        // l'exclusion zone e si svuota l'input mask (la superficie resta
        // trasparente e non intercetta i click).
        exclusionMode: shellRoot.barsVisible ? ExclusionMode.Normal : ExclusionMode.Ignore
        exclusiveZone: shellRoot.barsVisible ? barSettings.barHeight : 0
        WlrLayershell.namespace: "shell:bar:primary"  // identificativo (utile per hyprctl layers)

        mask: Region {
            Region { item: shellRoot.barsVisible ? primaryTopBar : null }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.dashboardOpen) ? primaryTopBar.dashboardItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.launcherOpen) ? primaryTopBar.launcherItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.menuOpen) ? primaryTopBar.menuItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.bluetoothOpen) ? primaryTopBar.bluetoothItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.audioOpen) ? primaryTopBar.audioButton.audioItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && primaryTopBar.notificationOpen) ? primaryTopBar.notificationItem : null
                intersection: Intersection.Combine
            }
        }

        Item {
            anchors.fill: parent

            // Sfondo della barra con angoli arrotondati (la finestra è trasparente).
            Rectangle {
                x: 0
                y: shellRoot.barAtBottom ? parent.height - barSettings.barHeight : 0
                width: parent.width
                height: barSettings.barHeight
                radius: barSettings.barRadius
                topLeftRadius: (shellRoot.barAtBottom && ((primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "left")
                    || (primaryTopBar.launcherOpen && primaryTopBar.launcherPosition === "left")
                    || (primaryTopBar.menuOpen && primaryTopBar.menuPosition === "left")
                    || (primaryTopBar.bluetoothOpen && primaryTopBar.bluetoothPosition === "left")
                    || (primaryTopBar.audioOpen && primaryTopBar.audioPosition === "left")
                    || (primaryTopBar.notificationOpen && primaryTopBar.notificationPosition === "left"))) ? 0 : barSettings.barRadius
                topRightRadius: (shellRoot.barAtBottom && ((primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "right")
                    || (primaryTopBar.launcherOpen && primaryTopBar.launcherPosition === "right")
                    || (primaryTopBar.menuOpen && primaryTopBar.menuPosition === "right")
                    || (primaryTopBar.bluetoothOpen && primaryTopBar.bluetoothPosition === "right")
                    || (primaryTopBar.audioOpen && primaryTopBar.audioPosition === "right")
                    || (primaryTopBar.notificationOpen && primaryTopBar.notificationPosition === "right"))) ? 0 : barSettings.barRadius
                bottomLeftRadius: (primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "left")
                    || (primaryTopBar.launcherOpen && primaryTopBar.launcherPosition === "left")
                    || (primaryTopBar.menuOpen && primaryTopBar.menuPosition === "left")
                    || (primaryTopBar.bluetoothOpen && primaryTopBar.bluetoothPosition === "left")
                    || (primaryTopBar.audioOpen && primaryTopBar.audioPosition === "left")
                    || (primaryTopBar.notificationOpen && primaryTopBar.notificationPosition === "left") ? 0 : barSettings.barRadius
                bottomRightRadius: (primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "right")
                    || (primaryTopBar.launcherOpen && primaryTopBar.launcherPosition === "right")
                    || (primaryTopBar.menuOpen && primaryTopBar.menuPosition === "right")
                    || (primaryTopBar.bluetoothOpen && primaryTopBar.bluetoothPosition === "right")
                    || (primaryTopBar.audioOpen && primaryTopBar.audioPosition === "right")
                    || (primaryTopBar.notificationOpen && primaryTopBar.notificationPosition === "right") ? 0 : barSettings.barRadius
                color: Qt.rgba(themeColors.glass.r, themeColors.glass.g, themeColors.glass.b,
                    themeColors.glass.a * shellRoot.barVisualOpacity)
                border.width: barSettings.barBorderWidth
                border.color: Qt.rgba(themeColors.text.r, themeColors.text.g, themeColors.text.b,
                    themeColors.text.a * barSettings.barBorderOpacity * shellRoot.barVisualOpacity)
            }

            // Contenuto della barra: la TopBar riempie l'intera finestra.
            TopBar {
                id: primaryTopBar
                x: 0
                y: shellRoot.barAtBottom ? parent.height - barSettings.barHeight : 0
                width: parent.width
                height: barSettings.barHeight
                colors: themeColors       // passa la palette condivisa
                settings: barSettings
                notificationService: notificationsStore
                barWindow: primaryBarWindow
                monitorIndex: 0           // "questo è il monitor numero 0" -> workspace 1-5
                barVisible: shellRoot.barsVisible
                visualOpacity: shellRoot.barVisualOpacity
            }
        }
    }

    // ---------------------------------------------------------------
    // BARRERA EXTRA (tutti gli altri monitor)
    // ---------------------------------------------------------------
    // "Variants" istanzia il suo contenuto una volta per ogni elemento del model.
    Variants {
        // model = tutti gli schermi tranne il primo (monitor 0).
        model: Quickshell.screens.filter(s => s !== Quickshell.screens[0])

        // Contenuto ripetuto per ogni monitor extra:
        PanelWindow {
            id: extraBarWindow
            required property var modelData   // il singolo schermo passato da Variants
            screen: modelData
            anchors {
                top: !shellRoot.barAtBottom
                bottom: shellRoot.barAtBottom
                left: true; right: true
            }
            margins {
                top: !shellRoot.barAtBottom ? barSettings.topMargin : 0
                bottom: shellRoot.barAtBottom ? barSettings.topMargin : 0
                left: barSettings.leftMargin; right: barSettings.rightMargin
            }
            implicitHeight: barSettings.barHeight + barSettings.dashboardHeight
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: shellRoot.barsVisible ? ExclusionMode.Normal : ExclusionMode.Ignore
            exclusiveZone: shellRoot.barsVisible ? barSettings.barHeight : 0
            WlrLayershell.namespace: "shell:bar:extra"

            mask: Region {
                Region { item: shellRoot.barsVisible ? extraTopBar : null }
                Region {
                    item: (shellRoot.barsVisible && extraTopBar.dashboardOpen) ? extraTopBar.dashboardItem : null
                    intersection: Intersection.Combine
                }
                Region {
                    item: (shellRoot.barsVisible && extraTopBar.launcherOpen) ? extraTopBar.launcherItem : null
                    intersection: Intersection.Combine
                }
                Region {
                    item: (shellRoot.barsVisible && extraTopBar.menuOpen) ? extraTopBar.menuItem : null
                    intersection: Intersection.Combine
                }
                Region {
                    item: (shellRoot.barsVisible && extraTopBar.bluetoothOpen) ? extraTopBar.bluetoothItem : null
                    intersection: Intersection.Combine
                }
            Region {
                item: (shellRoot.barsVisible && extraTopBar.audioOpen) ? extraTopBar.audioButton.audioItem : null
                intersection: Intersection.Combine
            }
            Region {
                item: (shellRoot.barsVisible && extraTopBar.notificationOpen) ? extraTopBar.notificationItem : null
                intersection: Intersection.Combine
            }
            }

            Item {
                anchors.fill: parent

                Rectangle {
                    x: 0
                    y: shellRoot.barAtBottom ? parent.height - barSettings.barHeight : 0
                    width: parent.width
                    height: barSettings.barHeight
                    radius: barSettings.barRadius
                    topLeftRadius: (shellRoot.barAtBottom && ((extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "left")
                        || (extraTopBar.launcherOpen && extraTopBar.launcherPosition === "left")
                        || (extraTopBar.menuOpen && extraTopBar.menuPosition === "left")
                        || (extraTopBar.bluetoothOpen && extraTopBar.bluetoothPosition === "left")
                        || (extraTopBar.audioOpen && extraTopBar.audioPosition === "left")
                        || (extraTopBar.notificationOpen && extraTopBar.notificationPosition === "left"))) ? 0 : barSettings.barRadius
                    topRightRadius: (shellRoot.barAtBottom && ((extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "right")
                        || (extraTopBar.launcherOpen && extraTopBar.launcherPosition === "right")
                        || (extraTopBar.menuOpen && extraTopBar.menuPosition === "right")
                        || (extraTopBar.bluetoothOpen && extraTopBar.bluetoothPosition === "right")
                        || (extraTopBar.audioOpen && extraTopBar.audioPosition === "right")
                        || (extraTopBar.notificationOpen && extraTopBar.notificationPosition === "right"))) ? 0 : barSettings.barRadius
                    bottomLeftRadius: (extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "left")
                        || (extraTopBar.launcherOpen && extraTopBar.launcherPosition === "left")
                        || (extraTopBar.menuOpen && extraTopBar.menuPosition === "left")
                        || (extraTopBar.bluetoothOpen && extraTopBar.bluetoothPosition === "left")
                        || (extraTopBar.audioOpen && extraTopBar.audioPosition === "left")
                        || (extraTopBar.notificationOpen && extraTopBar.notificationPosition === "left") ? 0 : barSettings.barRadius
                    bottomRightRadius: (extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "right")
                        || (extraTopBar.launcherOpen && extraTopBar.launcherPosition === "right")
                        || (extraTopBar.menuOpen && extraTopBar.menuPosition === "right")
                        || (extraTopBar.bluetoothOpen && extraTopBar.bluetoothPosition === "right")
                        || (extraTopBar.audioOpen && extraTopBar.audioPosition === "right")
                        || (extraTopBar.notificationOpen && extraTopBar.notificationPosition === "right") ? 0 : barSettings.barRadius
                    color: Qt.rgba(themeColors.glass.r, themeColors.glass.g, themeColors.glass.b,
                        themeColors.glass.a * shellRoot.barVisualOpacity)
                    border.width: barSettings.barBorderWidth
                    border.color: Qt.rgba(themeColors.text.r, themeColors.text.g, themeColors.text.b,
                        themeColors.text.a * barSettings.barBorderOpacity * shellRoot.barVisualOpacity)
                }

                TopBar {
                    id: extraTopBar
                    x: 0
                    y: shellRoot.barAtBottom ? parent.height - barSettings.barHeight : 0
                    width: parent.width
                    height: barSettings.barHeight
                    colors: themeColors
                    settings: barSettings
                    notificationService: notificationsStore
                    barWindow: extraBarWindow
                    monitorIndex: 1       // monitor extra -> workspace 6-10 (vedi WorkspaceBar)
                    barVisible: shellRoot.barsVisible
                    visualOpacity: shellRoot.barVisualOpacity
                }
            }
        }
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { shellRoot.barsVisible = !shellRoot.barsVisible }
        function open(): void { shellRoot.barsVisible = true }
        function close(): void { shellRoot.barsVisible = false }
    }
}
