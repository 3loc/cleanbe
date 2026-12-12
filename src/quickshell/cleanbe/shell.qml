//@ pragma IconTheme CleanBe
// cleanbe: the top bar, drawn the BeOS way: grey bevelled cells and the
// CleanBe icons. Full width, and it reserves its own strip so no window sits
// under it. Left to right: one cell per open application, workspaces in
// the centre, then status, tray, date and clock.
// Icons come from the CleanBe icon theme (icons/ in the repo). Colours are
// palette tokens, expanded by tools/render.sh.

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.WindowManager
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Services.Pipewire

ShellRoot {
    id: shell

    readonly property color cPanel: "@surface@"
    readonly property color cRaised: "@edge@"
    readonly property color cActive: "@dim@"
    readonly property color cLight: "@hover@"
    readonly property color cDark: "@shade@"
    readonly property color cMute: "@mute@"
    readonly property color cBody: "@body@"
    readonly property color cAccent: "@accent@"
    readonly property color cInfo: "@info@"
    readonly property string mono: "monospace"
    readonly property string sans: "sans-serif"

    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup(); }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Volume and LAN address: one small poll.
    property string statusText: ""
    readonly property var parts: statusText.split("|")
    readonly property int barH: 28
    Process {
        id: statusProc
        command: ["sh", "-c", "v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{ if ($3 ~ /MUTED/) printf \"vol muted\"; else printf \"vol %d%%\", $2*100 + 0.5 }'); h=$(cat /proc/sys/kernel/hostname); a=$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1); printf '%s|%s|%s' \"$v\" \"$h\" \"$a\""]
        stdout: StdioCollector { onStreamFinished: shell.statusText = text }
    }
    // wpctl stays the source of the number; PipeWire only says when to re-read,
    // so a change from the keyboard or another program shows at once.
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Connections {
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
        function onVolumeChanged() { statusProc.running = true; }
        function onMutedChanged() { statusProc.running = true; }
    }
    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() { statusProc.running = true; }
    }

    // Run one volume command, then re-read the status so the cell follows at once.
    function vol(cmd) { volProc.command = ["sh", "-c", cmd]; volProc.running = true; }
    Process { id: volProc; onExited: statusProc.running = true }
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: statusProc.running = true }

    // One bar per output, bound to the live screen list: a bare PanelWindow is
    // not recreated when the monitor sleeps and wakes, and the bar stays gone.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            id: panel
            anchors { top: true; left: true; right: true }
            implicitHeight: shell.barH
            exclusiveZone: shell.barH
            color: shell.cPanel
            WlrLayershell.namespace: "deskbar"
            WlrLayershell.layer: WlrLayer.Top

            readonly property var groups: {
                const g = {};
                const all = ToplevelManager.toplevels.values;
                for (let i = 0; i < all.length; i++) {
                    const t = all[i];
                    if (!t.appId || t.appId === "org.quickshell") continue;
                    (g[t.appId] = g[t.appId] || []).push(t);
                }
                return Object.keys(g).sort().map(id => ({
                    appId: id, windows: g[id], active: g[id].some(w => w.activated)
                }));
            }

            // Desktop entries load after the shell starts. Reading the list here makes
            // every binding that calls entryFor re-run once they are in; without it
            // the first lookup returns null and the cell keeps its fallback forever.
            function entryFor(appId) {
                const loaded = DesktopEntries.applications.values.length;
                return loaded >= 0 ? DesktopEntries.heuristicLookup(appId) : null;
            }
            function nameFor(appId) {
                const e = entryFor(appId);
                if (e && e.name) return e.name;
                const tail = String(appId).split(".").pop().replace(/[-_]/g, " ");
                return tail.charAt(0).toUpperCase() + tail.slice(1);
            }
            function iconFor(appId) {
                const e = entryFor(appId);
                return Quickshell.iconPath(e && e.icon ? e.icon : appId, "application-x-executable");
            }

            // Bevel along the whole bar: light line on top, dark line below.
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top }
                        height: 1; color: shell.cLight; opacity: 0.45 }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 1; color: shell.cDark }

            // Left: the open applications. Clipped so a long list
            // cannot run under the workspaces.
            Item {
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: wsRow.left; rightMargin: 12 }
                clip: true
                Row {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    Repeater {
                        model: panel.groups
                        Cell {
                            id: appCell
                            required property var modelData
                            lit: modelData.active
                            onClicked: {
                                const ws = modelData.windows;
                                const cur = ws.findIndex(w => w.activated);
                                ws[cur >= 0 ? (cur + 1) % ws.length : 0].activate();
                            }
                            IconImage { implicitSize: 18; source: panel.iconFor(appCell.modelData.appId) }
                            Text {
                                text: panel.nameFor(appCell.modelData.appId)
                                color: appCell.modelData.active ? "#ffffff" : shell.cBody
                                font.family: shell.sans; font.pixelSize: 11
                                font.weight: appCell.modelData.active ? Font.Bold : Font.Normal
                            }
                            Text {
                                visible: appCell.modelData.windows.length > 1
                                text: appCell.modelData.windows.length
                                color: shell.cMute; font.family: shell.mono; font.pixelSize: 9
                            }
                        }
                    }
                }
            }

            // Centre: workspaces
            Row {
                id: wsRow
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: WindowManager.windowsets
                    Rectangle {
                        id: wsCell
                        required property var modelData
                        required property int index
                        readonly property var bits: String(modelData.name || "").split(":")
                        width: 78; height: 20
                        color: modelData.active ? shell.cAccent : (wsMouse.containsMouse ? shell.cActive : shell.cRaised)
                        border.width: 1; border.color: shell.cDark
                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 4
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: wsCell.bits.length > 1 ? wsCell.bits.slice(1).join(":") : String(wsCell.modelData.name || wsCell.index + 1)
                            color: wsCell.modelData.active ? "#000000" : shell.cMute
                            font.family: shell.mono; font.pixelSize: 10
                            font.weight: wsCell.modelData.active ? Font.Bold : Font.Normal
                        }
                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: if (wsCell.modelData.canActivate) wsCell.modelData.activate()
                        }
                    }
                }
            }

            // Right: status, tray, date and clock
            Row {
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                Cell {
                    hoverable: false
                    Text { text: shell.parts[2] || ""; color: shell.cInfo; font.family: shell.mono; font.pixelSize: 10 }
                }
                // Volume: click mutes, the wheel steps 5%.
                Cell {
                    visible: (shell.parts[0] || "") !== ""
                    onClicked: shell.vol("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
                    onWheel: wheel => shell.vol(wheel.angleDelta.y > 0
                        ? "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"
                        : "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
                    Text { text: shell.parts[0] || ""; color: shell.cBody; font.family: shell.mono; font.pixelSize: 10 }
                }
                Cell {
                    hoverable: false
                    visible: SystemTray.items.values.length > 0
                    Repeater {
                        model: SystemTray.items
                        MouseArea {
                            id: trayItem
                            required property var modelData
                            implicitWidth: 20; implicitHeight: 22
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                                else if (mouse.button === Qt.MiddleButton) modelData.secondaryActivate();
                                else trayMenu.open();
                            }
                            IconImage { anchors.centerIn: parent; implicitSize: 15; source: trayItem.modelData.icon }
                            QsMenuAnchor {
                                id: trayMenu
                                menu: trayItem.modelData.menu
                                anchor {
                                    window: panel
                                    rect.x: trayItem.mapToItem(null, 0, 0).x
                                    rect.y: shell.barH
                                    edges: Edges.Bottom
                                }
                            }
                        }
                    }
                }
                Cell {
                    hoverable: false
                    Text { text: Qt.formatDateTime(clock.date, "ddd d MMM"); color: shell.cMute; font.family: shell.mono; font.pixelSize: 10 }
                    Text { text: Qt.formatDateTime(clock.date, "HH:mm"); color: shell.cAccent; font.family: shell.mono; font.pixelSize: 12; font.weight: Font.Bold }
                }
            }
        }
    }

    // The desktop: Home, disk and Trash, then whatever is in ~/Desktop, so it
    // shows the same things as the Desktop folder in the file manager. Columns
    // fill top to bottom from the top-left corner. Double-click opens; a
    // .desktop file is shown by its Name and Icon and launched with gio.
    readonly property string deskDir: (Quickshell.env("HOME") || "") + "/Desktop"
    function suffixIcon(sfx) {
        const k = String(sfx).toLowerCase();
        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp"].indexOf(k) >= 0) return "image-x-generic";
        if (["mp3", "flac", "ogg", "wav", "m4a"].indexOf(k) >= 0) return "audio-x-generic";
        if (["mp4", "mkv", "mov", "webm", "avi"].indexOf(k) >= 0) return "video-x-generic";
        if (["zip", "gz", "xz", "zst", "tar", "7z", "rar"].indexOf(k) >= 0) return "package-x-generic";
        if (k === "pdf") return "application-pdf";
        return "text-x-generic";
    }
    FolderListModel {
        id: deskFiles
        folder: "file://" + shell.deskDir
        showDirsFirst: true
        showHidden: false
        sortField: FolderListModel.Name
    }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: deskWin
            required property var modelData
            screen: modelData
            anchors { top: true; left: true }
            margins { top: 14; left: 10 }
            implicitWidth: Math.max(deskGrid.implicitWidth, 96)
            implicitHeight: Math.max(modelData.height - shell.barH - 28, 76)
            exclusiveZone: 0
            color: "transparent"
            mask: Region { item: deskGrid }
            WlrLayershell.namespace: "deskbar-icons"
            WlrLayershell.layer: WlrLayer.Bottom

            GridLayout {
                id: deskGrid
                flow: GridLayout.TopToBottom
                rows: Math.max(1, Math.floor(deskWin.implicitHeight / 76))
                rowSpacing: 14; columnSpacing: 0
                Repeater {
                    model: [
                        { icon: "user-home", label: Quickshell.env("USER") || "home", open: Quickshell.env("HOME") },
                        { icon: "drive-harddisk", label: "disk", open: "/" },
                        { icon: "user-trash", label: "Trash", open: "trash:///" }
                    ]
                    DeskIcon {
                        required property var modelData
                        label: modelData.label
                        art: Quickshell.iconPath(modelData.icon, "folder")
                        onOpened: Quickshell.execDetached(["xdg-open", modelData.open])
                    }
                }
                Repeater {
                    model: deskFiles
                    DeskIcon {
                        id: fileIcon
                        required property string fileName
                        required property string filePath
                        required property string fileSuffix
                        required property bool fileIsDir
                        readonly property bool launcher: !fileIsDir && fileSuffix === "desktop"
                        readonly property string body: launcherText.item ? launcherText.item.text() : ""
                        function field(key) {
                            const m = body.match(new RegExp("^" + key + "=(.*)$", "m"));
                            return m ? m[1].trim() : "";
                        }
                        Loader {
                            id: launcherText
                            active: fileIcon.launcher
                            sourceComponent: FileView { path: fileIcon.filePath; blockLoading: true }
                        }
                        label: launcher ? (field("Name") || fileName) : fileName
                        art: {
                            if (fileIsDir) return Quickshell.iconPath("folder", "folder");
                            if (!launcher) return Quickshell.iconPath(shell.suffixIcon(fileSuffix), "text-x-generic");
                            const i = field("Icon");
                            return i.charAt(0) === "/" ? "file://" + i : Quickshell.iconPath(i || "application-x-executable", "application-x-executable");
                        }
                        onOpened: Quickshell.execDetached(launcher ? ["gio", "launch", filePath]
                            : ["xdg-open", filePath])
                    }
                }
            }
        }
    }

    // One desktop icon: picture, label underneath, yellow label when hovered.
    component DeskIcon: MouseArea {
        id: di
        property string label: ""
        property string art: ""
        signal opened()
        implicitWidth: 96
        implicitHeight: 62
        hoverEnabled: true
        onDoubleClicked: di.opened()
        IconImage {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
            implicitSize: 40
            source: di.art
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: Math.min(diLabel.implicitWidth, di.width - 12) + 8; height: 16
            color: di.containsMouse ? shell.cAccent : "transparent"
            Text {
                id: diLabel
                anchors.centerIn: parent
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: di.label
                color: di.containsMouse ? "#000000" : shell.cBody
                font.family: shell.sans; font.pixelSize: 11
            }
        }
    }

    // One bar cell: raised face with a light edge on the left and a dark one
    // on the right. Children are laid out in a row inside it.
    component Cell: MouseArea {
        id: r
        property bool lit: false
        property bool hoverable: true
        default property alias content: inner.data
        width: inner.implicitWidth + 18
        height: shell.barH
        hoverEnabled: true
        cursorShape: hoverable ? Qt.PointingHandCursor : Qt.ArrowCursor
        Rectangle {
            anchors.fill: parent
            color: r.lit ? shell.cActive : (r.hoverable && r.containsMouse ? shell.cRaised : shell.cPanel)
        }
        Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: 1; color: shell.cLight; opacity: 0.45 }
        Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: 1; color: shell.cDark }
        RowLayout { id: inner; anchors.centerIn: parent; spacing: 7 }
    }
}
