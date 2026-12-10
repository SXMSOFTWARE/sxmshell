pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.settings.parts

// Arrange mode's side panel: the widgets you can add, as tiles to drag onto
// the desktop (or click to drop in a free spot), and installing from a
// repository. A third-party widget shows what it asks for and needs two
// clicks to allow before it can be added; nothing of it runs before that.
Rectangle {
    id: root

    objectName: "widgetDrawer"

    // Dragging a tile: the editor shows the ghost and adds on release.
    signal dragStarted(string widgetId, real x, real y)
    signal dragMoved(real x, real y)
    signal dragEnded
    signal picked(string widgetId)
    signal closeRequested

    property string reviewing: ""
    property string armed: ""

    readonly property var builtIns: Widgets.catalog.filter(e => e.builtIn && e.errors.length === 0)
    readonly property var thirdParty: Widgets.catalog.filter(e => !e.builtIn)
    readonly property var permissionText: ({
            "network": I18n.t("Talk to the internet"),
            "exec": I18n.t("Run programs"),
            "filesystem-read": I18n.t("Read your files"),
            "filesystem-write": I18n.t("Change your files"),
            "notifications": I18n.t("Show notifications"),
            "media-control": I18n.t("Control media players")
        })

    width: 320
    radius: Theme.shape.extraLarge
    color: Theme.colors.popup
    border.width: 1
    border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

    GlassRim {
        radius: parent.radius
    }

    // Clicks and wheel inside stay inside.
    MouseArea {
        anchors.fill: parent
        onWheel: w => w.accepted = false
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: body
            width: parent.width
            spacing: Theme.spacing.lg

            Row {
                width: parent.width
                StyledText {
                    width: parent.width - close.width
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("Add widgets")
                    font.pixelSize: Theme.font.title
                    font.weight: Font.Medium
                    color: Theme.colors.onSurface
                }
                IconButton {
                    id: close
                    icon: "close"
                    size: 32
                    tooltip: I18n.t("Close")
                    onClicked: root.closeRequested()
                }
            }

            StyledText {
                width: parent.width
                wrapMode: Text.Wrap
                text: I18n.t("Drag one onto the desktop, or click to put it in a free spot.")
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
            }

            Group {
                objectName: "drawerGroup-defaults"
                title: I18n.t("SxMshell Defaults")
                entries: root.builtIns
            }

            Group {
                objectName: "drawerGroup-installed"
                visible: root.thirdParty.length > 0
                title: I18n.t("Installed")
                entries: root.thirdParty
            }

            // Review of a third-party widget before it may run.
            Rectangle {
                id: review
                readonly property var e: root.thirdParty.find(x => x.dir === root.reviewing) ?? null
                readonly property var m: e?.manifest ?? ({})
                visible: !!e
                width: parent.width
                height: reviewCol.implicitHeight + 2 * Theme.spacing.md
                radius: Theme.shape.medium
                color: Theme.colors.surfaceContainerLow

                Column {
                    id: reviewCol
                    x: Theme.spacing.md
                    y: Theme.spacing.md
                    width: parent.width - 2 * Theme.spacing.md
                    spacing: Theme.spacing.sm

                    StyledText {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: (review.m.name ?? "") + "  ·  " + ((review.m.authors ?? []).join(", ") || "—")
                        font.weight: Font.Medium
                        color: Theme.colors.onSurface
                    }
                    StyledText {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: review.e && review.e.errors.length ? I18n.t("Cannot be used: %1", [review.e.errors.join("; ")]) : (review.m.permissions ?? []).length === 0 ? I18n.t("It asks for no permissions.") : I18n.t("It asks to: %1", [(review.m.permissions ?? []).map(p => root.permissionText[p] ?? p).join(", ")])
                        font.pixelSize: Theme.font.small
                        color: (review.m.permissions ?? []).length ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                    }
                    StyledText {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: I18n.t("It runs inside the shell with its rights, so only allow code you trust.")
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurfaceVariant
                    }
                    Row {
                        spacing: Theme.spacing.sm
                        TextButton {
                            visible: !!review.e && review.e.errors.length === 0 && !Widgets.mayRun(review.e)
                            primary: root.armed === root.reviewing
                            text: root.armed === root.reviewing ? I18n.t("Again to allow") : I18n.t("Allow this version")
                            onClicked: {
                                if (root.armed === root.reviewing) {
                                    Widgets.approve(review.e.id);
                                    root.armed = "";
                                } else {
                                    root.armed = root.reviewing;
                                }
                            }
                        }
                        TextButton {
                            text: I18n.t("Close")
                            onClicked: {
                                root.reviewing = "";
                                root.armed = "";
                            }
                        }
                    }
                }
            }

            // Import from a repository.
            Column {
                width: parent.width
                spacing: Theme.spacing.sm

                StyledText {
                    text: I18n.t("Import")
                    font.pixelSize: Theme.font.label
                    font.weight: Font.Medium
                    color: Theme.colors.onSurfaceVariant
                }
                Row {
                    width: parent.width
                    spacing: Theme.spacing.sm
                    Field {
                        id: source
                        objectName: "drawerSource"
                        width: parent.width - install.width - Theme.spacing.sm
                        mono: true
                        placeholder: "owner/repo"
                        onCommitted: t => Widgets.install(t)
                    }
                    TextButton {
                        id: install
                        primary: true
                        busy: Widgets.installing
                        text: I18n.t("Install")
                        onClicked: Widgets.install(source.value)
                    }
                }
                StyledText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: Widgets.installError !== "" ? Widgets.installError : Widgets.installStatus !== "" ? Widgets.installStatus : I18n.t("A git repository with one widget, or one folder per widget. Nothing in it runs until you allow it.")
                    font.pixelSize: Theme.font.small
                    color: Widgets.installError !== "" ? Theme.colors.accent : Theme.colors.onSurfaceVariant
                }
            }
        }
    }

    component Group: Column {
        id: group
        property string title
        property var entries: []
        width: parent.width
        spacing: Theme.spacing.sm

        StyledText {
            text: group.title
            font.pixelSize: Theme.font.label
            font.weight: Font.Medium
            color: Theme.colors.onSurfaceVariant
        }

        Flow {
            width: parent.width
            spacing: Theme.spacing.sm

            Repeater {
                model: group.entries

                Rectangle {
                    id: tile
                    required property var modelData
                    readonly property var m: modelData.manifest ?? ({})
                    readonly property bool usable: Widgets.mayRun(modelData)
                    objectName: "drawerTile-" + (modelData.id ?? "")
                    width: (group.width - Theme.spacing.sm) / 2
                    height: 76
                    radius: Theme.shape.medium
                    color: Theme.colors.surfaceContainerHigh
                    opacity: usable ? 1 : 0.6
                    border.width: drag.dragging ? 2 : 0
                    border.color: Theme.colors.accent

                    Icon {
                        x: Theme.spacing.md
                        y: Theme.spacing.md
                        icon: tile.m.icon ?? "widgets"
                        size: 20
                        color: Theme.colors.onSurface
                    }
                    StyledText {
                        x: Theme.spacing.md
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.spacing.sm
                        width: parent.width - 2 * Theme.spacing.md
                        elide: Text.ElideRight
                        text: tile.usable ? (tile.m.name ?? tile.modelData.id) : tile.modelData.errors.length ? I18n.t("%1 · cannot be used", [tile.m.name ?? tile.modelData.dir.split("/").pop()]) : I18n.t("%1 · not allowed", [tile.m.name ?? tile.modelData.id])
                        font.pixelSize: Theme.font.small
                        color: Theme.colors.onSurface
                    }

                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: tile.usable ? Qt.OpenHandCursor : Qt.PointingHandCursor
                        property bool dragging: false
                        property bool moved: false
                        property point from
                        onPressed: m => {
                            from = Qt.point(m.x, m.y);
                            moved = false;
                        }
                        onPositionChanged: m => {
                            if (!pressed || !tile.usable)
                                return;
                            const p = mapToItem(null, m.x, m.y);
                            if (!dragging && Math.abs(m.x - from.x) + Math.abs(m.y - from.y) > 6) {
                                dragging = true;
                                moved = true;
                                root.dragStarted(tile.modelData.id, p.x, p.y);
                            }
                            if (dragging)
                                root.dragMoved(p.x, p.y);
                        }
                        onReleased: {
                            if (dragging) {
                                dragging = false;
                                root.dragEnded();
                            }
                        }
                        onClicked: {
                            if (moved)
                                return;
                            if (tile.usable)
                                root.picked(tile.modelData.id);
                            else
                                root.reviewing = root.reviewing === tile.modelData.dir ? "" : tile.modelData.dir;
                        }
                    }
                }
            }
        }
    }
}
