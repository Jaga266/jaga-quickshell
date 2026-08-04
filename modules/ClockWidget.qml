import QtQuick
import QtQuick.Layouts
import Quickshell

// Orologio centrale: ora in alto (grande), data sotto (piccola).
Item {
    id: root
    required property var colors          // palette condivisa
    required property var settings

    readonly property string barPosition: {
        const left = settings.barLeftItems.split(",").map(item => item.trim())
        const center = settings.barCenterItems.split(",").map(item => item.trim())
        if (left.includes("clock")) return "left"
        if (center.includes("clock")) return "center"
        return "right"
    }
    readonly property int textAlignment: barPosition === "left"
        ? Qt.AlignLeft : barPosition === "center" ? Qt.AlignHCenter : Qt.AlignRight

    // Larghezza = quella del contenuto; altezza fissa 30px.
    implicitWidth: col.implicitWidth
    implicitHeight: 30

    // Colonna con i due testi, centrata nel widget.
    ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 0

        // Ora (es. "14:32").
        Text {
            id: timeText
            Layout.alignment: root.textAlignment
            font.family: root.settings.fontFamily     // font monospaziato (non cambia larghezza durante il giorno)
            font.pixelSize: parent.parent.settings.clockTimeSize
            font.weight: Font.Medium
            color: parent.parent.colors.text
        }

        // Data (es. "lun, 3 ago").
        Text {
            id: dateText
            Layout.alignment: root.textAlignment
            font.family: root.settings.fontFamily
            font.pixelSize: parent.parent.settings.clockDateSize
            color: parent.parent.colors.subtext
        }
    }

    // SystemClock emette onDateChanged ogni minuto -> aggiorniamo i testi.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes    // arrotonda al minuto (non serve la precisione al secondo)
        onDateChanged: update()
    }

    // Riscrive i testi con l'ora/data correnti.
    function update() {
        const now = new Date()
        timeText.text = Qt.formatTime(now, "hh:mm")        // formato 24h con zero padding
        dateText.text = Qt.formatDate(now, "ddd, d MMM")   // "lun, 3 ago"
    }

    // Aggiorna subito alla creazione (SystemClock potrebbe non emettere subito).
    Component.onCompleted: update()
}
