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
import "../../core/Profile.js" as P
import "../../core/UserDirs.js" as UD

// Super+W: the wallpaper folder as a grid. Picking sets it at once (swww
// grows it out of the thumbnail); the picker stays open to try another.
//
//   arrows  move    Enter  set    R  random    Tab  pictures / live    Esc  close
//
// The Live tab lists videos and Wallpaper Engine items (LiveWallpaper).
OverlayWindow {
    id: root

    readonly property alias grid: grid
    readonly property alias liveGrid: liveGrid
    // pictures | live
    property string mode: "pictures"
    readonly property var activeGrid: mode === "live" ? liveGrid : grid
    // Where a live item goes: "" every screen, else one screen's name.
    property string liveTarget: ""
    // With wallpaper.perWorkspace: a picked picture goes to the workspace
    // on this screen instead of every workspace.
    property bool forWorkspace: false
    readonly property int workspace: Compositor.activeWorkspaceOn(screen)
    readonly property var liveTargets: [""].concat(LiveWallpaper.outputs.length > 1 ? LiveWallpaper.outputs : [])
    onLiveTargetsChanged: if (liveTargets.indexOf(liveTarget) < 0)
        liveTarget = ""

    screen: pinnedScreen
    namespace: "sxmshell-wallpaper"
    open: ShellState.wallpaperOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.1
    onDismissed: ShellState.wallpaperOpen = false

    onOpenChanged: {
        if (open) {
            grid.reload();
            LiveWallpaper.scan();
            activeGrid.forceActiveFocus();
        }
    }
    onModeChanged: if (open)
        activeGrid.forceActiveFocus()

    function setLive(index) {
        const item = LiveWallpaper.items[index];
        if (!item || !item.supported)
            return;
        liveGrid.currentIndex = index;
        LiveWallpaper.set(item, liveTarget);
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
        height: Math.min(parent.height * 0.62, Theme.spacing.lg * 2 + Theme.spacing.md * 2 + 76 + Math.max(2, Math.ceil(root.activeGrid.count / 4)) * cellHeight)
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
                Choice {
                    options: [{ id: "pictures", label: I18n.t("Pictures") }, { id: "live", label: I18n.t("Live") }]
                    value: root.mode
                    onPicked: id => root.mode = id
                }
                Choice {
                    objectName: "pictureTarget"
                    visible: root.mode === "pictures" && Config.wallpaper.perWorkspace
                    options: [{ id: "all", label: I18n.t("Every workspace") }, { id: "ws", label: I18n.t("Workspace %1", [root.workspace]) }]
                    value: root.forWorkspace ? "ws" : "all"
                    onPicked: id => root.forWorkspace = id === "ws"
                }
                Choice {
                    objectName: "liveTarget"
                    visible: root.mode === "live" && root.liveTargets.length > 1
                    options: root.liveTargets.map(t => ({ id: t, label: t === "" ? I18n.t("Every screen") : t }))
                    value: root.liveTarget
                    onPicked: id => root.liveTarget = id
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.mode === "live" ? Paths.videos.replace(Paths.home, "~") + "  ·  Steam Workshop" : Config.wallpaper.folder + "  ·  " + Paths.pictures.replace(Paths.home, "~")
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                    elide: Text.ElideMiddle
                }
                StyledText {
                    visible: root.mode === "pictures"
                    text: I18n.t("Colors from it")
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.onSurfaceVariant
                }
                Switch {
                    visible: root.mode === "pictures"
                    checked: Config.wallpaper.syncColors
                    onClicked: Config.wallpaper.syncColors = !Config.wallpaper.syncColors
                }
                // SxMshell's own wallpaper (also ends a live one).
                TextButton {
                    objectName: "defaultWallpaper"
                    text: I18n.t("Default")
                    onClicked: Wallpaper.set(Wallpaper.defaultPath)
                }
                TextButton {
                    visible: root.mode === "pictures"
                    text: I18n.t("Random")
                    enabled: grid.count > 1
                    onClicked: root.random()
                }
            }

            ImageGrid {
                id: grid

                visible: root.mode === "pictures"

                Layout.fillWidth: true
                Layout.fillHeight: true
                // The chosen folder, then the pictures folder (by its own
                // name, e.g. Resimler) and its Wallpapers.
                folders: UD.folders(P.expandHome(Config.wallpaper.folder, Paths.home), Paths.pictures)
                columns: 4
                ratio: 0.5625
                limit: 400
                showCurrent: true
                selected: Wallpaper.current
                focus: true
                highlightFollowsCurrentItem: false
                onPicked: path => {
                    const pos = W.transitionPos(pickedPoint.x, pickedPoint.y, root.width, root.height);
                    if (root.forWorkspace && Config.wallpaper.perWorkspace)
                        Wallpaper.setForWorkspace(path, root.screen, pos);
                    else
                        Wallpaper.set(path, pos);
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape)
                        ShellState.wallpaperOpen = false;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                        root.setAt(grid.currentIndex);
                    else if (event.key === Qt.Key_R)
                        root.random();
                    else if (event.key === Qt.Key_Tab)
                        root.mode = "live";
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
                        text: I18n.t("No pictures in %1", [Config.wallpaper.folder + ", " + Paths.pictures.replace(Paths.home, "~")])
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

            LiveGrid {
                id: liveGrid

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.mode === "live"
                onPicked: index => root.setLive(index)

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape)
                        ShellState.wallpaperOpen = false;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                        root.setLive(liveGrid.currentIndex);
                    else if (event.key === Qt.Key_Tab)
                        root.mode = "pictures";
                    else if (event.key === Qt.Key_S && LiveWallpaper.playing)
                        LiveWallpaper.stop(root.liveTarget);
                    else
                        return;
                    event.accepted = true;
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 96
                    visible: liveGrid.empty
                    spacing: Theme.spacing.sm

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: "movie"
                        size: 36
                        color: Theme.colors.outline
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: I18n.t("No live wallpapers yet")
                        color: Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: I18n.t("Put videos in %1, or subscribe to Wallpaper Engine items on Steam (the workshop folder is read directly)", [Paths.videos.replace(Paths.home, "~")])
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
                    readonly property string error: root.mode === "live" ? LiveWallpaper.error : Wallpaper.error
                    text: error !== "" ? error : root.mode === "live" ? (LiveWallpaper.itemOn(root.liveTarget).path !== undefined ? (LiveWallpaper.paused ? I18n.t("Paused on battery: %1", [LiveWallpaper.itemOn(root.liveTarget).title]) : I18n.t("Playing %1", [LiveWallpaper.itemOn(root.liveTarget).title])) : I18n.t("A still picture is showing")) : Wallpaper.busy ? I18n.t("Setting") : Config.wallpaper.syncColors && ThemeImport.status !== "" ? ThemeImport.status : Wallpaper.current.replace(Paths.home, "~")
                    font.family: error === "" && !Wallpaper.busy && root.mode !== "live" ? Theme.font.mono : Theme.font.family
                    font.pixelSize: Theme.font.small
                    color: error !== "" ? Theme.colors.accent : Theme.colors.outline
                    elide: Text.ElideMiddle
                }

                Repeater {
                    model: [
                        { keys: ["←", "→"], label: I18n.t("move") },
                        { keys: ["Enter"], label: I18n.t("set") },
                        root.mode === "live" ? { keys: ["S"], label: I18n.t("stop") } : { keys: ["R"], label: I18n.t("random") },
                        { keys: ["Tab"], label: root.mode === "live" ? I18n.t("pictures") : I18n.t("live") },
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
