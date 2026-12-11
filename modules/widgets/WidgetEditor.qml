pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.integrations
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services
import qs.themes

// Edit mode for one screen: drag a widget to move it, its corner to
// resize, × twice to remove. Everything snaps to an 8 px grid. Esc or
// Done leaves edit mode.
WlrLayershell {
    id: root

    required property ShellScreen modelData

    screen: modelData
    namespace: "sxmshell-widgets-edit"
    layer: WlrLayer.Top
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    property string armed: ""
    // The side panel with the widgets to add.
    property bool drawerOpen: false
    // A tile being dragged out of the panel.
    property string dragging: ""

    Component.onCompleted: if (Widgets.drawerOnOpen && modelData === (Compositor.focusedScreen ?? Compositor.primaryScreen))
        drawerOpen = true

    function toggleDrawer() {
        drawerOpen = !drawerOpen;
    }

    function defaultSize(widgetId) {
        const size = Widgets.entry(widgetId)?.manifest?.size ?? {};
        return Qt.size(size.defaultWidth || 240, size.defaultHeight || 160);
    }

    // Puts a widget with its top-left corner at (x, y); a drop on the open
    // panel adds nothing. Returns the new instance's id.
    function dropWidget(widgetId, x, y) {
        if (drawerOpen && x + 1 >= drawer.x)
            return "";
        const id = Widgets.add(widgetId, modelData.name);
        if (id === "")
            return "";
        const inst = Widgets.instances.find(i => i.id === id);
        Widgets.place(id, {
            x: x,
            y: y,
            width: inst.width,
            height: inst.height
        }, width, height);
        return id;
    }

    Rectangle {
        anchors.fill: parent
        // Below the blur rule's ignore_alpha (0.3): a darker scrim would make
        // Hyprland blur the whole screen, widgets included.
        color: Theme.alpha(Theme.colors.scrim, 0.2)
        focus: true
        Keys.onEscapePressed: Widgets.editing = false

        // The grid, faintly.
        Canvas {
            anchors.fill: parent
            opacity: 0.06
            onPaint: {
                const ctx = getContext("2d");
                ctx.strokeStyle = Theme.colors.onSurface;
                ctx.lineWidth = 1;
                for (let x = 0; x < width; x += 32) {
                    ctx.beginPath();
                    ctx.moveTo(x + 0.5, 0);
                    ctx.lineTo(x + 0.5, height);
                    ctx.stroke();
                }
                for (let y = 0; y < height; y += 32) {
                    ctx.beginPath();
                    ctx.moveTo(0, y + 0.5);
                    ctx.lineTo(width, y + 0.5);
                    ctx.stroke();
                }
            }
        }
    }

    Repeater {
        model: Widgets.instances.filter(i => (Quickshell.screens.find(s => s.name === i.screen) ?? Compositor.primaryScreen) === root.modelData)

        Rectangle {
            id: box
            required property var modelData
            readonly property var entry: Widgets.entry(modelData.widget)

            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            radius: Theme.shape.extraLarge
            color: "transparent"
            border.width: 2
            border.color: move.drag.active || resize.pressed ? Theme.colors.accent : Theme.alpha(Theme.colors.onSurface, 0.5)

            function commit() {
                Widgets.place(modelData.id, { x: x, y: y, width: width, height: height }, root.width, root.height);
            }

            MouseArea {
                id: move
                anchors.fill: parent
                cursorShape: Qt.SizeAllCursor
                drag.target: box
                drag.threshold: 2
                onReleased: box.commit()
            }

            StyledText {
                anchors.left: parent.left
                anchors.bottom: parent.top
                anchors.bottomMargin: Theme.spacing.xs
                text: (box.entry?.manifest?.name ?? box.modelData.widget) + "  " + Math.round(box.width) + "×" + Math.round(box.height)
                font.family: Theme.font.mono
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurface
            }

            // Remove: twice.
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: -10
                width: 24
                height: 24
                radius: 12
                color: root.armed === box.modelData.id ? Theme.colors.accent : Theme.colors.surfaceContainerHighest
                border.width: 1
                border.color: Theme.alpha(Theme.colors.onSurface, 0.2)
                Icon {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 14
                    color: root.armed === box.modelData.id ? Theme.colors.onAccent : Theme.colors.onSurface
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (root.armed === box.modelData.id)
                            Widgets.remove(box.modelData.id);
                        else
                            root.armed = box.modelData.id;
                    }
                }
            }

            // Resize from the corner.
            Rectangle {
                id: corner
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 14
                height: 14
                radius: 3
                color: Theme.colors.onSurface
                visible: box.entry?.manifest?.size?.resizable ?? true

                MouseArea {
                    id: resize
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.SizeFDiagCursor
                    property point start
                    property size from
                    onPressed: m => {
                        start = mapToItem(root.contentItem, m.x, m.y);
                        from = Qt.size(box.width, box.height);
                    }
                    onPositionChanged: m => {
                        const p = mapToItem(root.contentItem, m.x, m.y);
                        box.width = Math.max(80, from.width + p.x - start.x);
                        box.height = Math.max(80, from.height + p.y - start.y);
                    }
                    onReleased: box.commit()
                }
            }
        }
    }

    // Toolbar
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 96
        width: bar.implicitWidth + 2 * Theme.spacing.md
        height: 44
        radius: height / 2
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

        Row {
            id: bar
            anchors.centerIn: parent
            spacing: Theme.spacing.sm

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.t("Drag to move, the corner to resize")
                font.pixelSize: Theme.font.small
                color: Theme.colors.onSurfaceVariant
                rightPadding: Theme.spacing.sm
            }
            TextPill {
                objectName: "addWidget"
                text: root.drawerOpen ? I18n.t("Hide widgets") : I18n.t("Add widget")
                onClicked: root.toggleDrawer()
            }
            TextPill {
                primary: true
                text: I18n.t("Done")
                onClicked: Widgets.editing = false
            }
        }
    }

    WidgetDrawer {
        id: drawer
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacing.xl
        x: root.drawerOpen ? root.width - width - Theme.spacing.xl : root.width + Theme.spacing.xl
        visible: x < root.width
        Behavior on x {
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.emphasizedDecel
            }
        }
        onCloseRequested: root.drawerOpen = false
        onPicked: id => Widgets.add(id, root.modelData.name)
        onDragStarted: (id, x, y) => {
            const s = root.defaultSize(id);
            ghost.width = s.width;
            ghost.height = s.height;
            root.dragging = id;
            ghost.x = x - s.width / 2;
            ghost.y = y - s.height / 2;
        }
        onDragMoved: (x, y) => {
            ghost.x = x - ghost.width / 2;
            ghost.y = y - ghost.height / 2;
        }
        onDragEnded: {
            root.dropWidget(root.dragging, ghost.x, ghost.y);
            root.dragging = "";
        }
    }

    // Where the dragged widget will land.
    Rectangle {
        id: ghost
        visible: root.dragging !== ""
        radius: Theme.shape.extraLarge
        color: Theme.alpha(Theme.colors.accent, 0.12)
        border.width: 2
        border.color: Theme.colors.accent
        StyledText {
            anchors.centerIn: parent
            text: Widgets.entry(root.dragging)?.manifest?.name ?? ""
            color: Theme.colors.onSurface
        }
    }

    component TextPill: Rectangle {
        id: pill
        property string text
        property bool primary: false
        signal clicked
        implicitWidth: label.implicitWidth + 2 * Theme.spacing.lg
        width: implicitWidth
        height: 32
        radius: 16
        color: primary ? Theme.colors.onSurface : Theme.colors.surfaceContainerHighest
        StyledText {
            id: label
            anchors.centerIn: parent
            text: pill.text
            font.pixelSize: Theme.font.label
            font.weight: Font.Medium
            color: pill.primary ? Theme.colors.surface : Theme.colors.onSurface
        }
        StateLayer {
            tint: pill.primary ? Theme.colors.surface : Theme.colors.onSurface
            onClicked: pill.clicked()
        }
    }
}
