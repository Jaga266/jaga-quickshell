import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root
    required property var colors
    required property var settings
    property int monitorIndex: 0
    property bool opened: false
    property bool closing: false
    property int section: 0

    readonly property var sections: [
        { key: "bar", name: "Barra", icon: "▰", description: "Geometria e superficie" },
        { key: "widgets", name: "Widget", icon: "◫", description: "Layout, elementi e profili" },
        { key: "dashboard", name: "Dashboard", icon: "◇", description: "Pannello e contenuti" },
        { key: "launcher", name: "Launcher", icon: "⠿", description: "Finestre e animazioni" },
        { key: "dock", name: "Dock", icon: "▣", description: "Applicazioni e ingrandimento" }
    ]
    readonly property var sliderOptions: [
        { section: 0, label: "Altezza", key: "barHeight", from: 28, to: 56, step: 1, suffix: " px" },
        { section: 0, label: "Margine superiore", key: "topMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Margine sinistro", key: "leftMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Margine destro", key: "rightMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Raggio", key: "barRadius", from: 0, to: 24, step: 1, suffix: " px" },
        { section: 0, label: "Padding contenuto", key: "contentMargin", from: 2, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Spaziatura widget", key: "itemSpacing", from: 0, to: 40, step: 1, suffix: " px" },
        { section: 0, label: "Opacità vetro", key: "glassOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
        { section: 0, label: "Spessore bordo", key: "barBorderWidth", from: 0, to: 3, step: 1, suffix: " px" },
        { section: 0, label: "Opacità bordo", key: "barBorderOpacity", from: 0, to: 0.35, step: 0.01, percent: true },

        { section: 1, label: "Larghezza pulsante launcher", key: "launcherButtonSize", from: 28, to: 80, step: 1, suffix: " px" },
        { section: 1, label: "Spazio workspace", key: "workspaceSpacing", from: 0, to: 14, step: 1, suffix: " px" },
        { section: 1, label: "Workspace attivo", key: "workspaceFocusedWidth", from: 12, to: 52, step: 1, suffix: " px" },
        { section: 1, label: "Workspace occupato", key: "workspaceOccupiedWidth", from: 6, to: 28, step: 1, suffix: " px" },
        { section: 1, label: "Workspace vuoto", key: "workspaceEmptyWidth", from: 4, to: 20, step: 1, suffix: " px" },
        { section: 1, label: "Altezza indicatori", key: "workspaceIndicatorHeight", from: 4, to: 16, step: 1, suffix: " px" },
        { section: 1, label: "Area icona tray", key: "trayItemSize", from: 16, to: 34, step: 1, suffix: " px" },
        { section: 1, label: "Dimensione icona tray", key: "trayIconSize", from: 12, to: 28, step: 1, suffix: " px" },
        { section: 1, label: "Dimensione ora", key: "clockTimeSize", from: 9, to: 22, step: 1, suffix: " px" },
        { section: 1, label: "Dimensione data", key: "clockDateSize", from: 7, to: 16, step: 1, suffix: " px" },

        { section: 2, label: "Larghezza pannello", key: "dashboardWidth", from: 520, to: 900, step: 10, suffix: " px" },
        { section: 2, label: "Altezza pannello", key: "dashboardHeight", from: 400, to: 700, step: 10, suffix: " px" },
        { section: 2, label: "Raggio raccordo", key: "dashboardCornerRadius", from: 4, to: 30, step: 1, suffix: " px" },
        { section: 2, label: "Raggio card", key: "dashboardCardRadius", from: 0, to: 28, step: 1, suffix: " px" },
        { section: 2, label: "Animazione apertura", key: "openDuration", from: 80, to: 700, step: 10, suffix: " ms" },
        { section: 2, label: "Animazione chiusura", key: "closeDuration", from: 80, to: 700, step: 10, suffix: " ms" },
        { section: 2, label: "Dimensione cover", key: "mediaCoverSize", from: 90, to: 160, step: 2, suffix: " px" },
        { section: 2, label: "Raggio cover", key: "mediaCoverRadius", from: 0, to: 36, step: 1, suffix: " px" },

        { section: 3, label: "Larghezza finestra", key: "launcherWidth", from: 420, to: 900, step: 10, suffix: " px" },
        { section: 3, label: "Altezza finestra", key: "launcherHeight", from: 300, to: 700, step: 10, suffix: " px" },
        { section: 3, label: "Raggio finestra", key: "launcherRadius", from: 0, to: 40, step: 1, suffix: " px" },
        { section: 3, label: "Altezza riga app", key: "launcherRowHeight", from: 30, to: 58, step: 1, suffix: " px" },
        { section: 3, label: "Apertura", key: "launcherOpenDuration", from: 80, to: 800, step: 10, suffix: " ms" },
        { section: 3, label: "Elasticità goccia", key: "launcherDropDuration", from: 100, to: 1000, step: 10, suffix: " ms" },
        { section: 3, label: "Chiusura", key: "launcherCloseDuration", from: 60, to: 500, step: 10, suffix: " ms" },

        { section: 4, label: "Dimensione icone", key: "dockIconSize", from: 28, to: 72, step: 1, suffix: " px" },
        { section: 4, label: "Spaziatura icone", key: "dockSpacing", from: 0, to: 20, step: 1, suffix: " px" },
        { section: 4, label: "Padding laterale pannello", key: "dockPanelHorizontalPadding", from: 0, to: 24, step: 1, suffix: " px" },
        { section: 4, label: "Distanza dal bordo", key: "dockBottomMargin", from: 0, to: 40, step: 1, suffix: " px" },
        { section: 4, label: "Raggio icone", key: "dockIconRadius", from: 0, to: 24, step: 1, suffix: " px" },
        { section: 4, label: "Ingrandimento", key: "dockScaleFactor", from: 0, to: 0.8, step: 0.02, percent: true },
        { section: 4, label: "Raggio influenza", key: "dockFalloff", from: 0, to: 5, step: 1, suffix: " icone" },
        { section: 4, label: "Zona di attivazione", key: "dockRevealSize", from: 1, to: 10, step: 1, suffix: " px" },
        { section: 4, label: "Animazione espansione", key: "dockAnimationDuration", from: 60, to: 600, step: 10, suffix: " ms" },
        { section: 4, label: "Ritardo sequenziale", key: "dockSequentialDelay", from: 0, to: 100, step: 5, suffix: " ms" }
    ]
    readonly property var switchOptions: [
        { section: 1, label: "Workspace", key: "showWorkspaces" },
        { section: 1, label: "System tray", key: "showTray" },
        { section: 1, label: "Orologio", key: "showClock" },
        { section: 1, label: "Pulsante launcher", key: "showLauncherButton" },
        { section: 2, label: "Secondi nell'orologio", key: "dashboardShowSeconds" },
        { section: 2, label: "Decorazioni media", key: "mediaDecorations" },
        { section: 2, label: "Animazioni media", key: "mediaAnimations" },
        { section: 3, label: "Animazioni finestre", key: "launcherAnimations" },
        { section: 4, label: "Mostra dock", key: "showDock" },
        { section: 4, label: "Sfondo delle icone", key: "dockIconBackground" },
        { section: 4, label: "Ritrazione automatica", key: "dockAutoHide" }
    ]

    function toggle() { opened ? close() : open() }
    function open() {
        closing = false
        opened = true
        Qt.callLater(() => openAnimation.restart())
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }
    function widgets() { root.section = 1; root.open() }
    function dock() { root.section = 4; root.open() }

    PanelWindow {
        visible: root.opened
        screen: Quickshell.screens[root.monitorIndex]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: root.monitorIndex === 0
            ? "shell:settings:primary" : "shell:settings:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Rectangle {
            id: windowCard
            anchors.centerIn: parent
            width: Math.min(820, parent.width - 80)
            height: Math.min(570, parent.height - 80)
            radius: 24
            color: root.colors.glass
            border.width: 1
            border.color: root.colors.glassBorder
            opacity: 0
            transform: Scale {
                id: windowScale
                origin.x: windowCard.width / 2
                origin.y: windowCard.height / 2
                xScale: 0.9
                yScale: 0.9
            }

            MouseArea { anchors.fill: parent; onClicked: mouse => mouse.accepted = true }

            ColumnLayout {
                anchors { fill: parent; margins: 18 }
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    spacing: 12
                    Rectangle {
                        implicitWidth: 38; implicitHeight: 38; radius: 12
                        color: Qt.alpha(root.colors.accent, 0.18)
                        Text { anchors.centerIn: parent; text: "⚙"; font.pixelSize: 19; color: root.colors.accent }
                    }
                    ColumnLayout {
                        spacing: 1
                        Text { text: "Quickshell Settings"; font.family: root.settings.fontFamily; font.pixelSize: 16; font.weight: Font.DemiBold; color: root.colors.text }
                        Text { text: "Personalizza la shell in tempo reale"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 10
                        color: closeMouse.containsMouse ? root.colors.surface1 : "transparent"
                        Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 20; color: root.colors.subtext }
                        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
                    }
                }

                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.colors.glassBorder }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 170
                        Layout.fillHeight: true
                        radius: 16
                        color: Qt.alpha(root.colors.surface0, 0.72)
                        Column {
                            anchors { fill: parent; margins: 10 }
                            spacing: 6
                            Repeater {
                                model: root.sections
                                delegate: Rectangle {
                                    id: sectionButton
                                    required property int index
                                    required property var modelData
                                    width: parent.width
                                    height: 54
                                    radius: 11
                                    color: root.section === index ? Qt.alpha(root.colors.accent, 0.14)
                                        : sectionMouse.containsMouse ? root.colors.glassHover : "transparent"
                                    Row {
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            leftMargin: 12
                                            rightMargin: 10
                                            verticalCenter: parent.verticalCenter
                                        }
                                        spacing: 10
                                        Text { text: sectionButton.modelData.icon; width: 18; font.pixelSize: 15; color: root.section === index ? root.colors.accent : root.colors.subtext }
                                        Column {
                                            width: parent.width - 28
                                            spacing: 1
                                            Text { width: parent.width; elide: Text.ElideRight; text: sectionButton.modelData.name; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: root.colors.text }
                                            Text { width: parent.width; elide: Text.ElideRight; text: sectionButton.modelData.description; font.family: root.settings.fontFamily; font.pixelSize: 7; color: root.colors.subtext }
                                        }
                                    }
                                    MouseArea { id: sectionMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.section = index }
                                }
                            }
                        }
                    }

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: settingsContent.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: settingsContent
                            width: parent.width
                            spacing: 8

                            Text {
                                text: root.sections[root.section].name
                                font.family: root.settings.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold
                                color: root.colors.text
                            }
                            Text {
                                text: root.sections[root.section].description
                                font.family: root.settings.fontFamily; font.pixelSize: 9
                                color: root.colors.subtext
                            }

                            Loader {
                                width: settingsContent.width
                                active: root.section === 1
                                height: active && item ? item.implicitHeight : 0
                                sourceComponent: Component {
                                    BarLayoutEditor {
                                        colors: root.colors
                                        settings: root.settings
                                    }
                                }
                            }

                            Loader {
                                width: settingsContent.width
                                active: root.section === 1
                                height: active && item ? item.implicitHeight : 0
                                sourceComponent: Component {
                                    FontSelector {
                                        colors: root.colors
                                        settings: root.settings
                                    }
                                }
                            }

                            Loader {
                                width: settingsContent.width
                                active: root.section === 4
                                height: active && item ? item.implicitHeight : 0
                                sourceComponent: Component {
                                    DockAppSelector {
                                        colors: root.colors
                                        settings: root.settings
                                    }
                                }
                            }

                            Loader {
                                width: settingsContent.width
                                active: root.section === 2
                                height: active && item ? item.implicitHeight : 0
                                sourceComponent: Component {
                                    Rectangle {
                                        implicitHeight: 58
                                        radius: 11
                                        color: root.colors.surface0
                                        Text {
                                            anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 7 }
                                            text: "Località meteo"
                                            font.family: root.settings.fontFamily; font.pixelSize: 8
                                            color: root.colors.subtext
                                        }
                                        CitySelector {
                                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                            height: 32
                                            colors: root.colors
                                            settings: root.settings
                                        }
                                    }
                                }
                            }

                            Repeater {
                                model: root.switchOptions.filter(option => option.section === root.section)
                                delegate: Rectangle {
                                    required property var modelData
                                    width: settingsContent.width; height: 46; radius: 11
                                    color: root.colors.surface0
                                    Text {
                                        anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                                        text: modelData.label
                                        font.family: root.settings.fontFamily; font.pixelSize: 10
                                        color: root.colors.text
                                    }
                                    Switch {
                                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        checked: root.settings[modelData.key]
                                        palette.accent: root.colors.accent
                                        palette.highlight: root.colors.accent
                                        onToggled: root.settings[modelData.key] = checked
                                    }
                                }
                            }

                            Repeater {
                                model: root.sliderOptions.filter(option => option.section === root.section)
                                delegate: Rectangle {
                                    required property var modelData
                                    width: settingsContent.width; height: 58; radius: 11
                                    color: root.colors.surface0
                                    Text {
                                        anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 9 }
                                        text: modelData.label
                                        font.family: root.settings.fontFamily; font.pixelSize: 9
                                        color: root.colors.text
                                    }
                                    Text {
                                        anchors { right: parent.right; rightMargin: 13; top: parent.top; topMargin: 9 }
                                        text: modelData.percent ? Math.round(settingSlider.value * 100) + "%" : Math.round(settingSlider.value) + (modelData.suffix || "")
                                        font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.accent
                                    }
                                    Slider {
                                        id: settingSlider
                                        anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 8; bottom: parent.bottom; bottomMargin: 3 }
                                        from: modelData.from; to: modelData.to; stepSize: modelData.step
                                        value: root.settings[modelData.key]
                                        wheelEnabled: false
                                        onMoved: root.settings[modelData.key] = value
                                        palette.accent: root.colors.accent
                                        palette.highlight: root.colors.accent
                                        palette.button: root.colors.surface1
                                    }
                                }
                            }

                            SettingsProfiles {
                                width: settingsContent.width
                                colors: root.colors
                                settings: root.settings
                                sectionKey: root.sections[root.section].key
                                sectionTitle: root.sections[root.section].name
                            }

                            Rectangle {
                                width: settingsContent.width; height: 42; radius: 11
                                color: resetMouse.containsMouse ? Qt.alpha(root.colors.red, 0.18) : root.colors.surface0
                                Text { anchors.centerIn: parent; text: "Ripristina impostazioni predefinite"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.red }
                                MouseArea { id: resetMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.settings.resetDefaults() }
                            }
                        }
                    }
                }
            }
        }

        ParallelAnimation {
            id: openAnimation
            NumberAnimation { target: windowCard; property: "opacity"; from: 0; to: 1; duration: 180 }
            NumberAnimation { target: windowScale; property: "xScale"; from: 0.9; to: 1; duration: 260; easing.type: Easing.OutBack }
            NumberAnimation { target: windowScale; property: "yScale"; from: 0.9; to: 1; duration: 260; easing.type: Easing.OutBack }
        }
        ParallelAnimation {
            id: closeAnimation
            NumberAnimation { target: windowCard; property: "opacity"; to: 0; duration: 140 }
            NumberAnimation { target: windowScale; property: "xScale"; to: 0.94; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: windowScale; property: "yScale"; to: 0.94; duration: 160; easing.type: Easing.InCubic }
            onFinished: { root.opened = false; root.closing = false }
        }
    }
}
