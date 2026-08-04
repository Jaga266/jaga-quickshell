// modules/WorkspaceBar.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

RowLayout {
    id: root
    required property var colors
    spacing: 4

    Repeater {
        model: Hyprland.workspaces

        delegate: Item {
            required property var modelData
            // HyprlandWorkspace.focused = true when this workspace is on the focused monitor
            property bool isActive: modelData.focused
            // window count lives in lastIpcObject.windows (raw Hyprland IPC data)
            property bool hasWindows: (modelData.lastIpcObject?.windows ?? 0) > 0

            width: isActive ? 28 : (hasWindows ? 10 : 8)
            height: 8

            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: {
                    if (isActive)   return root.colors.accent
                    if (hasWindows) return root.colors.surface1
                    return root.colors.surface0
                }
                Behavior on color { ColorAnimation { duration: 200 } }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: Hyprland.dispatch("workspace " + modelData.id)
            }
        }
    }
}
