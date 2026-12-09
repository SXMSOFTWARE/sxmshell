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

// SxMlauncher: application search.
//
//   type            search (fuzzy, by name / generic name / keywords)
//   ↑ ↓ / Tab       move / next category      Enter  launch      Esc  close
//   Ctrl+F          toggle favourite          ">cmd" run a shell command
OverlayWindow {
    id: root

    property string query: ""
    // Hover only selects after the pointer really moves, so opening the
    // launcher under a resting pointer doesn't steal the keyboard selection.
    property bool hoverArmed: false
    property point pointerOrigin: Qt.point(-1, -1)
    property string category: "all"
    readonly property string prefix: Config.launcher.commandPrefix
    readonly property bool commandMode: Config.launcher.allowCommands && prefix !== "" && query.startsWith(prefix)
    readonly property var results: commandMode ? [] : Apps.search(query, category)
    readonly property bool grid: Config.launcher.layout === "grid"
    // identity "full": the launcher spreads open like ink from the dock cat.
    readonly property bool inkReveal: Config.identity.intensity === "full" && Config.mascot.moments.inkLauncher && Theme.anim.enabled
    readonly property bool emptyStateCat: Config.identity.intensity !== "off"

    screen: Compositor.focusedScreen
    namespace: "sxmshell-launcher"
    open: ShellState.launcherOpen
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
                easing.type: root.open ? Easing.OutCubic : Easing.InCubic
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
        border.width: 1
        border.color: Theme.alpha(Theme.colors.outlineVariant, 0.6)
        clip: true

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.96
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
                Layout.preferredHeight: 52
                radius: height / 2
                color: Theme.colors.surfaceContainerHigh
                border.width: 2
                border.color: search.activeFocus ? Theme.colors.primary : "transparent"

                Icon {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    icon: root.commandMode ? "terminal" : "search"
                    size: 22
                    color: Theme.colors.primary
                }

                TextInput {
                    id: search

                    anchors.left: searchIcon.right
                    anchors.right: parent.right
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.lg
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.colors.onSurface
                    selectionColor: Theme.colors.primary
                    selectedTextColor: Theme.colors.onPrimary
                    font.family: root.commandMode ? Theme.font.mono : Theme.font.family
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
                        text: Config.launcher.allowCommands ? `Search apps, or ${root.prefix} to run a command` : "Search apps"
                        font.pixelSize: Theme.font.title
                        color: Theme.colors.onSurfaceVariant
                        opacity: 0.8
                    }
                }
            }

            // Category chips
            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                visible: !root.commandMode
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

                            width: chipRow.implicitWidth + 24
                            height: 32
                            radius: Theme.shape.small
                            color: selected ? Theme.colors.secondaryContainer : "transparent"
                            border.width: selected ? 0 : 1
                            border.color: Theme.colors.outlineVariant

                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 6
                                Icon {
                                    icon: chip.selected ? "check" : chip.modelData.icon
                                    size: 16
                                    color: chip.selected ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
                                }
                                StyledText {
                                    text: chip.modelData.name
                                    font.pixelSize: Theme.font.label
                                    font.weight: Font.Medium
                                    color: chip.selected ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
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
                    text: "Recent"
                    font.pixelSize: Theme.font.label
                    font.weight: Font.DemiBold
                    color: Theme.colors.primary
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

                            Image {
                                anchors.centerIn: parent
                                width: 36
                                height: 36
                                sourceSize: Qt.size(72, 72)
                                source: Apps.iconFor(recent.modelData)
                                asynchronous: true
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
                        size: 20
                        color: Theme.colors.primary
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: "Run: " + root.query.substring(root.prefix.length)
                        font.family: Theme.font.mono
                    }
                }
            }

            // Results
            GridView {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.commandMode
                clip: true
                model: root.results
                cellWidth: root.grid ? Math.floor(width / 5) : width
                cellHeight: root.grid ? 108 : 56
                currentIndex: 0
                highlightMoveDuration: Theme.anim.fast
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: false

                highlight: Rectangle {
                    radius: Theme.shape.medium
                    color: Theme.colors.secondaryContainer
                }

                delegate: Item {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property bool current: GridView.isCurrentItem

                    width: list.cellWidth
                    height: list.cellHeight

                    // List layout
                    RowLayout {
                        visible: !root.grid
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.md
                        spacing: Theme.spacing.md

                        Image {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            sourceSize: Qt.size(64, 64)
                            source: Apps.iconFor(entry.modelData)
                            asynchronous: true
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: entry.modelData.name
                                font.weight: Font.Medium
                                color: entry.current ? Theme.colors.onSecondaryContainer : Theme.colors.onSurface
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: entry.modelData.comment || entry.modelData.genericName || ""
                                font.pixelSize: Theme.font.small
                                color: entry.current ? Theme.colors.onSecondaryContainer : Theme.colors.onSurfaceVariant
                            }
                        }
                        Icon {
                            visible: Apps.isFavorite(entry.modelData)
                            icon: "star"
                            filled: true
                            size: 18
                            color: Theme.colors.tertiary
                        }
                    }

                    // Grid layout
                    Column {
                        visible: root.grid
                        anchors.centerIn: parent
                        width: parent.width - 8
                        spacing: Theme.spacing.xs
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 48
                            height: 48
                            sourceSize: Qt.size(96, 96)
                            source: Apps.iconFor(entry.modelData)
                            asynchronous: true
                        }
                        StyledText {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: entry.modelData.name
                            font.pixelSize: Theme.font.label
                            color: entry.current ? Theme.colors.onSecondaryContainer : Theme.colors.onSurface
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
                        size: 56
                        color: Theme.alpha(Theme.colors.onSurfaceVariant, 0.6)
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.category === "favorites" && root.query === "" ? "No favourites yet. Right-click an app or press Ctrl+F." : "No applications found"
                        color: Theme.colors.onSurfaceVariant
                    }
                }
            }

            // Footer hints
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "↑↓ navigate   ⏎ open   Tab category   Ctrl+F favourite   Esc close"
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
                opacity: 0.7
            }
        }
    }
}
