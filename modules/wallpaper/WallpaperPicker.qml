pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.core
import qs.integrations
import qs.modules.settings.parts
import qs.services
import qs.themes
import "../../core/Wallpaper.js" as W

// Super+W: the wallpaper folder as a grid. Picking sets it at once (swww
// grows it out of the thumbnail); the picker stays open to try another.
//
//   arrows  move    Enter  set    R  random    Esc  close
OverlayWindow {
    id: root

    readonly property alias grid: grid

    screen: Compositor.focusedScreen
    namespace: "sxmshell-wallpaper"
    open: ShellState.wallpaperOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.1
    onDismissed: ShellState.wallpaperOpen = false

    onOpenChanged: {
        if (open) {
            grid.reload();
            grid.forceActiveFocus();
        }
    }

    function setAt(index) {
        grid.pick(index);
    }

    function random() {
        const path = W.randomOther(grid.model, Wallpaper.current, Math.random());
        const i = grid.model.indexOf(path);
        if (i >= 0) {
            grid.positionViewAtIndex(i, GridView.Contain);
            Qt.callLater(() => root.setAt(i));
        }
    }

    Elevation {
        target: card
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(parent.height * 0.08)
        width: Math.min(parent.width - 96, 1080)
        // Rows that are there (at least two), up to 62% of the screen.
        readonly property real cellHeight: Math.floor((width - Theme.spacing.lg * 2) / 4) * 0.5625
        height: Math.min(parent.height * 0.62, Theme.spacing.lg * 2 + Theme.spacing.md * 2 + 76 + Math.max(2, Math.ceil(grid.count / 4)) * cellHeight)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        clip: true

        opacity: root.open ? 1 : 0
        transform: Translate {
            y: root.open ? 0 : 16
            Behavior on y {
                NumberAnimation {
                    duration: Theme.anim.medium
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.anim.emphasizedDecel
                }
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.md

                StyledText {
                    text: I18n.t("Wallpaper")
                    font.pixelSize: Theme.font.title
                    color: Theme.colors.onSurface
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Config.wallpaper.folder
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                    elide: Text.ElideMiddle
                }
                StyledText {
                    text: I18n.t("Colors from it")
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.onSurfaceVariant
                }
                Switch {
                    checked: Config.wallpaper.syncColors
                    onClicked: Config.wallpaper.syncColors = !Config.wallpaper.syncColors
                }
                TextButton {
                    text: I18n.t("Random")
                    enabled: grid.count > 1
                    onClicked: root.random()
                }
            }

            ImageGrid {
                id: grid

                Layout.fillWidth: true
                Layout.fillHeight: true
                folders: [Config.wallpaper.folder]
                columns: 4
                ratio: 0.5625
                limit: 400
                showCurrent: true
                selected: Wallpaper.current
                focus: true
                highlightFollowsCurrentItem: false
                onPicked: path => Wallpaper.set(path, W.transitionPos(pickedPoint.x, pickedPoint.y, root.width, root.height))

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape)
                        ShellState.wallpaperOpen = false;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                        root.setAt(grid.currentIndex);
                    else if (event.key === Qt.Key_R)
                        root.random();
                    else
                        return;
                    event.accepted = true;
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 96
                    visible: grid.empty
                    spacing: Theme.spacing.sm

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: "wallpaper"
                        size: 36
                        color: Theme.colors.outline
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: I18n.t("No pictures in %1", [Config.wallpaper.folder])
                        color: Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: I18n.t("Put some there, or pick another folder in Settings → Appearance")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                        wrapMode: Text.Wrap
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.lg

                StyledText {
                    Layout.fillWidth: true
                    text: Wallpaper.error !== "" ? Wallpaper.error : Wallpaper.busy ? I18n.t("Setting") : Config.wallpaper.syncColors && ThemeImport.status !== "" ? ThemeImport.status : Wallpaper.current.replace(Paths.home, "~")
                    font.family: Wallpaper.error === "" && !Wallpaper.busy ? Theme.font.mono : Theme.font.family
                    font.pixelSize: Theme.font.small
                    color: Wallpaper.error !== "" ? Theme.colors.accent : Theme.colors.outline
                    elide: Text.ElideMiddle
                }

                Repeater {
                    model: [
                        { keys: ["←", "→"], label: I18n.t("move") },
                        { keys: ["Enter"], label: I18n.t("set") },
                        { keys: ["R"], label: I18n.t("random") },
                        { keys: ["Esc"], label: I18n.t("close") }
                    ]
                    Row {
                        required property var modelData
                        spacing: Theme.spacing.xs + 2
                        Keycap {
                            anchors.verticalCenter: parent.verticalCenter
                            keys: modelData.keys
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            font.pixelSize: Theme.font.small
                            color: Theme.colors.outline
                        }
                    }
                }
            }
        }
    }
}
