pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.core
import qs.components
import qs.integrations
import qs.modules.bar
import qs.services
import qs.themes

// SxMdock: pinned + running applications.
//
//   left click   focus the app (cycles its windows) or launch it
//   middle click open a new instance
//   right click  pin / unpin
//
// The layer surface is a strip along one screen edge; an input mask limits
// clicks to the visible dock so the rest of the strip stays click-through.
WlrLayershell {
    id: root

    required property ShellScreen modelData
    readonly property var lay: LayoutManager.forScreen(modelData.name)

    readonly property string position: Config.dock.position
    readonly property bool vertical: position === "left" || position === "right"
    readonly property int iconSize: Config.dock.iconSize
    readonly property int pad: Theme.spacing.sm
    readonly property int edgeGap: Config.dock.floating ? Theme.spacing.sm + 2 : 0
    readonly property int bodyThickness: iconSize + pad * 2 + 6
    // Extra room for the hover label next to the icons.
    readonly property int labelRoom: 44
    readonly property bool hovered: hover.hovered
    // Bar sections beside the apps (layouts without a top bar).
    readonly property var leading: root.lay.dockSections("leading")
    readonly property var trailing: root.lay.dockSections("trailing")
    // The SxM cat replaces the plain launcher icon (mascot.placement "dock").
    readonly property bool catLauncher: Config.mascot.enabled && Config.mascot.placement === "dock" && (root.lay.current.shells?.dock?.mascot ?? true)
    readonly property bool revealed: !Config.dock.autoHide || hovered || ShellState.launcherOpen || items.length === 0

    readonly property var items: {
        const result = [];
        const used = [];
        for (const id of Config.dock.pinned) {
            const entry = Apps.find(id);
            if (!entry)
                continue;
            const wins = Compositor.toplevels.filter(t => Apps.find(t.appId) === entry);
            used.push(...wins);
            result.push({ key: entry.id, entry: entry, windows: wins, pinned: true });
        }
        if (Config.dock.showRunning) {
            const groups = {};
            const order = [];
            for (const t of Compositor.toplevels) {
                if (used.indexOf(t) >= 0)
                    continue;
                const k = (t.appId || "unknown").toLowerCase();
                if (!groups[k]) {
                    groups[k] = [];
                    order.push(k);
                }
                groups[k].push(t);
            }
            for (const k of order) {
                const entry = Apps.find(k);
                result.push({ key: entry ? entry.id : k, entry: entry, windows: groups[k], pinned: false, appId: k });
            }
        }
        return result;
    }

    screen: modelData
    namespace: "sxmshell-dock"
    layer: WlrLayer.Top
    color: "transparent"
    exclusiveZone: Config.dock.autoHide ? 0 : bodyThickness + edgeGap
    implicitHeight: vertical ? 0 : bodyThickness + edgeGap + labelRoom
    implicitWidth: vertical ? bodyThickness + edgeGap + 160 : 0

    anchors {
        bottom: root.position === "bottom" || root.vertical
        left: root.position === "left" || !root.vertical
        right: root.position === "right" || !root.vertical
        top: root.vertical
    }

    mask: Region {
        item: root.revealed ? hitArea : trigger
    }

    // Input region while revealed: the dock plus the gap to the screen edge,
    // so moving the pointer to the edge does not hide an auto-hide dock.
    Item {
        id: hitArea
        x: root.vertical ? (root.position === "left" ? 0 : parent.width - width) : body.x
        y: root.vertical ? body.y : parent.height - height
        width: root.vertical ? root.bodyThickness + root.edgeGap : body.width
        height: root.vertical ? body.height : root.bodyThickness + root.edgeGap
    }

    // Thin strip along the edge that reveals an auto-hidden dock.
    Item {
        id: trigger
        width: root.vertical ? 4 : body.width
        height: root.vertical ? body.height : 4
        x: root.vertical ? (root.position === "left" ? 0 : parent.width - 4) : body.x
        y: root.vertical ? body.y : parent.height - 4
    }

    HoverHandler {
        id: hover
    }

    Elevation {
        target: body
        visible: Config.dock.floating
    }

    Rectangle {
        id: body

        readonly property real hiddenOffset: root.revealed ? 0 : root.bodyThickness + root.edgeGap + 8

        width: root.vertical ? root.bodyThickness : grid.implicitWidth + root.pad * 2
        height: root.vertical ? grid.implicitHeight + root.pad * 2 : root.bodyThickness
        radius: Config.dock.floating ? Theme.shape.extraLarge : Theme.shape.large
        color: Theme.colors.panel
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

        x: root.vertical ? (root.position === "left" ? root.edgeGap - hiddenOffset : parent.width - width - root.edgeGap + hiddenOffset) : (parent.width - width) / 2
        y: root.vertical ? (parent.height - height) / 2 : parent.height - height - root.edgeGap + hiddenOffset

        Behavior on x {
            enabled: root.vertical
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on y {
            enabled: !root.vertical
            NumberAnimation {
                duration: Theme.anim.medium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.anim.standard
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }

        Grid {
            id: grid

            anchors.centerIn: parent
            rows: root.vertical ? -1 : 1
            columns: root.vertical ? 1 : -1
            spacing: Config.dock.spacing
            verticalItemAlignment: Grid.AlignVCenter
            horizontalItemAlignment: Grid.AlignHCenter

            // Layouts without a top bar (dockcentric) put bar sections here.
            BarGroup {
                visible: !root.vertical && root.leading.length > 0
                sections: root.vertical ? [] : root.leading
                barWindow: root
                island: false
            }
            Rectangle {
                visible: !root.vertical && root.leading.length > 0
                width: 1
                height: root.iconSize * 0.6
                color: Theme.alpha(Theme.colors.onSurface, 0.10)
            }

            DockMascot {
                visible: Config.dock.launcherButton && root.catLauncher
                size: root.iconSize
                position: root.position
            }

            DockButton {
                visible: Config.dock.launcherButton && !root.catLauncher
                size: root.iconSize
                vertical: root.vertical
                position: root.position
                label: I18n.t("Applications")
                active: ShellState.launcherOpen
                iconName: "apps"
                onClicked: ShellState.toggleLauncher()
            }

            Rectangle {
                visible: Config.dock.launcherButton && root.items.length > 0
                width: root.vertical ? root.iconSize * 0.6 : 1
                height: root.vertical ? 1 : root.iconSize * 0.6
                color: Theme.alpha(Theme.colors.onSurface, 0.10)
            }

            Repeater {
                model: root.items

                DockItem {
                    required property var modelData

                    item: modelData
                    size: root.iconSize
                    vertical: root.vertical
                    position: root.position
                }
            }

            Rectangle {
                visible: !root.vertical && root.trailing.length > 0
                width: 1
                height: root.iconSize * 0.6
                color: Theme.alpha(Theme.colors.onSurface, 0.10)
            }
            BarGroup {
                visible: !root.vertical && root.trailing.length > 0
                sections: root.vertical ? [] : root.trailing
                barWindow: root
                island: false
            }
        }
    }
}
