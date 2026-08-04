// modules/AppLauncher.qml
// Left-side sidebar launcher.
// - Search box at top
// - Scrollable app grid filtered by query
// - Apps parsed from /usr/share/applications + ~/.local/share/applications

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell.Io
import Quickshell

Item {
    id: root
    required property var colors
    signal close

    // ── App model ─────────────────────────────────────────────
    ListModel { id: appModel }

    property string searchText: ""

    // Filter proxy via JS — simple, no extra import needed
    property var filteredApps: {
        const q = searchText.toLowerCase()
        const out = []
        for (let i = 0; i < appModel.count; i++) {
            const a = appModel.get(i)
            if (!q || a.name.toLowerCase().includes(q) || (a.desc ?? "").toLowerCase().includes(q))
                out.push(a)
        }
        return out
    }

    // ── Load .desktop files ───────────────────────────────────
    Process {
        id: desktopLoader
        command: ["bash", "-c",
            "python3 << 'PYEOF' | sort -u\n" +
            "import glob, configparser, re, os\n" +
            "for ddir in ['/usr/share/applications', os.path.expanduser('~/.local/share/applications')]:\n" +
            "    for f in sorted(glob.glob(ddir + '/*.desktop')):\n" +
            "        try:\n" +
            "            cp = configparser.RawConfigParser()\n" +
            "            cp.read(f)\n" +
            "            if 'Desktop Entry' not in cp:\n" +
            "                continue\n" +
            "            dentry = cp['Desktop Entry']\n" +
            "            if dentry.get('type', '').lower() != 'application':\n" +
            "                continue\n" +
            "            if dentry.get('nodisplay', '').lower() == 'true':\n" +
            "                continue\n" +
            "            name = dentry.get('name', '')\n" +
            "            exec_cmd = re.sub(r'%[a-zA-Z]', '', dentry.get('exec', '')).strip()\n" +
            "            raw_icon = dentry.get('icon', '')\n" +
            "            comment = dentry.get('comment', '')\n" +
            "            icon_path = ''\n" +
            "            if raw_icon:\n" +
            "                if raw_icon.startswith('/') and os.path.exists(raw_icon):\n" +
            "                    icon_path = raw_icon\n" +
            "                else:\n" +
            "                    for sz in ['scalable', '48x48', '64x64', '32x32', '128x128', '24x24']:\n" +
            "                        for th in ['hicolor', 'breeze', 'Adwaita']:\n" +
            "                            for ext in ['svg', 'png', 'xpm']:\n" +
            "                                p = f'/usr/share/icons/{th}/{sz}/apps/{raw_icon}.{ext}'\n" +
            "                                if os.path.exists(p):\n" +
            "                                    icon_path = p; break\n" +
            "                            if icon_path: break\n" +
            "                        if icon_path: break\n" +
            "                    if not icon_path:\n" +
            "                        for ext in ['svg', 'png', 'xpm']:\n" +
            "                            p = f'/usr/share/pixmaps/{raw_icon}.{ext}'\n" +
            "                            if os.path.exists(p):\n" +
            "                                icon_path = p; break\n" +
            "            if name and exec_cmd:\n" +
            "                print(name + '|' + exec_cmd + '|' + icon_path + '|' + comment)\n" +
            "        except Exception:\n" +
            "            pass\n" +
            "PYEOF\n"
        ]
        onStarted: appModel.clear()
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: (line) => {
                const l = line.trim()
                if (!l) return
                const parts = l.split("|")
                const name = (parts[0] ?? "").trim()
                const exec = (parts[1] ?? "").trim()
                const icon = (parts[2] ?? "").trim()
                const desc = (parts[3] ?? "").trim()
                if (name && exec) appModel.append({ name, exec, icon, desc })
            }
        }
    }

    Component.onCompleted: desktopLoader.running = true

    // ── Background ────────────────────────────────────────────
    GlassRect {
        anchors.fill: parent
        anchors.topMargin: 44   // below bar
        radius: 0
        colors: root.colors
        blurRadius: 64
    }

    // Thin accent border on the right edge
    Rectangle {
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; topMargin: 44 }
        width: 1
        color: root.colors.accent
        opacity: 0.3
    }

    ColumnLayout {
        anchors {
            fill: parent
            topMargin: 52
            leftMargin: 12
            rightMargin: 12
            bottomMargin: 12
        }
        spacing: 12

        // ── Header ────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Applications"
                font.family: "Geist Mono"
                font.pixelSize: 16
                font.weight: Font.DemiBold
                color: root.colors.text
            }
            Item { Layout.fillWidth: true }
            // Close X
            Text {
                text: "✕"
                font.pixelSize: 14
                color: root.colors.subtext
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }
        }

        // ── Search box ────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 36
            radius: 10
            color: root.colors.surface0
            border.color: searchInput.activeFocus
                ? root.colors.accent : root.colors.glassBorder
            border.width: 1
            Behavior on border.color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                spacing: 6

                Text {
                    text: "󰍉"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 14
                    color: root.colors.subtext
                }

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    font.family: "Geist Mono"
                    font.pixelSize: 13
                    color: root.colors.text
                    text: root.searchText
                    onTextChanged: root.searchText = text
                    focus: root.visible
                    Keys.onEscapePressed: root.close()
                }

                // Clear button
                Text {
                    visible: searchInput.text !== ""
                    text: "󰅖"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    color: root.colors.subtext
                    MouseArea { anchors.fill: parent; onClicked: searchInput.text = "" }
                }
            }
        }

        // ── App list ──────────────────────────────────────────
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ListView {
                id: appList
                model: root.filteredApps
                spacing: 2

                delegate: Item {
                    required property var modelData
                    property var app: modelData

                    width: appList.width
                    height: 52

                    Rectangle {
                        id: appBg
                        anchors { fill: parent; leftMargin: 2; rightMargin: 2 }
                        radius: 10
                        color: appMa.containsMouse
                            ? root.colors.glassHover
                            : "transparent"
                        Behavior on color { ColorAnimation { duration: 100 } }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10; rightMargin: 10
                        }
                        spacing: 10

                        // Icon — load from file path, fallback to text
                        Image {
                            id: appIcon
                            width: 32; height: 32
                            source: app.icon ? "file://" + app.icon : ""
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            visible: app.icon !== "" && status === Image.Ready

                            // Fallback text icon
                            Text {
                                visible: !parent.visible
                                anchors.centerIn: parent
                                text: app.name.charAt(0).toUpperCase()
                                font.family: "Geist Mono"
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: root.colors.accent
                            }
                        }

                        // Text block
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: app.name
                                font.family: "Geist Mono"
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: root.colors.text
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: app.desc !== ""
                                Layout.fillWidth: true
                                text: app.desc ?? ""
                                font.family: "Geist Mono"
                                font.pixelSize: 10
                                color: root.colors.subtext
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: appMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            const p = Qt.createQmlObject(
                                `import Quickshell.Io; Process { command: ["sh","-c","${app.exec.replace(/"/g,'\\"')} &"] }`,
                                root)
                            p.running = true
                            root.close()
                        }
                    }
                }

                // Empty state
                Text {
                    visible: appList.count === 0
                    anchors.centerIn: parent
                    text: "No apps found"
                    font.family: "Geist Mono"
                    font.pixelSize: 13
                    color: root.colors.overlay0
                }
            }
        }
    }
}
