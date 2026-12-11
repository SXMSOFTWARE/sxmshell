pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.services
import qs.themes
import "../../core/Switcher.js" as SW

// Alt+Tab: the open windows, the one used last first, starting on the
// previous one. Tab / arrows move, letting go of Alt (or Enter, or a click)
// goes there, Esc stays where you were. Settings -> Windows.
OverlayWindow {
    id: root

    property var windows: []
    property int index: 0
    property bool loaded: false
    property bool commitWhenLoaded: false
    readonly property var current: windows[index] ?? null
    readonly property int columns: Math.max(1, Math.min(windows.length, Math.floor((width * 0.86) / (tileWidth + Theme.spacing.md))))
    readonly property real tileWidth: Config.switcher.previews ? 220 : 132

    screen: pinnedScreen
    namespace: "sxmshell-switcher"
    open: ShellState.switcherOpen && Config.switcher.enabled
    exclusiveKeyboard: true
    scrimOpacity: 0.35
    onDismissed: ShellState.switcherOpen = false

    onOpenChanged: {
        if (open) {
            loaded = false;
            commitWhenLoaded = false;
            windows = [];
            reader.running = false;
            reader.running = true;
            keys.forceActiveFocus();
        }
    }

    function step(dir) {
        index = SW.step(index, windows.length, dir);
    }
    function commit() {
        if (!open)
            return;
        const w = current;
        ShellState.switcherOpen = false;
        if (w)
            Compositor.focusWindow(w.address);
    }
    function cancel() {
        ShellState.switcherOpen = false;
    }
    function toplevelFor(address) {
        const list = Hyprland.toplevels?.values ?? [];
        return list.find(t => SW.sameAddress(t.address, address))?.wayland ?? null;
    }

    Connections {
        target: ShellState
        function onSwitcherStep(dir) {
            root.step(dir);
        }
        function onSwitcherCommit() {
            // Released before the window list was read: go back to the
            // previous window all the same.
            if (root.loaded)
                root.commit();
            else
                root.commitWhenLoaded = true;
        }
    }

    Process {
        id: reader
        command: ["sh", "-c", "hyprctl -j clients; printf '\\036'; hyprctl -j activeworkspace; : switcher"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                let ws = undefined, mon = undefined;
                try {
                    const a = JSON.parse(parts[1] || "{}");
                    ws = a.id;
                    mon = a.monitorID;
                } catch (e) {}
                root.windows = SW.build(parts[0], { scope: Config.switcher.scope, workspace: ws, monitor: mon });
                root.index = ShellState.switcherFirstDir < 0 ? Math.max(0, root.windows.length - 1) : SW.first(root.windows.length);
                root.loaded = true;
                if (root.commitWhenLoaded)
                    root.commit();
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape)
                root.cancel();
            else if (k === Qt.Key_Backtab || k === Qt.Key_Left || k === Qt.Key_Up)
                root.step(-1);
            else if (k === Qt.Key_Tab || k === Qt.Key_Right || k === Qt.Key_Down)
                root.step(event.modifiers & Qt.ShiftModifier ? -1 : 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                root.commit();
            else if (k === Qt.Key_Q || k === Qt.Key_W) {
                // Close the picked window and stay open.
                const w = root.current;
                if (w) {
                    Compositor.closeWindow(w.address);
                    root.windows = root.windows.filter(x => x.address !== w.address);
                    root.index = Math.min(root.index, Math.max(0, root.windows.length - 1));
                }
            } else
                return;
            event.accepted = true;
        }
        // Letting go of the modifier that opened it goes to the window.
        Keys.onReleased: event => {
            const k = event.key;
            if (k === Qt.Key_Alt || k === Qt.Key_Meta || k === Qt.Key_Super_L || k === Qt.Key_Super_R || k === Qt.Key_AltGr) {
                root.commit();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        id: panel
        objectName: "switcherPanel"

        anchors.centerIn: parent
        width: Math.min(parent.width - 64, grid.implicitWidth + Theme.spacing.lg * 2)
        height: Math.min(parent.height - 96, column.implicitHeight + Theme.spacing.lg * 2)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        border.width: 1
        border.color: Theme.hairline(0.08)
        GlassRim {
            radius: parent.radius
        }
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        // Clicks inside don't close it.
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            StyledText {
                visible: root.loaded && root.windows.length === 0
                Layout.alignment: Qt.AlignHCenter
                text: I18n.t("No open windows")
                color: Theme.colors.onSurfaceVariant
            }

            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(grid.implicitHeight, root.height - 220)
                contentHeight: grid.implicitHeight
                contentWidth: width
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                visible: root.windows.length > 0

                Grid {
                    id: grid
                    anchors.horizontalCenter: parent.horizontalCenter
                    columns: root.columns
                    spacing: Theme.spacing.md

                    Repeater {
                        model: root.windows

                        Rectangle {
                            id: tile
                            objectName: "switcherTile"

                            required property var modelData
                            required property int index
                            readonly property bool selected: root.index === index
                            readonly property var entry: Apps.find(modelData.cls)

                            width: root.tileWidth
                            height: inner.implicitHeight + Theme.spacing.sm * 2
                            radius: Theme.shape.large
                            color: selected ? Theme.colors.surfaceContainerHigh : "transparent"
                            border.width: selected ? 2 : 0
                            border.color: Theme.colors.accent

                            StateLayer {
                                radius: tile.radius
                                onClicked: {
                                    root.index = tile.index;
                                    root.commit();
                                }
                            }
                            // Only a pointer that moves picks a tile: one
                            // already resting where the tile opens does not.
                            HoverHandler {
                                property point last: Qt.point(-1, -1)
                                onPointChanged: {
                                    const p = point.scenePosition;
                                    if (!hovered)
                                        return;
                                    if (last.x >= 0 && (Math.abs(p.x - last.x) > 2 || Math.abs(p.y - last.y) > 2))
                                        root.index = tile.index;
                                    last = p;
                                }
                                onHoveredChanged: if (!hovered)
                                    last = Qt.point(-1, -1)
                            }

                            ColumnLayout {
                                id: inner
                                anchors.fill: parent
                                anchors.margins: Theme.spacing.sm
                                spacing: Theme.spacing.sm

                                Rectangle {
                                    visible: Config.switcher.previews
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: width * 0.6
                                    radius: Theme.shape.medium
                                    color: Theme.colors.surfaceContainer
                                    clip: true

                                    Loader {
                                        id: capture
                                        anchors.fill: parent
                                        active: Config.switcher.previews && root.open
                                        source: "WindowCapture.qml"
                                        onLoaded: item.toplevel = root.toplevelFor(tile.modelData.address)
                                    }
                                    AppIcon {
                                        anchors.centerIn: parent
                                        width: 48
                                        height: 48
                                        visible: !(capture.item && capture.item.hasContent)
                                        source: Apps.iconFor(tile.entry)
                                        name: tile.entry?.name ?? tile.modelData.cls
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spacing.sm

                                    AppIcon {
                                        Layout.preferredWidth: Config.switcher.previews ? 20 : 40
                                        Layout.preferredHeight: Layout.preferredWidth
                                        Layout.alignment: Config.switcher.previews ? Qt.AlignVCenter : Qt.AlignHCenter
                                        source: Apps.iconFor(tile.entry)
                                        name: tile.entry?.name ?? tile.modelData.cls
                                    }
                                    StyledText {
                                        visible: Config.switcher.previews
                                        Layout.fillWidth: true
                                        text: tile.modelData.title || tile.entry?.name || tile.modelData.cls
                                        elide: Text.ElideRight
                                    }
                                    StyledText {
                                        visible: Config.switcher.showWorkspace && Config.switcher.previews
                                        text: String(tile.modelData.workspace)
                                        font.family: Theme.font.mono
                                        font.pixelSize: Theme.font.small
                                        color: Theme.colors.onSurfaceVariant
                                    }
                                }
                                StyledText {
                                    visible: !Config.switcher.previews
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: tile.entry?.name || tile.modelData.cls
                                    elide: Text.ElideRight
                                    font.pixelSize: Theme.font.label
                                }
                            }
                        }
                    }
                }
            }

            // The picked window's full title.
            StyledText {
                visible: root.current !== null
                Layout.fillWidth: true
                Layout.maximumWidth: grid.implicitWidth
                horizontalAlignment: Text.AlignHCenter
                text: root.current ? root.current.title + (Config.switcher.showWorkspace ? "  ·  " + I18n.t("Workspace") + " " + root.current.workspace : "") : ""
                elide: Text.ElideMiddle
                color: Theme.colors.onSurfaceVariant
                font.pixelSize: Theme.font.label
            }
        }
    }
}
