import QtQuick
import QtQuick.Layouts

// Barra OSD riutilizzabile: icona + livello + valore.
// Compito unico della visualizzazione: prende icone/percentuale/testo
// e li mostra con la palette Wallust condivisa (Colors).
Item {
    id: root
    required property var colors
    required property var settings

    // --- input ---
    property string icon: ""
    property real percent: 0            // 0.0 - 1.0
    property string valueText: ""       // es. "65%" o "Muto"
    property color fg: colors.text
    property color trackColor: colors.surface0
    readonly property string iconFontFamily: "FiraCode Nerd Font Mono"

    // --- regolazioni barra ---
    property int iconPixelSize: root.settings.osdIconSize
    property int iconBoxSize: 32
    property int barWidth: root.settings.osdBarWidth
    property int barHeight: root.settings.osdBarHeight
    property int barRadius: barHeight / 2
    property int spacing: root.settings.osdSpacing
    property int fillSpeed: root.settings.osdFillDuration
    property int labelPixelSize: root.settings.osdLabelSize
    property int labelWidth: 42

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: root.spacing

        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: root.iconBoxSize
            Layout.preferredWidth: root.iconBoxSize
            Layout.maximumWidth: root.iconBoxSize
            Layout.minimumHeight: root.iconBoxSize
            Layout.preferredHeight: root.iconBoxSize
            Layout.maximumHeight: root.iconBoxSize
            text: root.icon
            color: root.fg
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font { family: root.iconFontFamily; pixelSize: root.iconPixelSize }
        }

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: root.barWidth
            Layout.preferredWidth: root.barWidth
            Layout.maximumWidth: root.barWidth
            Layout.minimumHeight: root.barHeight
            Layout.preferredHeight: root.barHeight
            Layout.maximumHeight: root.barHeight
            radius: root.barRadius
            color: root.trackColor

            Rectangle {
                width: parent.width * root.percent
                height: parent.height
                radius: parent.radius
                color: root.fg

                Behavior on width {
                    NumberAnimation { duration: root.fillSpeed; easing.type: Easing.OutCubic }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: root.labelWidth
            Layout.preferredWidth: root.labelWidth
            Layout.maximumWidth: root.labelWidth
            text: root.valueText
            color: root.fg
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            font { family: root.settings.fontFamily; pixelSize: root.labelPixelSize; weight: Font.Medium }
        }
    }
}
