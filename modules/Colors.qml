import QtQuick
import Quickshell
import Quickshell.Io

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

    // Derivati glass: tutti derivano dalla palette in modo reattivo.
    //   glass        → segue base (sfondo della barra)
    //   glassBorder  → segue text (bordo sottile)
    //   glassHover   → segue text (hover)
    property color glass:       Qt.rgba(root.base.r, root.base.g, root.base.b, glassOpacity)
    property color glassBorder: Qt.rgba(root.text.r, root.text.g, root.text.b, 0.08)
    property color glassHover:  Qt.rgba(root.text.r, root.text.g, root.text.b, 0.06)
    // Overlay scuro per la leggibilità del testo sopra le anteprime (miniature temi/clipboard).
    property color scrim:       Qt.rgba(root.base.r, root.base.g, root.base.b, 0.68)

    // Percorso del file dei colori. shellDir restituisce la directory della configurazione.
    readonly property string _colorsPath: Quickshell.shellDir + "/colors.json"

    // FileView carica la palette iniziale e la rilegge solo quando il file cambia.
    // Errori transitori (per esempio durante la rigenerazione atomica) lasciano attiva
    // l'ultima palette valida fino al successivo evento del watcher.
    FileView {
        id: colorsFile
        path: root._colorsPath
        preload: true
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            const contents = text()
            if (contents.trim())
                root._parse(contents)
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
                _setColor("text",     j.special.foreground)
                _setColor("surface0", c.color0)
                _setColor("surface1", c.color8)
                _setColor("overlay0", c.color3)
                _setColor("subtext",  c.color7)
                _setColor("accent",   c.color5)     // magenta
                _setColor("green",    c.color2)
                _setColor("red",      c.color1)
                _setColor("yellow",   c.color3)
                _setColor("blue",     c.color4)
                _setColor("teal",     c.color6)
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
            // glass/glassBorder/glassHover/scrim sono binding reattivi e si aggiornano da soli.
        } catch(e) {
            console.warn("Colors: parse error —", e)   // file corrotto/mid-scrittura: conserva l'ultima palette valida
        }
    }
}
