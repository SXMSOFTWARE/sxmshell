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
//   click a window to focus it, an empty spot to switch
OverlayWindow {
    id: root

    property var data_: OV.build("", "", Config.workspaces.count)
    property int selected: 1
    readonly property int columns: Math.min(5, Math.max(1, data_.workspaces.length))
    readonly property real cellWidth: Math.min(300, (width * 0.8 - (columns - 1) * Theme.spacing.lg) / columns)
    readonly property real cellHeight: cellWidth / Math.max(0.5, data_.aspect)

    screen: Compositor.focusedScreen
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

                    width: root.cellWidth
                    height: root.cellHeight
                    radius: Theme.shape.large
                    color: Theme.colors.surfaceContainer
                    border.width: ws.isSelected ? 2 : 1
                    border.color: ws.isSelected ? Theme.colors.onSurface : Theme.alpha(Theme.colors.onSurface, 0.08)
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

                    Repeater {
                        model: ws.modelData.windows

                        Rectangle {
                            id: window

                            required property var modelData
                            readonly property string icon: Quickshell.iconPath(modelData.cls.toLowerCase(), true) || Quickshell.iconPath(modelData.cls, true)

                            x: 4 + modelData.x * (map.width - 8)
                            y: 4 + modelData.y * (map.height - 8)
                            width: Math.max(12, modelData.w * (map.width - 8))
                            height: Math.max(12, modelData.h * (map.height - 8))
                            radius: Theme.shape.small
                            color: winArea.containsMouse ? Theme.colors.surfaceContainerHighest : Theme.colors.surfaceContainerHigh
                            border.width: 1
                            border.color: Theme.alpha(Theme.colors.onSurface, 0.12)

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
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.focusWindow(window.modelData.address)
                            }
                            Tooltip {
                                target: winArea
                                text: window.modelData.title
                            }
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spacing.sm

                    StyledText {
                        text: ws.modelData.id
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.label
                        color: ws.isSelected ? Theme.colors.onSurface : Theme.colors.outline
                    }
                    // The workspace you are on.
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: ws.isActive
                        width: 12
                        height: 2
                        radius: 1
                        color: Theme.colors.accent
                    }
                    StyledText {
                        visible: ws.modelData.windows.length > 0
                        text: ws.modelData.windows.length === 1 ? ws.modelData.windows[0].title : ws.modelData.windows.length + " windows"
                        width: Math.min(implicitWidth, root.cellWidth - 40)
                        elide: Text.ElideRight
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                    }
                }
            }
        }
    }
}
