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

    PopupScreenSelector {
        id: screenSelector
        fallbackMonitorIndex: root.monitorIndex
    }

    readonly property var sections: [
        { key: "bar", name: "Barra", icon: "▰", description: "Geometria e superficie" },
        { key: "widgets", name: "Widget", icon: "◫", description: "Layout, elementi e profili" },
        { key: "dashboard", name: "Dashboard", icon: "◇", description: "Pannello e contenuti" },
        { key: "launcher", name: "Launcher", icon: "⠿", description: "Finestre e animazioni" },
        { key: "dock", name: "Dock", icon: "▣", description: "Applicazioni e ingrandimento" },
        { key: "osd", name: "OSD", icon: "◩", description: "Volume e luminosità" },
        { key: "notifications", name: "Notifiche", icon: "󰂚", description: "Popup, cronologia e DND" }
    ]
    readonly property var sliderOptions: [
        { section: 0, label: "Altezza", key: "barHeight", from: 28, to: 56, step: 1, suffix: " px" },
        { section: 0, label: "Margine superiore", key: "topMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Margine sinistro", key: "leftMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Margine destro", key: "rightMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Raggio", key: "barRadius", from: 0, to: 24, step: 1, suffix: " px" },
        { section: 0, label: "Padding contenuto", key: "contentMargin", from: 2, to: 30, step: 1, suffix: " px" },
        { section: 0, label: "Spazio tra icone barra", key: "barIconSpacing", from: 0, to: 40, step: 1, suffix: " px" },
        { section: 0, label: "Opacità vetro", key: "glassOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
        { section: 0, label: "Opacità box", key: "barPillOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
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
        { section: 1, label: "Icona now playing", key: "nowPlayingIconSize", from: 9, to: 20, step: 1, suffix: " px" },
        { section: 1, label: "Titolo now playing", key: "nowPlayingTitleSize", from: 8, to: 18, step: 1, suffix: " px" },
        { section: 1, label: "Artista now playing", key: "nowPlayingArtistSize", from: 7, to: 16, step: 1, suffix: " px" },
        { section: 1, label: "Icona bluetooth", key: "bluetoothIconSize", from: 11, to: 24, step: 1, suffix: " px" },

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
        { section: 4, label: "Opacità barretta dock", key: "dockPanelOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
        { section: 4, label: "Raggio barretta dock", key: "dockPanelRadius", from: 0, to: 40, step: 1, suffix: " px" },
        { section: 4, label: "Spessore barretta dock", key: "dockPanelThickness", from: 1, to: 12, step: 1, suffix: " px" },
        { section: 4, label: "Larghezza barretta dock", key: "dockPanelWidth", from: 0.2, to: 1, step: 0.05, percent: true },
        { section: 4, label: "Distanza dal fondo", key: "dockPanelBottomMargin", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 4, label: "Ingrandimento", key: "dockScaleFactor", from: 0, to: 0.8, step: 0.02, percent: true },
        { section: 4, label: "Raggio influenza", key: "dockFalloff", from: 0, to: 5, step: 1, suffix: " icone" },
        { section: 4, label: "Zona di attivazione", key: "dockRevealSize", from: 1, to: 10, step: 1, suffix: " px" },
        { section: 4, label: "Animazione espansione", key: "dockAnimationDuration", from: 60, to: 600, step: 10, suffix: " ms" },
        { section: 4, label: "Ritardo sequenziale", key: "dockSequentialDelay", from: 0, to: 100, step: 5, suffix: " ms" },

        { section: 5, label: "Durata visualizzazione", key: "osdDuration", from: 300, to: 5000, step: 100, suffix: " ms" },
        { section: 5, label: "Distanza dalla barra", key: "osdTopOffset", from: 0, to: 80, step: 1, suffix: " px" },
        { section: 5, label: "Altezza card", key: "osdCardHeight", from: 38, to: 90, step: 1, suffix: " px" },
        { section: 5, label: "Raggio card", key: "osdCardRadius", from: 0, to: 30, step: 1, suffix: " px" },
        { section: 5, label: "Opacità sfondo", key: "osdBackgroundOpacity", from: 0.1, to: 1, step: 0.05, percent: true },
        { section: 5, label: "Dimensione icona", key: "osdIconSize", from: 16, to: 32, step: 1, suffix: " px" },
        { section: 5, label: "Larghezza barra", key: "osdBarWidth", from: 60, to: 300, step: 5, suffix: " px" },
        { section: 5, label: "Altezza barra", key: "osdBarHeight", from: 2, to: 20, step: 1, suffix: " px" },
        { section: 5, label: "Dimensione valore", key: "osdLabelSize", from: 8, to: 18, step: 1, suffix: " px" },
        { section: 5, label: "Spaziatura contenuto", key: "osdSpacing", from: 2, to: 24, step: 1, suffix: " px" },
        { section: 5, label: "Animazione entrata", key: "osdSlideDuration", from: 0, to: 800, step: 10, suffix: " ms" },
        { section: 5, label: "Dissolvenza", key: "osdFadeDuration", from: 0, to: 800, step: 10, suffix: " ms" },
        { section: 5, label: "Riempimento barra", key: "osdFillDuration", from: 0, to: 800, step: 10, suffix: " ms" },

        { section: 6, label: "Raggio drawer", key: "notificationDrawerRadius", from: 0, to: 32, step: 1, suffix: " px" },
        { section: 6, label: "Raggio popup", key: "notificationPopupRadius", from: 0, to: 32, step: 1, suffix: " px" },
        { section: 6, label: "Decay popup", key: "notificationPopupDecay", from: 1000, to: 15000, step: 250, suffix: " ms" }
    ]
    readonly property var barPositions: [
        { value: "top", label: "Alto" },
        { value: "bottom", label: "Basso" }
    ]
    readonly property var notificationDrawerSides: [
        { value: "left", label: "Sinistra" },
        { value: "right", label: "Destra" }
    ]
    readonly property var dockPanelColors: [
        { value: "glass", label: "Glass" },
        { value: "surface0", label: "Surface 0" },
        { value: "surface1", label: "Surface 1" },
        { value: "accent", label: "Accent" },
        { value: "text", label: "Testo" },
        { value: "blue", label: "Blu" },
        { value: "teal", label: "Teal" },
        { value: "green", label: "Verde" },
        { value: "yellow", label: "Giallo" },
        { value: "red", label: "Rosso" }
    ]
    readonly property var switchOptions: [
        { section: 0, label: "Pills glass per i componenti", key: "barGlassPills" },
        { section: 2, label: "Secondi nell'orologio", key: "dashboardShowSeconds" },
        { section: 2, label: "Decorazioni media", key: "mediaDecorations" },
        { section: 2, label: "Animazioni media", key: "mediaAnimations" },
        { section: 3, label: "Animazioni finestre", key: "launcherAnimations" },
        { section: 4, label: "Mostra dock", key: "showDock" },
        { section: 4, label: "Sfondo delle icone", key: "dockIconBackground" },
        { section: 4, label: "Barretta glass sotto il dock", key: "dockPanelBackground" },
        { section: 4, label: "Ritrazione automatica", key: "dockAutoHide" },
        { section: 5, label: "Mostra OSD", key: "showOsd" },
        { section: 6, label: "Decay automatico popup", key: "notificationPopupDecayEnabled" }
    ]

    function toggle() { opened ? close() : open() }
    function open() {
        screenSelector.selectFocusedScreen()
        closing = false
        opened = true
        Qt.callLater(() => {
            keyHandler.forceActiveFocus()
            openAnimation.restart()
        })
    }
    function close() {
        if (!opened || closing) return
        closing = true
        closeAnimation.restart()
    }
    function widgets() { root.section = 1; root.open() }
    function dock() { root.section = 4; root.open() }
    function osd() { root.section = 5; root.open() }

    PanelWindow {
        visible: root.opened
        screen: screenSelector.selectedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: screenSelector.selectedScreen === Quickshell.screens[0]
            ? "shell:settings:primary" : "shell:settings:extra"
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Item {
            id: keyHandler
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                }
            }
        }

        Rectangle {
            id: windowCard
            anchors.centerIn: parent
            width: Math.min(820, parent.width - 80)
            height: Math.min(570, parent.height - 80)
            radius: 24
            color: root.colors.glass
            border.width: 1
            border.color: root.colors.glassBorder
            clip: true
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
                        color: root.colors.glassHover
                        Text { anchors.centerIn: parent; text: "⚙"; font.pixelSize: 19; color: root.colors.text }
                    }
                    ColumnLayout {
                        spacing: 1
                        Text { text: "Quickshell Settings"; font.family: root.settings.fontFamily; font.pixelSize: 16; font.weight: Font.DemiBold; color: root.colors.text }
                        Text { text: "Personalizza la shell in tempo reale"; font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 10
                        color: closeMouse.containsMouse ? root.colors.text : "transparent"
                        Text { anchors.centerIn: parent; text: "×"; font.pixelSize: 20; color: closeMouse.containsMouse ? root.colors.base : root.colors.text }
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
                        color: root.colors.glass
                        clip: true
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
                                    color: root.section === index ? root.colors.text
                                        : sectionMouse.containsMouse ? root.colors.glassHover : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Row {
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            leftMargin: 12
                                            rightMargin: 10
                                            verticalCenter: parent.verticalCenter
                                        }
                                        spacing: 10
                                        Text { text: sectionButton.modelData.icon; width: 18; font.pixelSize: 15; color: root.section === index ? root.colors.base : root.colors.text }
                                        Column {
                                            width: parent.width - 28
                                            spacing: 1
                                            Text { width: parent.width; elide: Text.ElideRight; text: sectionButton.modelData.name; font.family: root.settings.fontFamily; font.pixelSize: 10; font.weight: Font.Medium; color: root.section === index ? root.colors.base : root.colors.text }
                                            Text { width: parent.width; elide: Text.ElideRight; text: sectionButton.modelData.description; font.family: root.settings.fontFamily; font.pixelSize: 7; color: root.section === index ? root.colors.base : root.colors.subtext }
                                        }
                                    }
                                    MouseArea { id: sectionMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.section = index }
                                }
                            }
                        }
                    }

                    Flickable {
                        id: settingsFlickable
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: settingsContent.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: !(root.section === 1
                            && layoutEditorLoader.item
                            && layoutEditorLoader.item.innerScrollActive)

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

                            Rectangle {
                                visible: root.section === 0
                                width: settingsContent.width
                                height: 58
                                radius: 11
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 9 }
                                    text: "Posizione barra"
                                    font.family: root.settings.fontFamily; font.pixelSize: 9
                                    color: root.colors.text
                                }
                                ComboBox {
                                    id: barPositionBox
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                    height: 28
                                    model: root.barPositions
                                    textRole: "label"
                                    valueRole: "value"
                                    font.family: root.settings.fontFamily
                                    font.pixelSize: 9
                                    palette.text: root.colors.text
                                    palette.buttonText: root.colors.text
                                    palette.button: root.colors.glassHover
                                    palette.base: root.colors.glassHover
                                    palette.highlight: root.colors.text
                                    palette.highlightedText: root.colors.base
                                    currentIndex: root.settings.barAtBottom ? 1 : 0
                                    onActivated: selectedIndex => root.settings.barPosition = root.barPositions[selectedIndex].value

                                    background: Rectangle {
                                        radius: 7
                                        color: barPositionBox.activeFocus ? root.colors.glassHover : root.colors.glass
                                        border.width: barPositionBox.activeFocus ? 1 : 0
                                        border.color: root.colors.accent
                                    }

                                    contentItem: Text {
                                        leftPadding: 10
                                        rightPadding: 28
                                        text: barPositionBox.displayText
                                        verticalAlignment: Text.AlignVCenter
                                        font: barPositionBox.font
                                        color: root.colors.text
                                        elide: Text.ElideRight
                                    }

                                    indicator: Text {
                                        x: barPositionBox.width - width - 10
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "⌄"
                                        font.family: root.settings.fontFamily
                                        font.pixelSize: 13
                                        color: root.colors.subtext
                                    }

                                    delegate: ItemDelegate {
                                        required property int index
                                        required property var modelData
                                        width: barPositionBox.width
                                        height: 30
                                        highlighted: barPositionBox.highlightedIndex === index
                                        background: Rectangle {
                                            radius: 6
                                            color: parent.highlighted ? root.colors.glassHover : "transparent"
                                        }
                                        contentItem: Text {
                                            text: modelData.label
                                            leftPadding: 8
                                            verticalAlignment: Text.AlignVCenter
                                            font.family: root.settings.fontFamily
                                            font.pixelSize: 9
                                            color: parent.highlighted ? root.colors.accent : root.colors.text
                                        }
                                    }

                                    popup: Popup {
                                        y: barPositionBox.height + 4
                                        width: barPositionBox.width
                                        implicitHeight: barPositionBox.count * 30 + 8
                                        padding: 4
                                        contentItem: ListView {
                                            implicitHeight: contentHeight
                                            clip: true
                                            model: barPositionBox.popup.visible ? barPositionBox.delegateModel : null
                                            currentIndex: barPositionBox.highlightedIndex
                                        }
                                        background: Rectangle {
                                            radius: 9
                                            color: root.colors.surface0
                                            border.width: 1
                                            border.color: root.colors.glassBorder
                                        }
                                    }
                                }
                            }

                            Loader {
                                id: layoutEditorLoader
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
                                        color: root.colors.glass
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

                            Rectangle {
                                visible: root.section === 6
                                width: settingsContent.width
                                height: visible ? 58 : 0
                                radius: 11
                                color: root.colors.glass
                                Text {
                                    anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 9 }
                                    text: "Lato del drawer"
                                    font.family: root.settings.fontFamily; font.pixelSize: 9
                                    color: root.colors.text
                                }
                                ComboBox {
                                    id: notificationSideBox
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                    height: 28
                                    model: root.notificationDrawerSides
                                    textRole: "label"; valueRole: "value"
                                    currentIndex: Math.max(0, root.notificationDrawerSides.findIndex(option => option.value === root.settings.notificationDrawerSide))
                                    onActivated: index => root.settings.notificationDrawerSide = root.notificationDrawerSides[index].value
                                    palette.text: root.colors.text
                                    palette.buttonText: root.colors.text
                                    palette.button: root.colors.glassHover
                                    palette.base: root.colors.glassHover
                                    palette.highlight: root.colors.text
                                    palette.highlightedText: root.colors.base
                                }
                            }

                            Repeater {
                                model: root.switchOptions.filter(option => option.section === root.section)
                                delegate: Rectangle {
                                    required property var modelData
                                    width: settingsContent.width; height: 46; radius: 11
                                    color: root.colors.glass
                                    Text {
                                        anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                                        text: modelData.label
                                        font.family: root.settings.fontFamily; font.pixelSize: 10
                                        color: root.colors.text
                                    }
                                    Switch {
                                        id: settingSwitch
                                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        checked: root.settings[modelData.key]
                                        indicator: Rectangle {
                                            implicitWidth: 40
                                            implicitHeight: 22
                                            x: settingSwitch.leftPadding
                                            y: settingSwitch.topPadding + (settingSwitch.availableHeight - height) / 2
                                            radius: height / 2
                                            color: settingSwitch.checked ? root.colors.text : root.colors.glassHover
                                            border.width: 1
                                            border.color: root.colors.glassBorder
                                            Rectangle {
                                                width: 16; height: 16; radius: 8
                                                x: settingSwitch.checked ? parent.width - width - 3 : 3
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: settingSwitch.checked ? root.colors.base : root.colors.subtext
                                            }
                                        }
                                        onToggled: root.settings[modelData.key] = checked
                                    }
                                }
                            }

                            Rectangle {
                                visible: root.section === 4 && root.settings.dockPanelBackground
                                width: settingsContent.width
                                height: visible ? 58 : 0
                                radius: 11
                                color: root.colors.glass

                                Text {
                                    anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 9 }
                                    text: "Colore barretta dock"
                                    font.family: root.settings.fontFamily; font.pixelSize: 9
                                    color: root.colors.text
                                }

                                ComboBox {
                                    id: dockPanelColorBox
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
                                    height: 28
                                    model: root.dockPanelColors
                                    textRole: "label"
                                    valueRole: "value"
                                    currentIndex: Math.max(0, root.dockPanelColors.findIndex(option => option.value === root.settings.dockPanelColor))
                                    onActivated: index => root.settings.dockPanelColor = root.dockPanelColors[index].value
                                }
                            }

                            Repeater {
                                model: root.sliderOptions.filter(option => option.section === root.section)
                                delegate: Rectangle {
                                    required property var modelData
                                    property bool optionVisible: (modelData.key !== "barPillOpacity" || root.settings.barGlassPills)
                                        && (modelData.key !== "dockPanelOpacity" && modelData.key !== "dockPanelRadius"
                                            && modelData.key !== "dockPanelThickness" && modelData.key !== "dockPanelWidth"
                                            && modelData.key !== "dockPanelBottomMargin"
                                            || root.settings.dockPanelBackground)
                                    width: settingsContent.width; height: optionVisible ? 58 : 0; visible: optionVisible; radius: 11
                                    color: root.colors.glass
                                    Text {
                                        anchors { left: parent.left; leftMargin: 13; top: parent.top; topMargin: 9 }
                                        text: modelData.label
                                        font.family: root.settings.fontFamily; font.pixelSize: 9
                                        color: root.colors.text
                                    }
                                    Text {
                                        anchors { right: parent.right; rightMargin: 13; top: parent.top; topMargin: 9 }
                                        text: modelData.percent ? Math.round(settingSlider.value * 100) + "%" : Math.round(settingSlider.value) + (modelData.suffix || "")
                                        font.family: root.settings.fontFamily; font.pixelSize: 9
                                        color: settingSlider.pressed ? root.colors.text
                                            : settingSlider.hovered ? root.colors.surface1 : root.colors.subtext
                                    }
                                    Slider {
                                        id: settingSlider
                                        anchors { left: parent.left; right: parent.right; leftMargin: 48; rightMargin: 8; bottom: parent.bottom; bottomMargin: 3 }
                                        from: modelData.from; to: modelData.to; stepSize: modelData.step
                                        value: root.settings[modelData.key]
                                        height: 24
                                        wheelEnabled: false
                                        onMoved: root.settings[modelData.key] = value
                                        background: Rectangle {
                                            id: sliderBackground
                                            property int tickCount: Math.max(2, Math.round((modelData.to - modelData.from) / modelData.step) + 1)
                                            x: settingSlider.leftPadding
                                            y: (settingSlider.height - height) / 2
                                            width: settingSlider.availableWidth
                                            height: 4
                                            radius: 2
                                            color: root.colors.glassHover
                                            Rectangle {
                                                width: settingSlider.visualPosition * parent.width
                                                height: parent.height
                                                radius: parent.radius
                                                color: settingSlider.pressed ? root.colors.text : root.colors.text
                                            }
                                            Repeater {
                                                model: sliderBackground.tickCount
                                                delegate: Rectangle {
                                                    required property int index
                                                    width: 1
                                                    height: 5
                                                    radius: 1
                                                    x: index / Math.max(1, sliderBackground.tickCount - 1)
                                                        * (settingSlider.availableWidth - width)
                                                    y: -0.5
                                                    color: root.colors.glassBorder
                                                }
                                            }
                                        }
                                        handle: Rectangle {
                                            x: settingSlider.leftPadding + settingSlider.visualPosition
                                                * (settingSlider.availableWidth - width)
                                            y: (settingSlider.height - height) / 2
                                            implicitWidth: 14
                                            implicitHeight: 14
                                            radius: 7
                                            color: settingSlider.pressed ? root.colors.text
                                                : settingSlider.hovered ? root.colors.surface1 : root.colors.subtext
                                            border.width: 1
                                            border.color: root.colors.glassBorder
                                        }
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
                                color: resetMouse.containsMouse ? Qt.alpha(root.colors.red, 0.18) : root.colors.glass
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
