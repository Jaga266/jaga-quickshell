//@ pragma UseQApplication
// ^ Quickshell deve usare QApplication (serve per la system tray e certi servizi Qt).

// Import dei moduli di Quickshell e Qt.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// Import del modulo "modules" (la cartella modules/ nella stessa directory).
// QML auto-importa tutti i file .qml della cartella come componenti.
import "modules"

// ShellRoot = contenitore radice dell'intera shell Quickshell.
ShellRoot {
    // Crea UN'unica istanza del componente Colors (vedi modules/Colors.qml),
    // che legge colors.json (generato da Wallust) e fornisce la palette.
    // È "nascosto" (visible:false) ma condiviso da tutte le barre.
    Colors { id: themeColors }
    BarSettings { id: barSettings }
    Binding { target: themeColors; property: "glassOpacity"; value: barSettings.glassOpacity }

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

    // ---------------------------------------------------------------
    // BARRA PRIMARIA (monitor 0)
    // ---------------------------------------------------------------
    PanelWindow {
        id: primaryBarWindow
        screen: Quickshell.screens[0]   // primo monitor della lista
        anchors { top: true; left: true; right: true }  // ancorata in alto, si estende in larghezza
        margins { top: barSettings.topMargin; left: barSettings.leftMargin; right: barSettings.rightMargin }
        // Un'unica layer surface contiene barra e dashboard. L'exclusive zone
        // resta limitata alla barra, mentre il resto è un overlay.
        implicitHeight: barSettings.barHeight + barSettings.dashboardHeight
        color: "transparent"            // finestra trasparente: gli angoli arrotondati lasciano vedere lo sfondo

        // Integrazione WlrLayershell: come si piazza la finestra nel compositor.
        WlrLayershell.layer: WlrLayer.Top     // livello "top" (sopra le altre finestre)
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: barSettings.barHeight
        WlrLayershell.namespace: "shell:bar:primary"  // identificativo (utile per hyprctl layers)

        mask: Region {
            Region { item: primaryTopBar }
            Region {
                item: primaryTopBar.dashboardOpen ? primaryTopBar.dashboardItem : null
                intersection: Intersection.Combine
            }
        }

        // Sfondo della barra con angoli arrotondati (la finestra è trasparente).
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: barSettings.barHeight
            radius: barSettings.barRadius
            bottomLeftRadius: primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "left" ? 0 : barSettings.barRadius
            bottomRightRadius: primaryTopBar.dashboardOpen && primaryTopBar.dashboardPosition === "right" ? 0 : barSettings.barRadius
            color: themeColors.glass
            border.width: barSettings.barBorderWidth
            border.color: Qt.rgba(1, 1, 1, barSettings.barBorderOpacity)
        }

        // Contenuto della barra: la TopBar riempie l'intera finestra.
        TopBar {
            id: primaryTopBar
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: barSettings.barHeight
            colors: themeColors       // passa la palette condivisa
            settings: barSettings
            barWindow: primaryBarWindow
            monitorIndex: 0           // "questo è il monitor numero 0" -> workspace 1-5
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
            anchors { top: true; left: true; right: true }
            margins { top: barSettings.topMargin; left: barSettings.leftMargin; right: barSettings.rightMargin }
            implicitHeight: barSettings.barHeight + barSettings.dashboardHeight
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: barSettings.barHeight
            WlrLayershell.namespace: "shell:bar:extra"

            mask: Region {
                Region { item: extraTopBar }
                Region {
                    item: extraTopBar.dashboardOpen ? extraTopBar.dashboardItem : null
                    intersection: Intersection.Combine
                }
            }

            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: barSettings.barHeight
                radius: barSettings.barRadius
                bottomLeftRadius: extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "left" ? 0 : barSettings.barRadius
                bottomRightRadius: extraTopBar.dashboardOpen && extraTopBar.dashboardPosition === "right" ? 0 : barSettings.barRadius
                color: themeColors.glass
                border.width: barSettings.barBorderWidth
                border.color: Qt.rgba(1, 1, 1, barSettings.barBorderOpacity)
            }

            TopBar {
                id: extraTopBar
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: barSettings.barHeight
                colors: themeColors
                settings: barSettings
                barWindow: extraBarWindow
                monitorIndex: 1       // monitor extra -> workspace 6-10 (vedi WorkspaceBar)
            }
        }
    }
}
