pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core
import qs.components
import qs.components.icons
import qs.integrations
import qs.services
import qs.themes
import Quickshell.Io
import "../../core/SettingsSearch.js" as SS
import "../../core/SettingsPages.js" as SP
import "../../core/ConfigReset.js" as RS

// SxMsettings: one window for everything in config.json.
// Changes apply immediately; Config writes them to disk.
OverlayWindow {
    id: root

    readonly property var pages: SP.pages(s => I18n.t(s))
    readonly property alias pageLoader: page
    readonly property alias pageFlick: flick
    readonly property var current: pages.find(p => p.id === ShellState.settingsPage) ?? pages[0]
    readonly property string pageFile: {
        const id = current.id;
        return Qt.resolvedUrl("pages/" + id.charAt(0).toUpperCase() + id.slice(1) + "Page.qml");
    }

    // Search: every row and section title of every page (SettingsSearch.js).
    property string query: ""
    property var searchIndex: []
    readonly property var results: SS.search(searchIndex, query, t => I18n.t(t))
    // The row to show once its page has loaded (picked from the results).
    property string highlight: ""

    function openResult(r) {
        highlight = r.shown;
        query = "";
        search.text = "";
        if (ShellState.settingsPage === r.page)
            locate.restart();
        else
            ShellState.settingsPage = r.page;
        panel.forceActiveFocus();
    }
    function findShown(item, text) {
        if (!item)
            return null;
        if ((item.label === text || item.title === text) && item.visible !== false && item.height > 0)
            return item;
        for (const c of item.children || []) {
            const f = findShown(c, text);
            if (f)
                return f;
        }
        return null;
    }
    Timer {
        id: locate
        interval: 60
        onTriggered: {
            const it = root.findShown(page.item, root.highlight);
            if (!it)
                return;
            const p = it.mapToItem(page, 0, 0);
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, p.y - 24));
            flash.x = page.x + p.x;
            flash.y = p.y;
            flash.width = it.width;
            flash.height = Math.max(36, it.height);
            flashAnim.restart();
        }
    }
    Process {
        id: indexer
        command: ["sh", "-c", "cd \"$1\" && grep -H -E '^[[:space:]]*(label|title): I18n\\.t\\(\"' *.qml", "sh", Paths.shellDir + "/modules/settings/pages"]
        stdout: StdioCollector {
            onStreamFinished: root.searchIndex = SS.parseIndex(text)
        }
    }

    screen: pinnedScreen
    namespace: "sxmshell-settings"
    want: ShellState.settingsOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.3
    onDismissed: ShellState.settingsOpen = false

    onOpenChanged: {
        undoArmed = false;
        resetArmed = false;
        if (open) {
            panel.forceActiveFocus();
            if (searchIndex.length === 0)
                indexer.running = true;
            ConfigBackups.openSession();
        }
    }

    // Undo changes: the settings as they were when the window opened
    // (ConfigBackups). The first press (or Ctrl+Z) arms it, the second
    // puts them back.
    property bool undoArmed: false
    function undo() {
        if (!ConfigBackups.sessionChanged)
            return;
        resetArmed = false;
        if (undoArmed) {
            undoArmed = false;
            ConfigBackups.undoSession();
        } else {
            undoArmed = true;
            disarm.restart();
        }
    }
    Timer {
        id: disarm
        interval: 4000
        onTriggered: {
            root.undoArmed = false;
            root.resetArmed = false;
        }
    }

    // Reset this page: the settings the page shows go back to the shell's
    // defaults (config/defaults.json, ConfigReset.js). Your own things (pinned
    // apps, rules, wallpapers, shortcuts) are never part of it. Shown only when
    // something on the page differs from the defaults; two presses, like Undo,
    // and Undo changes can put the page back afterwards.
    property var defaults: null
    property bool resetArmed: false
    readonly property var resetKeys: defaults ? RS.changed(Config, defaults, current.id) : []
    function resetPage() {
        if (resetKeys.length === 0)
            return;
        undoArmed = false;
        if (resetArmed) {
            resetArmed = false;
            ConfigBackups.backup();
            RS.apply(Config, defaults, current.id);
        } else {
            resetArmed = true;
            disarm.restart();
        }
    }
    onCurrentChanged: resetArmed = false
    FileView {
        path: Paths.shellDir + "/config/defaults.json"
        onLoaded: {
            root.defaults = RS.parse(text());
            if (!root.defaults)
                console.warn("[sxmshell] config/defaults.json is unreadable; Reset page is off");
        }
    }
    Timer {
        running: root.open && ConfigBackups.sessionReady
        interval: 1500
        repeat: true
        onTriggered: ConfigBackups.checkSession()
    }

    Elevation {
        target: panel
    }

    Rectangle {
        id: panel

        anchors.centerIn: parent
        width: Math.min(920, parent.width - 64)
        height: Math.min(640, parent.height - 96)
        radius: Theme.shape.extraLarge
        color: Theme.colors.surface
        border.width: 1
        border.color: Theme.hairline(0.08)
        clip: true
        focus: true
        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.98

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.curve
            }
        }

        Keys.onEscapePressed: ShellState.settingsOpen = false
        Keys.onPressed: event => {
            // Typing a letter starts a search.
            if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && event.text.length === 1 && /\S/.test(event.text)) {
                search.focusInput();
                search.text += event.text;
                event.accepted = true;
                return;
            }
            if (!(event.modifiers & Qt.ControlModifier))
                return;
            if (event.key === Qt.Key_F) {
                search.focusInput();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Z) {
                root.undo();
                event.accepted = true;
                return;
            }
            const i = root.pages.indexOf(root.current);
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_PageDown) {
                ShellState.settingsPage = root.pages[(i + 1) % root.pages.length].id;
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_PageUp) {
                ShellState.settingsPage = root.pages[(i + root.pages.length - 1) % root.pages.length].id;
                event.accepted = true;
            }
        }

        // Swallow clicks so they don't reach the dismiss area behind.
        MouseArea {
            anchors.fill: parent
        }

        RowLayout {
            anchors.fill: parent
            // Inside the border, so the sidebar doesn't paint over it.
            anchors.margins: panel.border.width
            spacing: 0

            // Sidebar. clip doesn't round corners, so the sidebar rounds its
            // own left side to match the panel; the patch squares the right.
            Rectangle {
                id: sidebar

                Layout.fillHeight: true
                Layout.preferredWidth: 220
                radius: panel.radius - panel.border.width
                color: Theme.colors.surfaceContainerLow

                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: sidebar.radius
                    color: sidebar.color
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacing.md
                    spacing: 2

                    RowLayout {
                        Layout.leftMargin: Theme.spacing.sm
                        Layout.bottomMargin: Theme.spacing.md
                        Layout.topMargin: Theme.spacing.xs
                        spacing: Theme.spacing.sm

                        IdentityIcon {
                            cat: "settings"
                            material: "tune"
                            filled: false
                            size: 20
                            color: Theme.colors.onSurface
                        }
                        StyledText {
                            text: I18n.t("Settings")
                            font.pixelSize: Theme.font.title
                            font.weight: Font.Medium
                        }
                    }

                    // Search
                    SearchBox {
                        id: search
                        objectName: "settingsSearch"
                        Layout.fillWidth: true
                        Layout.bottomMargin: Theme.spacing.sm
                        placeholder: I18n.t("Search settings")
                        onTextChanged: root.query = text
                        onKeyPressed: event => {
                            if (event.key === Qt.Key_Escape) {
                                if (text !== "")
                                    text = "";
                                else
                                    ShellState.settingsOpen = false;
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                if (root.results.length > 0)
                                    root.openResult(root.results[0]);
                                event.accepted = true;
                            }
                        }
                    }

                    // The pages, scrolling when the window is short.
                    Flickable {
                        id: navFlick
                        objectName: "settingsNav"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: navColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: navColumn
                            width: navFlick.width
                            spacing: 2

                            Repeater {
                                model: root.pages

                                Rectangle {
                                    id: nav

                                    required property var modelData
                                    readonly property bool active: root.current.id === modelData.id

                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: Theme.shape.medium
                                    color: active ? Theme.colors.surfaceContainerHigh : "transparent"

                                    StateLayer {
                                        radius: nav.radius
                                        onClicked: ShellState.settingsPage = nav.modelData.id
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacing.sm
                                        anchors.rightMargin: Theme.spacing.sm
                                        spacing: Theme.spacing.sm

                                        Icon {
                                            icon: nav.modelData.icon
                                            size: 18
                                            color: nav.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            text: nav.modelData.label
                                            color: nav.active ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                                        }
                                    }

                                    Rectangle {
                                        visible: nav.active
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 2
                                        height: 14
                                        radius: 1
                                        color: Theme.colors.accent
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.leftMargin: Theme.spacing.sm
                        spacing: Theme.spacing.xs
                        Keycap {
                            keys: ["Esc"]
                        }
                        Text {
                            text: I18n.t("close")
                            color: Theme.colors.outline
                            font.family: Theme.font.mono
                            font.pixelSize: Theme.font.small
                        }
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.alpha(Theme.colors.onSurface, 0.06)
                }
            }

            // Content
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: Theme.spacing.xl
                    Layout.bottomMargin: Theme.spacing.md

                    StyledText {
                        Layout.fillWidth: true
                        text: root.current.label
                        font.pixelSize: Theme.font.headline
                        font.weight: Font.Medium
                    }
                    TextButton {
                        objectName: "settingsReset"
                        visible: root.resetKeys.length > 0 && root.query.trim() === ""
                        icon: "restart_alt"
                        primary: root.resetArmed
                        text: root.resetArmed ? I18n.t("Again to reset") : I18n.t("Reset page")
                        Accessible.description: I18n.t("Puts this page's settings back to the defaults")
                        onClicked: root.resetPage()
                    }
                    TextButton {
                        objectName: "settingsUndo"
                        visible: ConfigBackups.sessionChanged
                        icon: "undo"
                        primary: root.undoArmed
                        text: root.undoArmed ? I18n.t("Again to undo") : I18n.t("Undo changes")
                        onClicked: root.undo()
                    }
                    IconButton {
                        icon: "close"
                        onClicked: ShellState.settingsOpen = false
                    }
                }

                // Search results, in place of the page while searching.
                Flickable {
                    objectName: "settingsResults"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.query.trim() !== ""
                    clip: true
                    contentHeight: resultCol.implicitHeight + Theme.spacing.xl
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: resultCol
                        x: Theme.spacing.xl
                        width: parent.width - Theme.spacing.xl * 2
                        spacing: 2

                        StyledText {
                            visible: root.results.length === 0
                            text: I18n.t("Nothing found for “%1”", [root.query.trim()])
                            color: Theme.colors.onSurfaceVariant
                        }
                        Repeater {
                            model: root.results

                            Rectangle {
                                id: hit
                                required property var modelData
                                required property int index
                                width: resultCol.width
                                height: 44
                                radius: Theme.shape.medium
                                color: hitLayer.containsMouse || index === 0 ? Theme.colors.surfaceContainerHigh : "transparent"

                                Icon {
                                    id: hitIcon
                                    anchors.left: parent.left
                                    anchors.leftMargin: Theme.spacing.md
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: root.pages.find(p => p.id === hit.modelData.page)?.icon ?? "tune"
                                    size: 18
                                    color: Theme.colors.onSurfaceVariant
                                }
                                Column {
                                    anchors.left: hitIcon.right
                                    anchors.leftMargin: Theme.spacing.md
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: hit.modelData.shown
                                        color: Theme.colors.onSurface
                                    }
                                    StyledText {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: root.pages.find(p => p.id === hit.modelData.page)?.label ?? ""
                                        font.pixelSize: Theme.font.small
                                        color: Theme.colors.onSurfaceVariant
                                    }
                                }
                                StateLayer {
                                    id: hitLayer
                                    radius: hit.radius
                                    onClicked: root.openResult(hit.modelData)
                                }
                            }
                        }
                    }
                }

                Flickable {
                    id: flick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.query.trim() === ""
                    clip: true
                    contentHeight: page.implicitHeight + Theme.spacing.xl * 2
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: page

                        x: Theme.spacing.xl
                        width: flick.width - Theme.spacing.xl * 2
                        active: root.shown
                        source: root.pageFile
                        onSourceChanged: flick.contentY = 0
                        onLoaded: if (root.highlight !== "")
                            locate.restart()
                    }

                    // The row picked in the search, lit up for a moment.
                    Rectangle {
                        id: flash
                        objectName: "settingsFlash"
                        radius: Theme.shape.large
                        color: Theme.alpha(Theme.colors.accent, 0.18)
                        border.width: 1
                        border.color: Theme.alpha(Theme.colors.accent, 0.5)
                        opacity: 0
                        SequentialAnimation {
                            id: flashAnim
                            NumberAnimation {
                                target: flash
                                property: "opacity"
                                to: 1
                                duration: 120
                            }
                            PauseAnimation {
                                duration: 900
                            }
                            NumberAnimation {
                                target: flash
                                property: "opacity"
                                to: 0
                                duration: 500
                            }
                            ScriptAction {
                                script: root.highlight = ""
                            }
                        }
                    }
                }
            }
        }
    }
}
