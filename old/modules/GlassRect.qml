// modules/GlassRect.qml
// Reusable glassmorphism surface.
// Usage:
//   GlassRect { colors: wallust; radius: 12 }

import QtQuick
import QtQuick.Effects

Item {
    id: root
    required property var colors
    property real radius: 12
    property real blurRadius: 48
    property real glassOpacity: 1.0

    // The blur captures whatever is behind this item
    MultiEffect {
        anchors.fill: parent
        source: ShaderEffectSource {
            sourceRect: Qt.rect(root.x, root.y, root.width, root.height)
            live: true
        }
        blurEnabled: true
        blur: 1.0
        blurMax: root.blurRadius
    }

    // Tinted overlay
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.colors.glass
        opacity: root.glassOpacity
        border.color: root.colors.glassBorder
        border.width: 1
    }
}
