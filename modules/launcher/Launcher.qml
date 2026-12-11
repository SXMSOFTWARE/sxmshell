pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.core
import qs.components
import qs.components.icons
import qs.components.identity
import qs.integrations
import qs.services
import qs.themes
import "../../core/LauncherModes.js" as LM

// SxMlauncher: application search.
//
//   type            search (fuzzy, by name / generic name / keywords)
//   ↑ ↓ / Tab       move / next category      Enter  launch      Esc  close
//   Ctrl+F          toggle favorite          ">cmd" run a shell command
//   =2+2 calculator   :fire emoji   /notes files   ?words web search
OverlayWindow {
    id: root

    property string query: ""
    // Hover only selects after the pointer really moves, so opening the
    // launcher under a resting pointer doesn't steal the keyboard selection.
    property bool hoverArmed: false
    property point pointerOrigin: Qt.point(-1, -1)
    property string category: "all"
    readonly property alias modes: modeResults
    readonly property string prefix: Config.launcher.commandPrefix
    readonly property var lmode: LM.mode(query, { command: Config.launcher.allowCommands ? prefix : "" })
    readonly property bool commandMode: lmode.kind === "command"
    // calculator, emoji, files or web: shown by ModeResults instead of apps.
    readonly property bool otherMode: lmode.kind !== "apps" && lmode.kind !== "command"
    readonly property var results: lmode.kind === "apps" ? Apps.search(query, category) : []
    readonly property bool grid: Config.launcher.layout === "grid"
    // identity "full": the launcher spreads open like ink from the dock cat.
    readonly property bool inkReveal: Config.identity.intensity === "full" && Config.mascot.moments.inkLauncher && Theme.anim.enabled
    readonly property bool emptyStateCat: Config.identity.intensity !== "off"

    screen: pinnedScreen
    namespace: "sxmshell-launcher"
    want: ShellState.launcherOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.25
    onDismissed: ShellState.launcherOpen = false

    onOpenChanged: {
        if (open) {
            query = "";
            category = "all";
            list.currentIndex = 0;
            hoverArmed = false;
            pointerOrigin = Qt.point(-1, -1);
            search.forceActiveFocus();
        }
    }

    function trackPointer(item, x, y) {
        if (hoverArmed)
            return true;
        const p = item.mapToItem(null, x, y);
        if (pointerOrigin.x < 0) {
            pointerOrigin = p;
            return false;
        }
        hoverArmed = Math.abs(p.x - pointerOrigin.x) + Math.abs(p.y - pointerOrigin.y) > 4;
        return hoverArmed;
    }

    function launchCurrent() {
        if (otherMode) {
            modeResults.activate();
            return;
        }
        if (commandMode) {
            Apps.runCommand(query.substring(prefix.length));
            AppState.recordSearch(query);
        } else {
            const app = results[list.currentIndex];
            if (!app)
                return;
            if (query.trim() !== "")
                AppState.recordSearch(query);
            Apps.launch(app);
        }
        ShellState.launcherOpen = false;
    }

    function cycleCategory(delta) {
        const cats = Apps.categories;
        const i = cats.findIndex(c => c.id === category);
        category = cats[(i + delta + cats.length) % cats.length].id;
        list.currentIndex = 0;
    }

    Elevation {
        target: card
    }

    InkReveal {
        id: ink

        x: card.x
        y: card.y
        width: card.width
        height: card.height
        origin: Qt.point(width / 2, height + 120)
        progress: root.open || !root.inkReveal ? 1 : 0

        Behavior on progress {
            enabled: root.inkReveal
            NumberAnimation {
                duration: Theme.duration(root.open ? 560 : 260)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.open ? Theme.anim.emphasizedDecel : Theme.anim.emphasizedAccel
            }
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.14)
        width: Math.min(parent.width - 48, Config.launcher.width)
        height: Math.min(parent.height * 0.72, 620)
        radius: Theme.shape.extraLarge
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.hairline(0.08)
        clip: true

        PopupMotion {
            id: motion
            shown: root.open
            from: "top"
            closedScale: 0.96
        }
        opacity: motion.opacity
        scale: motion.scale
        transform: Translate {
            x: motion.x
            y: motion.y
        }

        layer.enabled: root.inkReveal && ink.progress < 1
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: ink
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.2
        }

        MouseArea {
            anchors.fill: parent
        }

        DripEdge {
            seed: 7
            minIntensity: "full"
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            // Search field
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: Theme.shape.medium
                color: Theme.colors.surfaceContainer
                border.width: 1
                border.color: Theme.hairline(search.activeFocus ? 0.16 : 0.08)

                Icon {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    icon: ({ command: "terminal", calc: "calculate", emoji: "mood", files: "folder_open", web: "travel_explore", timer: "timer", windows: "select_window", settings: "tune" })[root.lmode.kind] || "search"
                    size: 18
                    color: Theme.colors.onSurfaceVariant
                }

                TextInput {
                    id: search

                    anchors.left: searchIcon.right
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.colors.onSurface
                    selectionColor: Theme.alpha(Theme.colors.accent, 0.35)
                    selectedTextColor: Theme.colors.onSurface
                    font.family: root.commandMode || root.lmode.kind === "calc" ? Theme.font.mono : Theme.font.family
                    font.pixelSize: Theme.font.title
                    focus: true
                    clip: true
                    // root.query is the source of truth, so it can also be set
                    // from outside (IPC, previews).
                    text: root.query

                    onTextChanged: {
                        root.query = text;
                        list.currentIndex = 0;
                    }

                    Keys.onPressed: event => {
                        const step = root.grid ? 5 : 1;
                        if (root.otherMode && event.key !== Qt.Key_Escape) {
                            const k = event.key;
                            if (k === Qt.Key_Down)
                                modeResults.move(0, 1);
                            else if (k === Qt.Key_Up)
                                modeResults.move(0, -1);
                            else if (k === Qt.Key_Tab)
                                modeResults.move(1, 0);
                            else if (k === Qt.Key_Backtab)
                                modeResults.move(-1, 0);
                            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                                root.launchCurrent();
                            else
                                return;
                            event.accepted = true;
                            return;
                        }
                        if (event.key === Qt.Key_Escape) {
                            ShellState.launcherOpen = false;
                        } else if (event.key === Qt.Key_Down) {
                            list.currentIndex = Math.min(root.results.length - 1, list.currentIndex + step);
                        } else if (event.key === Qt.Key_Up) {
                            list.currentIndex = Math.max(0, list.currentIndex - step);
                        } else if (root.grid && event.key === Qt.Key_Right && text === "") {
                            list.currentIndex = Math.min(root.results.length - 1, list.currentIndex + 1);
                        } else if (root.grid && event.key === Qt.Key_Left && text === "") {
                            list.currentIndex = Math.max(0, list.currentIndex - 1);
                        } else if (event.key === Qt.Key_Tab) {
                            root.cycleCategory(1);
                        } else if (event.key === Qt.Key_Backtab) {
                            root.cycleCategory(-1);
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.launchCurrent();
                        } else if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) {
                            const app = root.results[list.currentIndex];
                            if (app)
                                Apps.toggleFavorite(app);
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: I18n.t("Search")
                        font.pixelSize: Theme.font.title
                        color: Theme.colors.outline
                    }
                }

                // The prefixes, right-aligned while the field is empty.
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacing.md
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacing.md
                    // Hidden when a long translation would reach the placeholder.
                    visible: search.text === "" && implicitWidth < parent.width - 140

                    Repeater {
                        model: [
                            { key: "=", label: I18n.t("calc") },
                            { key: ":", label: I18n.t("emoji") },
                            { key: "/", label: I18n.t("files") },
                            { key: "?", label: I18n.t("web") },
                            { key: "@", label: I18n.t("windows") },
                            { key: "#", label: I18n.t("settings") }
                        ].concat(Config.launcher.allowCommands && root.prefix !== "" ? [{ key: root.prefix, label: I18n.t("run") }] : [])

                        Row {
                            required property var modelData
                            spacing: Theme.spacing.xs
                            Keycap {
                                anchors.verticalCenter: parent.verticalCenter
                                keys: [parent.modelData.key]
                            }
                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: parent.modelData.label
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.outline
                            }
                        }
                    }
                }
            }

            // Category chips
            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                visible: !root.commandMode && !root.otherMode
                contentWidth: chips.implicitWidth
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Row {
                    id: chips
                    spacing: Theme.spacing.xs

                    Repeater {
                        model: Apps.categories

                        Rectangle {
                            id: chip

                            required property var modelData
                            readonly property bool selected: root.category === modelData.id

                            width: chipRow.implicitWidth + 20
                            height: 28
                            radius: Theme.shape.small
                            color: selected ? Theme.colors.surfaceContainerHighest : "transparent"

                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                StyledText {
                                    text: chip.modelData.name
                                    font.pixelSize: Theme.font.label
                                    color: chip.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                }
                            }

                            StateLayer {
                                onClicked: {
                                    root.category = chip.modelData.id;
                                    list.currentIndex = 0;
                                    search.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
            }

            // Recent apps (only for an empty query on "All")
            Column {
                Layout.fillWidth: true
                spacing: Theme.spacing.xs
                visible: Config.launcher.showRecents && root.query === "" && root.category === "all" && recents.count > 0

                StyledText {
                    text: I18n.t("Recent")
                    font.pixelSize: Theme.font.label
                    color: Theme.colors.outline
                }

                Row {
                    spacing: Theme.spacing.sm
                    Repeater {
                        id: recents
                        model: root.open ? Apps.recents() : []

                        Rectangle {
                            id: recent

                            required property var modelData

                            width: 64
                            height: 64
                            radius: Theme.shape.medium
                            color: Theme.colors.surfaceContainer

                            AppIcon {
                                anchors.centerIn: parent
                                width: 36
                                height: 36
                                source: Apps.iconFor(recent.modelData)
                                name: recent.modelData.name
                            }
                            StateLayer {
                                id: recentLayer
                                onClicked: {
                                    Apps.launch(recent.modelData);
                                    ShellState.launcherOpen = false;
                                }
                            }
                            Tooltip {
                                target: recentLayer
                                text: recent.modelData.name
                            }
                        }
                    }
                }
            }

            // Command mode hint
            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                visible: root.commandMode
                level: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    Icon {
                        icon: "keyboard_return"
                        size: 18
                        color: Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.t("Run: %1", [root.query.substring(root.prefix.length)])
                        font.family: Theme.font.mono
                    }
                }
            }

            ModeResults {
                id: modeResults
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.otherMode
                mode: root.otherMode ? root.lmode : ({ kind: "apps", text: "" })
                onDone: ShellState.launcherOpen = false
            }

            // Results
            GridView {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.commandMode && !root.otherMode
                clip: true
                model: root.results
                cellWidth: root.grid ? Math.floor(width / 5) : width
                cellHeight: root.grid ? 108 : 48
                currentIndex: 0
                highlightMoveDuration: Theme.anim.fast
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: false

                highlight: Rectangle {
                    radius: Theme.shape.medium
                    color: Theme.colors.surfaceContainerHigh
                    border.width: 1
                    border.color: Theme.hairline(0.06)
                }

                delegate: Item {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property bool current: GridView.isCurrentItem

                    Stagger {
                        id: stagger
                        index: entry.index
                        play: root.open
                    }
                    opacity: stagger.opacity
                    transform: Translate {
                        y: stagger.y
                    }

                    width: list.cellWidth
                    height: list.cellHeight

                    // List layout
                    RowLayout {
                        visible: !root.grid
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        spacing: Theme.spacing.md

                        AppIcon {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            source: Apps.iconFor(entry.modelData)
                            name: entry.modelData.name
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: entry.modelData.name
                                color: Theme.colors.onSurface
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: entry.modelData.comment || entry.modelData.genericName || ""
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }
                        Icon {
                            visible: Apps.isFavorite(entry.modelData)
                            icon: "star"
                            size: 16
                            color: Theme.colors.outline
                        }
                    }

                    // Grid layout
                    Column {
                        visible: root.grid
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: Theme.spacing.xs
                        AppIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 48
                            height: 48
                            source: Apps.iconFor(entry.modelData)
                            name: entry.modelData.name
                        }
                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: entry.modelData.name
                            font.pixelSize: Theme.font.label
                            color: Theme.colors.onSurface
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onPositionChanged: mouse => {
                            if (root.trackPointer(this, mouse.x, mouse.y))
                                list.currentIndex = entry.index;
                        }
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                Apps.toggleFavorite(entry.modelData);
                                return;
                            }
                            list.currentIndex = entry.index;
                            root.launchCurrent();
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    spacing: Theme.spacing.md

                    IdentityIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        cat: "no-results"
                        material: "search_off"
                        size: 40
                        color: Theme.colors.outline
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.category === "favorites" && root.query === "" ? I18n.t("No favorites yet · right-click an app or press Ctrl+F") : I18n.t("No matches")
                        color: Theme.colors.onSurfaceVariant
                    }
                }
            }

            // Footer: the keys, as keycaps.
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.spacing.lg

                Repeater {
                    model: {
                        const k = root.lmode.kind;
                        if (k === "calc")
                            return [{ keys: ["Enter"], label: I18n.t("copy the result") }, { keys: ["Esc"], label: I18n.t("close") }];
                        if (k === "emoji")
                            return [{ keys: ["Tab"], label: I18n.t("next") }, { keys: ["↑", "↓"], label: I18n.t("row") }, { keys: ["Enter"], label: I18n.t("copy") }, { keys: ["Esc"], label: I18n.t("close") }];
                        if (k === "files")
                            return [{ keys: ["↑", "↓"], label: I18n.t("move") }, { keys: ["Enter"], label: I18n.t("open") }, { keys: ["Esc"], label: I18n.t("close") }];
                        if (k === "web")
                            return [{ keys: ["Enter"], label: I18n.t("search") }, { keys: ["Esc"], label: I18n.t("close") }];
                        if (k === "command")
                            return [{ keys: ["Enter"], label: I18n.t("run") }, { keys: ["Esc"], label: I18n.t("close") }];
                        return [{ keys: ["↑", "↓"], label: I18n.t("move") }, { keys: ["Enter"], label: I18n.t("open") }, { keys: ["Tab"], label: I18n.t("category") }, { keys: ["Ctrl", "F"], label: I18n.t("favorite") }, { keys: ["Esc"], label: I18n.t("close") }];
                    }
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
