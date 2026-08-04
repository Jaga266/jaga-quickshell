import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets

// Card MPRIS reattiva usata dalla tab Media della dashboard.
Item {
    id: root
    required property var player
    required property var colors
    required property var settings

    readonly property bool playing: player?.isPlaying ?? false
    property int positionTick: 0
    readonly property real livePosition: {
        // positionTick forza una rilettura periodica: il getter MPRIS estrapola
        // la posizione corrente, ma molti player non emettono il signal ogni secondo.
        const tick = positionTick
        return player?.position ?? 0
    }
    readonly property real progress: player && player.length > 0
        ? Math.max(0, Math.min(1, livePosition / player.length)) : 0

    Timer {
        interval: root.settings.mediaPositionInterval
        repeat: true
        running: root.playing
        onTriggered: root.positionTick++
    }

    ClippingRectangle {
        id: card
        anchors.fill: parent
        radius: root.settings.mediaCardRadius
        color: root.colors.surface0
        border.width: 1
        border.color: root.playing ? Qt.alpha(root.colors.accent, 0.38) : root.colors.glassBorder

        Behavior on border.color { enabled: root.settings.mediaAnimations; ColorAnimation { duration: 240 } }

        // Accenti morbidi che danno profondità senza coprire il glass blur.
        Rectangle {
            visible: root.settings.mediaDecorations
            width: 210; height: 210; radius: width / 2
            x: -70; y: -105
            color: Qt.alpha(root.colors.accent, root.playing ? 0.13 : 0.06)
            Behavior on color { enabled: root.settings.mediaAnimations; ColorAnimation { duration: 350 } }
        }
        Rectangle {
            visible: root.settings.mediaDecorations
            width: 150; height: 150; radius: width / 2
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: -55; bottomMargin: -75 }
            color: Qt.alpha(root.colors.blue, 0.07)
        }

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: 7; implicitHeight: 7; radius: 4
                    color: root.playing ? root.colors.accent : root.colors.subtext
                    SequentialAnimation on opacity {
                        running: root.playing && root.settings.mediaAnimations
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: root.player?.identity || root.player?.desktopEntry || "Media"
                    elide: Text.ElideRight
                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: root.colors.accent
                }
                Rectangle {
                    implicitWidth: stateText.implicitWidth + 16
                    implicitHeight: 24
                    radius: 12
                    color: root.playing ? Qt.alpha(root.colors.accent, 0.16) : root.colors.glassHover
                    Text {
                        id: stateText
                        anchors.centerIn: parent
                        text: root.playing ? "IN RIPRODUZIONE" : "IN PAUSA"
                        font.family: root.settings.fontFamily
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                        color: root.playing ? root.colors.accent : root.colors.subtext
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 20

                Item {
                    Layout.preferredWidth: root.settings.mediaCoverSize + 14
                    Layout.preferredHeight: root.settings.mediaCoverSize + 14

                    Rectangle {
                        anchors.centerIn: parent
                        width: root.settings.mediaCoverSize
                        height: width
                        radius: root.settings.mediaCoverRadius + 2
                        color: root.colors.surface1
                        opacity: 0.42
                        rotation: root.playing ? 5 : 2
                        scale: root.playing ? 1.04 : 1
                        Behavior on rotation { enabled: root.settings.mediaAnimations; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                        Behavior on scale { enabled: root.settings.mediaAnimations; NumberAnimation { duration: 350; easing.type: Easing.OutBack } }
                    }
                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: root.settings.mediaCoverSize
                        height: width
                        radius: root.settings.mediaCoverRadius
                        color: root.colors.surface1
                        scale: coverMouse.containsMouse ? 1.025 : 1
                        Behavior on scale { enabled: root.settings.mediaAnimations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        IconImage {
                            anchors.fill: parent
                            source: root.player?.trackArtUrl || ""
                        }
                        Text {
                            visible: !(root.player?.trackArtUrl)
                            anchors.centerIn: parent
                            text: "♫"
                            font.pixelSize: 40
                            color: root.colors.subtext
                        }
                        MouseArea { id: coverMouse; anchors.fill: parent; hoverEnabled: true }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 5
                    Item { Layout.fillHeight: true }
                    Text {
                        Layout.fillWidth: true
                        text: root.player?.trackTitle || "Titolo sconosciuto"
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        font.family: root.settings.fontFamily
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        color: root.colors.text
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.player?.trackArtist || "Artista sconosciuto"
                        elide: Text.ElideRight
                        font.family: root.settings.fontFamily
                        font.pixelSize: 12
                        color: root.colors.accent
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.player?.trackAlbum || ""
                        elide: Text.ElideRight
                        font.family: root.settings.fontFamily
                        font.pixelSize: 10
                        color: root.colors.subtext
                    }
                    Item { Layout.fillHeight: true }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Qt.alpha(root.colors.surface1, 0.75)
                    Rectangle {
                        width: parent.width * root.progress
                        height: parent.height
                        radius: 3
                        color: root.colors.accent
                        Behavior on width { enabled: root.settings.mediaAnimations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: root.fmtDur(root.livePosition); font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                    Item { Layout.fillWidth: true }
                    Text { text: root.fmtDur(root.player?.length); font.family: root.settings.fontFamily; font.pixelSize: 9; color: root.colors.subtext }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 12
                Repeater {
                    model: [
                        { glyph: "«", enabled: root.player?.canGoPrevious ?? false, action: () => root.player.previous() },
                        { glyph: "", enabled: root.player !== null, action: () => root.player.togglePlaying() },
                        { glyph: "»", enabled: root.player?.canGoNext ?? false, action: () => root.player.next() }
                    ]
                    delegate: Rectangle {
                        required property int index
                        required property var modelData
                        readonly property bool active: modelData.enabled
                        implicitWidth: index === 1 ? 48 : 40
                        implicitHeight: index === 1 ? 48 : 40
                        radius: width / 2
                        opacity: active ? 1 : 0.35
                        scale: controlMouse.pressed ? 0.92 : controlMouse.containsMouse ? 1.06 : 1
                        color: index === 1
                            ? root.colors.accent
                            : (controlMouse.containsMouse ? root.colors.surface1 : root.colors.glassHover)
                        Behavior on scale { enabled: root.settings.mediaAnimations; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        Behavior on color { enabled: root.settings.mediaAnimations; ColorAnimation { duration: 140 } }
                        Text {
                            visible: index !== 1
                            anchors.centerIn: parent
                            text: modelData.glyph
                            font.pixelSize: 19
                            color: root.colors.text
                        }
                        Item {
                            visible: index === 1
                            anchors.centerIn: parent
                            width: 18
                            height: 18

                            // Triangolo centrato otticamente, senza dipendere
                            // dalle metriche del glifo del font.
                            Canvas {
                                visible: !root.playing
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 1
                                width: 15
                                height: 18
                                onPaint: {
                                    const ctx = getContext("2d")
                                    ctx.reset()
                                    ctx.fillStyle = root.colors.base
                                    ctx.beginPath()
                                    ctx.moveTo(2, 1)
                                    ctx.lineTo(14, 9)
                                    ctx.lineTo(2, 17)
                                    ctx.closePath()
                                    ctx.fill()
                                }
                            }

                            Row {
                                visible: root.playing
                                anchors.centerIn: parent
                                spacing: 4
                                Repeater {
                                    model: 2
                                    Rectangle {
                                        width: 4
                                        height: 16
                                        radius: 1
                                        color: root.colors.base
                                    }
                                }
                            }
                        }
                        MouseArea {
                            id: controlMouse
                            anchors.fill: parent
                            enabled: parent.active
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: modelData.action()
                        }
                    }
                }
            }
        }
    }

    function fmtDur(secs) {
        if (!isFinite(secs) || secs <= 0) return "0:00"
        const m = Math.floor(secs / 60), s = Math.floor(secs % 60)
        return m + ":" + String(s).padStart(2, "0")
    }
}
