import QtQuick
import QtQuick.Controls

ComboBox {
    id: root
    required property var colors
    required property var settings

    readonly property var cities: [
        "Padua", "Rome", "Milan", "Turin", "Venice", "Bologna",
        "Florence", "Naples", "Palermo", "Genoa", "Verona", "Trieste",
        "Bari", "Cagliari", "London", "Paris", "Berlin", "Madrid",
        "Amsterdam", "Vienna", "Prague", "Athens", "New York", "Tokyo"
    ]

    function commit(value) {
        const city = value.trim()
        if (city !== "") settings.weatherLocation = city
    }

    model: cities
    editable: true
    currentIndex: cities.indexOf(settings.weatherLocation)
    selectTextByMouse: true
    font.family: root.settings.fontFamily
    font.pixelSize: 9
    palette.text: colors.text
    palette.buttonText: colors.text
    palette.highlight: colors.accent
    palette.highlightedText: colors.base
    onAccepted: commit(editText)
    onActivated: commit(currentText)
    Component.onCompleted: {
        if (currentIndex < 0) editText = settings.weatherLocation
    }

    background: Rectangle {
        radius: 7
        color: root.colors.glassHover
        border.width: root.activeFocus ? 1 : 0
        border.color: root.colors.accent
    }

    contentItem: TextInput {
        leftPadding: 10
        rightPadding: 28
        text: root.editable ? root.editText : root.displayText
        enabled: root.editable
        readOnly: !root.editable
        selectByMouse: true
        verticalAlignment: Text.AlignVCenter
        font: root.font
        color: root.colors.text
        selectionColor: root.colors.accent
        selectedTextColor: root.colors.base
        clip: true

        Text {
            visible: parent.text.length === 0
            anchors { left: parent.left; leftMargin: parent.leftPadding; verticalCenter: parent.verticalCenter }
            text: "Cerca o inserisci una città…"
            font: parent.font
            color: root.colors.subtext
        }
    }

    indicator: Text {
        x: root.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        text: "⌄"
        font.pixelSize: 13
        color: root.colors.subtext
    }

    delegate: ItemDelegate {
        required property int index
        required property string modelData
        width: root.width
        height: 30
        highlighted: root.highlightedIndex === index
        background: Rectangle {
            radius: 6
            color: parent.highlighted ? root.colors.glassHover : "transparent"
        }
        contentItem: Text {
            text: modelData
            verticalAlignment: Text.AlignVCenter
            font.family: root.settings.fontFamily; font.pixelSize: 9
            color: parent.highlighted ? root.colors.accent : root.colors.text
        }
    }

    popup: Popup {
        y: root.height + 4
        width: root.width
        implicitHeight: Math.min(contentItem.implicitHeight + 8, 210)
        padding: 4
        contentItem: ListView {
            implicitHeight: contentHeight
            clip: true
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator { }
        }
        background: Rectangle {
            radius: 9
            color: root.colors.surface0
            border.width: 1
            border.color: root.colors.glassBorder
        }
    }
}
