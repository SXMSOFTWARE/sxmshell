pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core
import qs.integrations
import qs.services
import qs.themes
import "../../core/Clipboard.js" as C

// Clipboard history (Super+V), read from cliphist.
//
//   type          filter ("image" lists pictures)
//   ↑ ↓           move              Enter   copy and close
//   Delete        forget the entry  Ctrl+Shift+Delete twice: clear all
OverlayWindow {
    id: root

    property string query: ""
    readonly property var results: C.filter(Clipboard.all, query)
    // First Ctrl+Shift+Delete arms, the second within 3 s clears.
    property bool wipeArmed: false
    property bool hoverArmed: false
    property point pointerOrigin: Qt.point(-1, -1)

    screen: pinnedScreen
    namespace: "sxmshell-clipboard"
    want: ShellState.clipboardOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.25
    onDismissed: ShellState.clipboardOpen = false

    onOpenChanged: {
        if (open) {
            query = "";
            wipeArmed = false;
            hoverArmed = false;
            pointerOrigin = Qt.point(-1, -1);
            list.currentIndex = 0;
            Clipboard.refresh();
            search.focusInput();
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

    function copyCurrent() {
        const e = results[list.currentIndex];
        if (!e)
            return;
        Clipboard.copy(e);
        ShellState.clipboardOpen = false;
    }

    function pinCurrent() {
        const e = results[list.currentIndex];
        if (e)
            Clipboard.togglePin(e);
    }

    function removeCurrent() {
        const e = results[list.currentIndex];
        if (!e)
            return;
        const i = list.currentIndex;
        Clipboard.remove(e);
        list.currentIndex = Math.min(i, results.length - 1);
    }

    function wipe() {
        if (!wipeArmed) {
            wipeArmed = true;
            wipeTimer.restart();
            return;
        }
        wipeArmed = false;
        Clipboard.wipe();
    }

    Timer {
        id: wipeTimer
        interval: 3000
        onTriggered: root.wipeArmed = false
    }

    Elevation {
        target: card
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.14)
        width: Math.min(parent.width - 48, 600)
        height: Math.min(parent.height * 0.72, 560)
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

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.lg
            spacing: Theme.spacing.md

            SearchBox {
                id: search
                Layout.fillWidth: true
                large: true
                icon: "content_paste_search"
                placeholder: I18n.t("Clipboard")
                focus: true
                text: root.query

                onTextChanged: {
                    root.query = text;
                    list.currentIndex = 0;
                }

                onKeyPressed: event => {
                    const ctrlShift = (event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.ShiftModifier);
                    if (event.key === Qt.Key_Escape) {
                        ShellState.clipboardOpen = false;
                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                        list.currentIndex = Math.min(root.results.length - 1, list.currentIndex + 1);
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                        list.currentIndex = Math.max(0, list.currentIndex - 1);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.copyCurrent();
                    } else if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) {
                        root.pinCurrent();
                    } else if (event.key === Qt.Key_Delete && ctrlShift) {
                        root.wipe();
                    } else if (event.key === Qt.Key_Delete && (search.text === "" || search.cursorPosition === search.text.length)) {
                        root.removeCurrent();
                    } else {
                        return;
                    }
                    event.accepted = true;
                }

                StyledText {
                    id: count
                    visible: Clipboard.all.length > 0
                    text: root.query === "" ? Clipboard.all.length : root.results.length + " / " + Clipboard.all.length
                    font.family: Theme.font.mono
                    font.pixelSize: Theme.font.small
                    color: Theme.colors.outline
                }
            }

            ListView {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.results
                spacing: 2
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
                    readonly property string kind: modelData.image ? "image" : C.kind(modelData.text)
                    readonly property string thumb: Clipboard.thumbs[modelData.id] || ""

                    Stagger {
                        id: stagger
                        index: entry.index
                        play: root.open
                    }
                    opacity: stagger.opacity
                    transform: Translate {
                        y: stagger.y
                    }

                    width: list.width
                    height: modelData.image ? 68 : 40

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.md
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.md

                        // Picture: the decoded thumbnail, or a placeholder.
                        Rectangle {
                            visible: entry.modelData.image
                            Layout.preferredWidth: 96
                            Layout.preferredHeight: 54
                            radius: Theme.shape.small
                            color: Theme.colors.surfaceContainerHighest

                            Icon {
                                anchors.centerIn: parent
                                visible: thumbImage.status !== Image.Ready
                                icon: "image"
                                size: 18
                                color: Theme.colors.outline
                            }
                            RoundedImage {
                                id: thumbImage
                                anchors.fill: parent
                                radius: Theme.shape.small
                                cache: false
                                source: entry.thumb === "" ? "" : "file://" + entry.thumb
                            }
                        }

                        // Text: what kind of text it is.
                        Item {
                            visible: !entry.modelData.image
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20

                            Rectangle {
                                anchors.centerIn: parent
                                visible: entry.kind === "color"
                                width: 14
                                height: 14
                                radius: Theme.shape.extraSmall
                                // The copied value itself, not a theme color.
                                color: entry.kind === "color" ? entry.modelData.text : "transparent"
                                border.width: 1
                                border.color: Theme.hairline(0.16)
                            }
                            Icon {
                                anchors.centerIn: parent
                                visible: entry.kind !== "color"
                                icon: entry.modelData.pinned ? "push_pin" : ({ link: "link", path: "folder", text: "notes" })[entry.kind] || "notes"
                                size: 16
                                color: entry.modelData.pinned ? Theme.colors.accent : Theme.colors.outline
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            StyledText {
                                Layout.fillWidth: true
                                text: entry.modelData.image ? I18n.t("Picture") : (entry.modelData.text === "" ? "(whitespace)" : entry.modelData.text)
                                font.family: entry.modelData.image ? Theme.font.family : Theme.font.mono
                                font.pixelSize: entry.modelData.image ? Theme.font.body : Theme.font.label
                                color: entry.modelData.text === "" && !entry.modelData.image ? Theme.colors.outline : Theme.colors.onSurface
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                            StyledText {
                                visible: entry.modelData.image
                                text: entry.modelData.format + " · " + entry.modelData.width + "×" + entry.modelData.height + " · " + entry.modelData.size
                                font.family: Theme.font.mono
                                font.pixelSize: Theme.font.small
                                color: Theme.colors.outline
                            }
                        }

                        IconButton {
                            objectName: "clipPin"
                            visible: !entry.modelData.image && (entry.modelData.pinned || rowMouse.containsMouse || hovered || forget.hovered)
                            size: Theme.size.controlSm
                            icon: "push_pin"
                            toggled: !!entry.modelData.pinned
                            tooltip: entry.modelData.pinned ? I18n.t("Unpin") : I18n.t("Pin")
                            onClicked: Clipboard.togglePin(entry.modelData)
                        }
                        IconButton {
                            id: forget
                            visible: !entry.modelData.pinned && (rowMouse.containsMouse || hovered)
                            size: Theme.size.controlSm
                            icon: "close"
                            tooltip: I18n.t("Forget")
                            onClicked: {
                                list.currentIndex = entry.index;
                                root.removeCurrent();
                            }
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: mouse => {
                            if (root.trackPointer(this, mouse.x, mouse.y))
                                list.currentIndex = entry.index;
                        }
                        onClicked: {
                            list.currentIndex = entry.index;
                            root.copyCurrent();
                        }
                    }
                }

                // Empty states
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 48
                    visible: list.count === 0 && !Clipboard.loading
                    spacing: Theme.spacing.sm

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: !Clipboard.available ? "content_paste_off" : Clipboard.entries.length === 0 ? "content_paste" : "search_off"
                        size: 36
                        color: Theme.colors.outline
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: !Clipboard.available ? "cliphist is not installed" : Clipboard.entries.length === 0 ? I18n.t("Nothing copied yet") : I18n.t("No matches")
                        color: Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: Clipboard.entries.length === 0
                        text: !Clipboard.available ? "sudo pacman -S cliphist wl-clipboard" : I18n.t("History comes from wl-paste --watch cliphist store")
                        font.family: Theme.font.mono
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.outline
                        wrapMode: Text.Wrap
                    }
                }
            }

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.spacing.lg

                Repeater {
                    model: [
                        { keys: ["↑", "↓"], label: I18n.t("move") },
                        { keys: ["Enter"], label: I18n.t("copy") },
                        { keys: ["Ctrl", "P"], label: I18n.t("pin") },
                        { keys: ["Del"], label: I18n.t("forget") },
                        { keys: ["Ctrl", "Shift", "Del"], label: root.wipeArmed ? I18n.t("again to clear all") : I18n.t("clear all") },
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
                            color: root.wipeArmed && modelData.keys.length === 3 ? Theme.colors.accent : Theme.colors.outline
                        }
                    }
                }
            }
        }
    }
}
