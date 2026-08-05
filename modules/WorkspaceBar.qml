import QtQuick
import Quickshell
import Quickshell.Hyprland   // Hyprland.* (workspaces, toplevels, dispatch)
import Quickshell.Widgets    // DesktopEntries, IconImage

// Barra dei workspace: una "capsula" per ognuno dei 5 workspace del monitor.
// Click sinistro = focalizza il workspace. Click destro = tooltip con le icone delle app aperte.
Row {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0          // 0 -> workspace 1-5 ; 1 -> workspace 6-10
    property int openWs: -1               // quale tooltip è aperto (-1 = nessuno). "uno alla volta".
    spacing: root.settings.workspaceSpacing

    // lastIpcObject (che contiene `class`) NON viene aggiornato quando si apre una finestra:
    // l'evento openwindow mette solo address/title/workspace. La classe arriva solo dal
    // "j/clients" di refreshToplevels(). Questo Timer lo riesegue ogni 3s (una sola barra: monitorIndex 0).
    Timer {
        running: root.monitorIndex === 0
        interval: 3000
        repeat: true
        onTriggered: Hyprland.refreshToplevels()
    }

    // Workspace con almeno una finestra urgente. Gli eventi "urgent" di Hyprland
    // aggiornano la property `urgent` dei singoli Toplevel, ma una `values` di Quickshell
    // NON viene rivalutata al cambio di una property interna: serve quindi un poll periodico.
    property var urgentWsIds: []
    Timer {
        running: root.monitorIndex === 0
        interval: 400
        repeat: true
        onTriggered: root.urgentWsIds =
            Hyprland.toplevels.values
                .filter(w => w.urgent && w.workspace)
                .map(w => w.workspace.id)
    }

    // Repeater statico: genera SEMPRE 5 capsule (workspace numbering fisso).
    Repeater {
        model: 5

        delegate: Item {
            id: capsule
            required property int index    // 0..4, fornito dal Repeater

            // ID del workspace: su monitor 0 sono 1-5, sugli altri 6-10.
            property int wsId: root.monitorIndex === 0 ? index + 1 : index + 6

            // Il workspace (o undefined). `.values` è un array JS reattivo che segue lo stato di Hyprland.
            property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)

            // True se questo è il workspace con il focus globale da tastiera (reattivo).
            property bool isActive: Hyprland.focusedWorkspace?.id === wsId

            // True se almeno una finestra di questo workspace è urgente.
            property bool isUrgent: root.urgentWsIds.includes(wsId)

            // Il ProxyWindow della barra a cui appartengo (per ancorare il tooltip). Vedi sotto.
            property var barWindow: QsWindow.window

            // Finestre aperte su QUESTO workspace (reattivo via `.values`).
            property var winList: Hyprland.toplevels.values.filter(w => w.workspace?.id === wsId)

            // True se questo tooltip è quello attualmente aperto.
            // (Qui serve una property intermedia: in QML gli handler onXChanged si agganciano solo a property locali.)
            property bool isTooltipOpen: root.openWs === wsId
            onIsTooltipOpenChanged: {
                // Se il tooltip di UN ALTRO workspace si apre, chiudo il mio.
                if (!isTooltipOpen && popupLoader.item) popupLoader.item.visible = false
            }

            // Icone delle app: classi uniche delle finestre -> DesktopEntry -> {icon, name}.
            property var appIcons: {
                // Riferimento a `.values.length` per far rivalutare il binding dopo il caricamento
                // asincrono dei DesktopEntries all'avvio.
                DesktopEntries.applications.values.length
                return winList
                    .map(w => w.lastIpcObject?.class)              // classe della finestra (es. "kitty")
                    .filter((cls, i, arr) => cls && arr.indexOf(cls) === i)   // dedup per classe
                    .map(cls => DesktopEntries.heuristicLookup(cls))          // classe -> entry .desktop
                    .filter(e => e && e.icon)                                  // salta quelle senza icona
                    .map(e => ({ icon: e.icon, name: e.name || "" }))
            }

            // Apre/chiude il tooltip. `root.openWs` garantisce che ce ne sia solo uno.
            function toggle() {
                const show = root.openWs !== capsule.wsId   // già aperto? -> chiudi, altrimenti apri
                root.openWs = show ? capsule.wsId : -1      // aggiorna "quale è aperto" (propaga onIsTooltipOpenChanged)

                if (show && appIcons.length > 0) Qt.callLater(capsule.showPopup)
                else if (popupLoader.item) popupLoader.item.visible = false
            }

            function showPopup() {
                const popup = popupLoader.item
                if (!popup || !capsule.isTooltipOpen) return
                // Posiziono il tooltip RISPETTO ALLA BARRA (anchor.rect, non x/y: PopupWindow non ha x/y).
                const r = QsWindow.window.itemRect(capsule)
                popup.anchor.rect = Qt.rect(r.x, r.y + 12, r.width, r.height)
                popup.visible = true
            }

            // ----- Aspetto della capsula -----
            width: isActive ? root.settings.workspaceFocusedWidth
                : (ws ? root.settings.workspaceOccupiedWidth : root.settings.workspaceEmptyWidth)
            height: root.settings.workspaceIndicatorHeight

            // Animazione fluida del cambio di larghezza.
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            // Il "pallino" colorato.
            Rectangle {
                anchors.fill: parent
                radius: height / 2                 // tondo
                color: {
                    if (isUrgent) return root.colors.accent       // workspace urgente -> accent (ex colore attivo)
                    if (isActive) return root.colors.surface1     // workspace attivo -> come quelli con finestre
                    if (ws) return root.colors.surface1           // workspace con finestre -> surface1
                    return root.colors.subtext                    // workspace vuoto -> color7
                }
                Behavior on color { ColorAnimation { duration: 200 } }
            }

            // Interazione con il mouse.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        capsule.toggle()    // click destro -> tooltip app
                    } else {
                        // Click sinistro -> foca il workspace.
                        // Sintassi LUA obbligatoria: con allow_ll_dispatch attivo il dispatch standard fallisce.
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })")
                    }
                }
            }

            // ----- Tooltip con le icone delle app -----
            // È un PopupWindow figlio della capsula (se fosse figlio della barra, la barra lo clipperebbe).
            LazyLoader {
                id: popupLoader
                active: capsule.isTooltipOpen && capsule.appIcons.length > 0
                onItemChanged: Qt.callLater(capsule.showPopup)

                PopupWindow {
                    visible: false               // SI IMPOSTA SOLO in modo imperativo (toggle), mai come binding
                color: "transparent"         // il rettangolo interno dipinge il contenuto

                // grabFocus: il tooltip è un xdg_popup con grab -> un click fuori lo chiude da solo.
                grabFocus: false

                // Se si chiude da solo (click fuori / dismiss), resetta openWs così il prossimo
                // toggle di questa capsula la riapre con un solo click.
                onVisibleChanged: {
                    if (!visible && root.openWs === capsule.wsId) root.openWs = -1
                }

                // Ancorato alla BARRA (non a un item): anchor.item fallisce perché la
                // mapFromItem cross-window restituisce (0,0). anchor.rect viene settato in toggle().
                anchor.window: capsule.barWindow
                anchor.edges: Edges.Bottom | Edges.HorizontalCenter   // punto di ancoraggio: bordo sotto la capsula, centrato
                anchor.gravity: Edges.Bottom | Edges.HorizontalCenter // si espande in basso e al centro

                // Dimensioni adattive al contenuto (riga di icone + padding).
                implicitWidth: iconsRow.implicitWidth + 16
                implicitHeight: iconsRow.implicitHeight + 10

                // Sfondo del tooltip: rettangolo arrotondato con bordo.
                    Rectangle {
                        anchors.fill: parent
                        color: root.colors.surface1
                        radius: 8
                        border.color: root.colors.overlay0
                        border.width: 1

                    // Riga orizzontale di icone centrata.
                        Row {
                            id: iconsRow
                            anchors.centerIn: parent
                            spacing: 6
                        // Un'icona per app aperta sul workspace.
                            Repeater {
                                model: capsule.appIcons
                                delegate: Item {
                                    required property var modelData   // {icon, name} dell'app
                                    width: 26
                                    height: 26
                                    IconImage {
                                        width: 22
                                        height: 22
                                        anchors.centerIn: parent
                                        source: "image://icon/" + modelData.icon   // icona dal tema
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
