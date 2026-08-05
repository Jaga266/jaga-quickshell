import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    required property var colors
    required property var settings
    implicitHeight: 46
    radius: 11
    color: root.colors.glass

    Text {
        anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
        text: "Font"
        font.family: root.settings.fontFamily
        font.pixelSize: 10
        color: root.colors.text
    }

    ComboBox {
        id: fontPicker
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        width: 190
        editable: true
        model: ["Geist Mono", "FiraCode Nerd Font Mono", "JetBrainsMono Nerd Font", "monospace"]
        currentIndex: Math.max(0, model.indexOf(root.settings.fontFamily))
        editText: root.settings.fontFamily
        font.family: root.settings.fontFamily
        palette.accent: root.colors.surface1
        palette.highlight: root.colors.surface1
        palette.button: root.colors.glassHover
        palette.text: root.colors.text
        palette.buttonText: root.colors.text
        palette.placeholderText: root.colors.subtext
        contentItem: TextInput {
            leftPadding: 10
            rightPadding: fontPicker.indicator.width + 8
            text: fontPicker.editText
            font: fontPicker.font
            color: root.colors.text
        selectionColor: root.colors.surface1
            selectedTextColor: root.colors.base
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            onTextEdited: fontPicker.editText = text
            onAccepted: root.settings.fontFamily = text.trim() || "Geist Mono"
        }
        onActivated: root.settings.fontFamily = currentText
        onAccepted: root.settings.fontFamily = editText.trim() || "Geist Mono"
    }
}
