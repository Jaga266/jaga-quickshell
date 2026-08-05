import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

Item {
    id: root
    required property var colors
    required property var settings

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(item => item.isPlaying)
        || players.find(item => item.trackTitle && item.trackTitle !== "")
        || null
    implicitWidth: player ? content.implicitWidth : 0
    implicitHeight: 28
    visible: player !== null

    RowLayout {
        id: content
        anchors.fill: parent
        spacing: 6
        transform: Translate { y: 1 }

        Text {
            Layout.fillHeight: true
            verticalAlignment: Text.AlignVCenter
            text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
            font.family: "FiraCode Nerd Font Mono"
            font.pixelSize: root.settings.nowPlayingIconSize
            color: root.colors.text
            transform: Translate { y: -1 }
        }
        Text {
            Layout.fillHeight: true
            Layout.maximumWidth: 210
            verticalAlignment: Text.AlignVCenter
            text: root.player ? root.player.trackTitle || root.player.identity || "Media" : ""
            elide: Text.ElideRight
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.nowPlayingTitleSize
            font.weight: Font.Medium
            color: root.colors.text
        }
        Text {
            Layout.fillHeight: true
            Layout.maximumWidth: 130
            verticalAlignment: Text.AlignVCenter
            visible: root.player && root.player.trackArtist
            text: root.player?.trackArtist || ""
            elide: Text.ElideRight
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.nowPlayingArtistSize
            color: root.colors.subtext
        }
    }
}
