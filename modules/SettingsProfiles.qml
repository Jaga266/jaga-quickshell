import QtQuick
import QtQuick.Layouts

Item {
    id: root
    required property var colors
    required property var settings
    required property string sectionKey
    required property string sectionTitle
    implicitHeight: 102

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Text {
            text: "Profili " + root.sectionTitle
            font.family: root.settings.fontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
            color: root.colors.text
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: 3
                delegate: Rectangle {
                    id: presetCard
                    required property int index
                    readonly property int slot: index + 1
                    readonly property bool saved: {
                        root.settings.sectionPresetData
                        return root.settings.sectionPresetSaved(root.sectionKey, slot)
                    }
                    Layout.fillWidth: true
                    implicitHeight: 72
                    radius: 11
                    color: root.colors.glass
                    border.width: 1
                    border.color: root.colors.glassBorder

                    ColumnLayout {
                        anchors { fill: parent; margins: 8 }
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Profilo " + presetCard.slot
                                font.family: root.settings.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.Medium
                                color: root.colors.text
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: 6; implicitHeight: 6; radius: 3
                                color: presetCard.saved ? root.colors.green : root.colors.overlay0
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 25; radius: 7
                                color: saveMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                                Text { anchors.centerIn: parent; text: "Salva"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.text }
                                MouseArea {
                                    id: saveMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.settings.saveSectionPreset(root.sectionKey, presetCard.slot)
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 25; radius: 7
                                color: loadMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover
                                opacity: presetCard.saved ? 1 : 0.4
                                Text { anchors.centerIn: parent; text: "Carica"; font.family: root.settings.fontFamily; font.pixelSize: 8; color: root.colors.text }
                                MouseArea {
                                    id: loadMouse
                                    anchors.fill: parent
                                    enabled: presetCard.saved
                                    hoverEnabled: true
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.settings.loadSectionPreset(root.sectionKey, presetCard.slot)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
