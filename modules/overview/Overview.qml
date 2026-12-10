pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.themes
import "../../core/Overview.js" as OV

// Super+Tab: every workspace as a small map of its windows, read from
// hyprctl when it opens.
//
//   arrows  move    Enter  go there    1-9  go to that one    Esc  close
//   N  the first unused workspace (also Super+N anywhere)
//   click a window to focus it, an empty spot to switch; drag a window onto
//   another workspace to move it there
OverlayWindow {
    id: root

    property var data_: OV.build("", "", Config.workspaces.count)
    property int selected: 1
    readonly property int columns: Math.min(5, Math.max(1, data_.workspaces.length + (canAdd ? 1 : 0)))
    readonly property bool canAdd: Config.workspaces.limit <= 0 || data_.workspaces.length < Config.workspaces.limit
    readonly property real cellWidth: Math.min(300, (width * 0.8 - (columns - 1) * Theme.spacing.lg) / columns)
    readonly property real cellHeight: cellWidth / Math.max(0.5, data_.aspect)

    screen: pinnedScreen
    namespace: "sxmshell-overview"
    open: ShellState.overviewOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.55
    onDismissed: ShellState.overviewOpen = false

    onOpenChanged: {
        if (open) {
            reader.running = false;
            reader.running = true;
            keys.forceActiveFocus();
        }
    }

    function move(dir) {
        selected = OV.step(selected, dir, data_.workspaces.length, columns);
    }

    function go() {
        ShellState.overviewOpen = false;
        Compositor.switchWorkspace(selected);
    }

    // Drop: move it at once in the picture, then ask Hyprland and re-read.
    function moveWindow(address, workspace) {
        data_ = OV.moveLocal(data_, address, workspace);
        Compositor.moveWindowTo(address, workspace);
        rereadAfterMove.restart();
    }

    // "+": one more tile, kept (workspaces.count), and the overview stays
    // open so a window can be dragged onto it. Hyprland drops an empty
    // workspace as soon as you leave it, so switching there alone showed
    // nothing new.
    function addWorkspace() {
        const id = data_.workspaces.length + 1;
        if (Config.workspaces.limit > 0 && id > Config.workspaces.limit)
            return;
        Config.workspaces.count = Math.max(Config.workspaces.count, id);
        data_ = OV.withCount(data_, id);
        selected = id;
    }

    function newWorkspace() {
        ShellState.overviewOpen = false;
        Compositor.newWorkspace();
    }

    Timer {
        id: rereadAfterMove
        interval: 250
        onTriggered: {
            reader.running = false;
            reader.running = true;
        }
    }

    function focusWindow(address) {
        ShellState.overviewOpen = false;
        Compositor.focusWindow(address);
    }

    Process {
        id: reader
        command: ["sh", "-c", "hyprctl -j clients; printf '\\036'; hyprctl -j monitors; : overview"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.split("\x1e");
                root.data_ = OV.build(parts[0], parts[1] || "", Config.workspaces.count);
                root.selected = root.data_.active;
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const k = event.key;
            if (k === Qt.Key_Escape)
                ShellState.overviewOpen = false;
            else if (k === Qt.Key_Left)
                root.move("left");
            else if (k === Qt.Key_Right || k === Qt.Key_Tab)
                root.move("right");
            else if (k === Qt.Key_Up)
                root.move("up");
            else if (k === Qt.Key_Down)
                root.move("down");
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                root.go();
            else if (k === Qt.Key_N)
                root.newWorkspace();
            else if (k >= Qt.Key_1 && k <= Qt.Key_9 && k - Qt.Key_0 <= root.data_.workspaces.length) {
                root.selected = k - Qt.Key_0;
                root.go();
            } else
                return;
            event.accepted = true;
        }
    }

    Grid {
        anchors.centerIn: parent
        columns: root.columns
        spacing: Theme.spacing.lg

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }

        Repeater {
            model: root.data_.workspaces

            Column {
                id: ws

                required property var modelData
                readonly property bool isSelected: root.selected === modelData.id
                readonly property bool isActive: root.data_.active === modelData.id

                spacing: Theme.spacing.sm

                Rectangle {
                    id: map
                    objectName: "workspaceTile"
                    readonly property int workspaceId: ws.modelData.id

                    width: root.cellWidth
                    height: root.cellHeight
                    radius: Theme.shape.large
                    color: drop.containsDrag ? Theme.colors.surfaceContainerHigh : Theme.colors.surfaceContainer
                    border.width: ws.isSelected || drop.containsDrag ? 2 : 1
                    border.color: drop.containsDrag ? Theme.colors.accent : ws.isSelected ? Theme.colors.onSurface : Theme.alpha(Theme.colors.onSurface, 0.08)
                    clip: true

                    // Click on an empty spot: switch there.
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.selected = ws.modelData.id;
                            root.go();
                        }
                    }

                    // The workspace you are on: a short accent line.
                    Rectangle {
                        visible: ws.isActive
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 18
                        height: 3
                        radius: 1.5
                        color: Theme.colors.accent
                    }

                    DropArea {
                        id: drop
                        anchors.fill: parent
                        keys: ["sxmshell-window"]
                        onDropped: d => {
                            const address = d.source && d.source.address ? d.source.address : "";
                            if (address !== "")
                                root.moveWindow(address, ws.modelData.id);
                        }
                    }

                    Repeater {
                        model: ws.modelData.windows

                        Rectangle {
                            id: window
                            objectName: "overviewWindow"

                            required property var modelData
                            readonly property string address: modelData.address
                            readonly property string icon: Quickshell.iconPath(modelData.cls.toLowerCase(), true) || Quickshell.iconPath(modelData.cls, true)
                            readonly property real homeX: 4 + modelData.x * (map.width - 8)
                            readonly property real homeY: 4 + modelData.y * (map.height - 8)

                            x: homeX
                            y: homeY
                            width: Math.max(12, modelData.w * (map.width - 8))
                            height: Math.max(12, modelData.h * (map.height - 8))
                            radius: Theme.shape.small
                            color: winArea.containsMouse || winArea.drag.active ? Theme.colors.surfaceContainerHighest : Theme.colors.surfaceContainerHigh
                            border.width: 1
                            border.color: winArea.drag.active ? Theme.colors.accent : Theme.alpha(Theme.colors.onSurface, 0.12)
                            opacity: winArea.drag.active ? 0.85 : 1

                            // Dragged out of its tile: drawn above every tile.
                            Drag.active: winArea.drag.active
                            Drag.keys: ["sxmshell-window"]
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2
                            states: State {
                                when: winArea.drag.active
                                ParentChange {
                                    target: window
                                    parent: dragLayer
                                }
                            }

                            Image {
                                anchors.centerIn: parent
                                visible: window.icon !== "" && status === Image.Ready
                                width: Math.min(32, parent.width * 0.4, parent.height * 0.4)
                                height: width
                                sourceSize: Qt.size(64, 64)
                                source: window.icon
                                asynchronous: true
                            }
                            StyledText {
                                anchors.centerIn: parent
                                visible: window.icon === ""
                                text: (window.modelData.cls.split(".").pop() || "?").slice(0, 1).toUpperCase()
                                font.family: Theme.font.mono
                                color: Theme.colors.onSurfaceVariant
                            }

                            MouseArea {
                                id: winArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                drag.target: window
                                drag.threshold: 6
                                onClicked: root.focusWindow(window.modelData.address)
                                onReleased: {
                                    if (!drag.active)
                                        return;
                                    window.Drag.drop();
                                    // Back home (or gone, once the model moves it).
                                    window.x = Qt.binding(() => window.homeX);
                                    window.y = Qt.binding(() => window.homeY);
                                }
                            }
                            Tooltip {
                                target: winArea
                                text: window.modelData.title
                            }
                        }
                    }

                    // The workspace number, big and faint, over its windows
                    // (the pointer goes through it).
                    Text {
                        anchors.centerIn: parent
                        text: ws.modelData.id
                        color: ws.isActive ? Theme.colors.accent : Theme.colors.onSurface
                        opacity: ws.isSelected ? 0.28 : 0.16
                        font.family: Theme.font.family
                        font.pixelSize: Math.round(map.height * 0.62)
                        font.weight: Font.Light
                        font.letterSpacing: -2
                    }
                }
            }
        }

        // One more workspace after the last tile (no limit unless set).
        // A window dropped here moves to it.
        Rectangle {
            objectName: "addWorkspaceTile"
            visible: root.canAdd
            width: root.cellWidth
            height: root.cellHeight
            radius: Theme.shape.large
            color: addDrop.containsDrag || addArea.containsMouse ? Theme.colors.surfaceContainer : "transparent"
            border.width: addDrop.containsDrag ? 2 : 1
            border.color: addDrop.containsDrag ? Theme.colors.accent : Theme.alpha(Theme.colors.onSurface, 0.14)

            Icon {
                anchors.centerIn: parent
                icon: "add"
                size: Math.round(root.cellHeight * 0.3)
                color: Theme.colors.onSurfaceVariant
            }

            MouseArea {
                id: addArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.addWorkspace()
            }
            Tooltip {
                target: addArea
                text: I18n.t("New workspace (N)")
            }
            DropArea {
                id: addDrop
                anchors.fill: parent
                keys: ["sxmshell-window"]
                onDropped: d => {
                    if (!d.source || !d.source.address)
                        return;
                    const id = root.data_.workspaces.length + 1;
                    Config.workspaces.count = Math.max(Config.workspaces.count, id);
                    root.moveWindow(d.source.address, id);
                }
            }
        }
    }

    // Windows being dragged are lifted here, above every tile.
    Item {
        id: dragLayer
        anchors.fill: parent
    }
}
