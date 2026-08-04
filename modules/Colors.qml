import QtQuick
import Quickshell
import Quickshell.Io   // Process, SplitParser

// Componente NON visibile che fa da "dizionario" dei colori per tutta la shell.
// I colori base sono valori di fallback; appena colors.json viene letto,
// vengono sovrascritti con quelli generati da Wallust (live, senza riavvio).
Item {
    id: root
    visible: false; width: 0; height: 0   // è solo un contenitore logico, non renderizza nulla

    // ----- Fallback (palette base, prima che arrivi colors.json) -----
    // Base fissa della barra/dashboard; colors.json non la sovrascrive.
    readonly property color base: "#000000"
    property color surface0:    "#313244"   // sfondo leggermente più chiaro (capsule vuote)
    property color surface1:    "#45475a"   // sfondo tooltip/capsule esistenti
    property color overlay0:    "#6c7086"   // bordi sottili
    property color text:        "#cdd6f4"   // testo principale
    property color subtext:     "#a6adc8"   // testo secondario (data, ecc.)
    property color accent:      "#cba6f7"   // colore di accento (workspace attivo)
    property color green:       "#a6e3a1"   // colori "semantici" per badge/indicatori
    property color red:         "#f38ba8"
    property color yellow:      "#f9e2af"
    property color blue:        "#89b4fa"
    property color teal:        "#94e2d5"

    property real glassOpacity: 0.7   // come Kitty: background_opacity 0.7
    onGlassOpacityChanged: {
        const b = Qt.color(root.base)
        root.glass = Qt.rgba(b.r, b.g, b.b, root.glassOpacity)
    }

    // Derivati glass: sfondo barra, bordo, hover (bianco semi-trasparente).
    property color glass:       Qt.rgba(0, 0, 0, glassOpacity)
    property color glassBorder: Qt.rgba(1, 1, 1, 0.08)
    property color glassHover:  Qt.rgba(1, 1, 1, 0.06)

    // Percorso del file dei colori. IMPORTANTE: deve essere un path di filesystem.
    // shellDir = directory della configurazione; StandardPaths darebbe una file:// URL che "cat" non legge.
    readonly property string _colorsPath: Quickshell.shellDir + "/colors.json"

    // Polling: ogni 2 secondi lancia la lettura del file (così i cambi di Wallust si applicano da soli).
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true     // legge subito all'avvio, non dopo 2s
        onTriggered: catProc.running = true   // riavvia il processo "cat"
    }

    // Esegue `cat colors.json` e, quando lo stdout è pronto, lo passa a _parse.
    Process {
        id: catProc
        command: ["cat", root._colorsPath]   // legge il file di testo
        stdout: SplitParser {
            splitMarker: ""                  // niente split: il JSON arriva intero
            onRead: (data) => { if (data.trim()) root._parse(data) }
        }
    }

    // Assegna un colore solo se la stringa è un hex valido a 6 cifre (#RRGGBB).
    function _setColor(prop, c) {
        if (typeof c === "string" && /^#[0-9a-fA-F]{6}$/.test(c.trim()))
            root[prop] = c.trim()
    }

    // Mappa il JSON di Wallust sulla palette.
    // Formato Wallust/pywal: special.{background,foreground} + colors.color0..color15.
    function _parse(raw) {
        try {
            const j = JSON.parse(raw)
            if (j.special && j.colors) {   // formato completo di Wallust
                const c = j.colors
                root.text     = j.special.foreground
                root.surface0 = c.color0
                root.surface1 = c.color8
                root.overlay0 = c.color3
                root.subtext  = c.color7
                root.accent   = c.color5     // magenta
                root.green    = c.color2
                root.red      = c.color1
                root.yellow   = c.color3
                root.blue     = c.color4
                root.teal     = c.color6
            } else {
                // Formato "piatto" di fallback: campi chiamati base/surface0/... direttamente.
                _setColor("surface0", j.surface0)
                _setColor("surface1", j.surface1)
                _setColor("overlay0", j.overlay0)
                _setColor("text",     j.text)
                _setColor("subtext",  j.subtext)
                _setColor("accent",   j.accent)
                _setColor("green",    j.green)
                _setColor("red",      j.red)
                _setColor("yellow",   j.yellow)
                _setColor("blue",     j.blue)
                _setColor("teal",     j.teal)
                if (j.glassOpacity) root.glassOpacity = j.glassOpacity
            }
            // Ricalcola i derivati glass a partire dal nuovo base.
            const b = Qt.color(root.base)
            root.glass       = Qt.rgba(b.r, b.g, b.b, root.glassOpacity)
            root.glassBorder = Qt.rgba(1, 1, 1, 0.08)
            root.glassHover  = Qt.rgba(1, 1, 1, 0.06)
        } catch(e) {
            console.warn("Colors: parse error —", e)   // file corrotto/mid-scrittura: ignora e riprova al prossimo tick
        }
    }
}
