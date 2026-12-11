pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.core
import qs.themes

// The shell's context menu (see core/Menus.qml): the desktop's right-click
// menu and tray apps' menus. Submenus open in place with a back row.
OverlayWindow {
    id: root

    screen: Menus.screen
    namespace: "sxmshell-menu"
    open: Menus.open
    exclusiveKeyboard: true
    onDismissed: Menus.close()
    // Quick in and out: the window goes as soon as the card has faded.
    hideAfter: Theme.anim.fast + 20
    rightClickMoves: true
    onRightClicked: (x, y) => Menus.moveTo(x, y)

    // 0..1: how far the card has come in. Opening and moving run it up
    // from 0 (moving shows the menu coming in at the new place), closing
    // runs it down.
    property real pop: 0
    onOpenChanged: open ? popIn.restart() : popOut.restart()
    Connections {
        target: Menus
        function onMoved() {
            root.pop = 0;
            popIn.restart();
        }
    }
    NumberAnimation {
        id: popIn
        target: root
        property: "pop"
        to: 1
        duration: Theme.anim.fast
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.anim.enterCurve
    }
    NumberAnimation {
        id: popOut
        target: root
        property: "pop"
        to: 0
        duration: Theme.anim.fast
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.anim.exitCurve
    }

    readonly property var level: Menus.level
    readonly property bool fromApp: !!(level && level.handle)
    // Rows of this level: the shell's items, or the app's entries.
    readonly property var rows: !level ? [] : fromApp ? opener.children.values : (level.items || [])

    QsMenuOpener {
        id: opener
        menu: root.fromApp ? root.level.handle : null
    }

    function label(r) {
        return fromApp ? String(r.text || "").replace(/_(?=[^_])/g, "") : (r.label || "");
    }
    function isSeparator(r) {
        return fromApp ? !!r.isSeparator : !!r.separator;
    }
    function enabled(r) {
        return r.enabled === undefined ? true : !!r.enabled;
    }
    function hasChildren(r) {
        return fromApp ? !!r.hasChildren : !!(r.children && r.children.length);
    }
    function checked(r) {
        if (fromApp)
            return r.buttonType !== undefined && r.buttonType !== 0 ? r.checkState === Qt.Checked : undefined;
        return r.checked;
    }

    function activate(r) {
        if (!r || isSeparator(r) || !enabled(r))
            return;
        if (hasChildren(r)) {
            Menus.push(fromApp ? { handle: r } : { items: r.children });
            return;
        }
        Menus.close();
        if (fromApp)
            r.triggered();
        else if (typeof r.action === "function")
            r.action();
    }

    Item {
        anchors.fill: parent
        focus: root.open
        Keys.onEscapePressed: Menus.stack.length > 1 ? Menus.back() : Menus.close()
        Keys.onLeftPressed: Menus.back()
    }

    Rectangle {
        id: card
        readonly property real maxX: root.width - width - Theme.spacing.sm
        readonly property real maxY: root.height - height - Theme.spacing.sm
        // Opens down and right from the point, or up / left when it would
        // run off the screen (a menu from a bottom bar opens upward).
        x: Math.max(Theme.spacing.sm, Menus.x > maxX ? Math.min(Menus.x - width, maxX) : Menus.x)
        y: Math.max(Theme.spacing.sm, Menus.y > maxY ? Math.min(Menus.y - height, maxY) : Menus.y)
        width: Math.max(200, Math.min(320, column.implicitWidth))
        height: column.implicitHeight + Theme.spacing.xs * 2
        radius: Theme.shape.medium
        color: Theme.alpha(Theme.colors.surfaceContainer, Theme.panelOpacity)
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)

        objectName: "menuCard"
        scale: 0.96 + 0.04 * root.pop
        opacity: root.pop

        // Clicks inside don't reach the window's "click outside" area.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: column
            x: 0
            y: Theme.spacing.xs
            width: card.width

            // Back to the parent menu.
            MenuRow {
                visible: Menus.stack.length > 1
                text: I18n.t("Back")
                icon: "chevron_left"
                onClicked: Menus.back()
            }

            Repeater {
                model: root.rows

                Item {
                    id: entry
                    required property var modelData
                    readonly property bool sep: root.isSeparator(modelData)
                    width: column.width
                    height: sep ? Theme.spacing.sm + 1 : row.height

                    Rectangle {
                        visible: entry.sep
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.spacing.md
                        width: parent.width - Theme.spacing.md * 2
                        height: 1
                        color: Theme.alpha(Theme.colors.onSurface, 0.08)
                    }

                    MenuRow {
                        id: row
                        visible: !entry.sep
                        width: parent.width
                        text: root.label(entry.modelData)
                        icon: root.fromApp ? "" : (entry.modelData.icon || "")
                        image: root.fromApp ? (entry.modelData.icon || "") : ""
                        enabledRow: root.enabled(entry.modelData)
                        submenu: root.hasChildren(entry.modelData)
                        checked: root.checked(entry.modelData)
                        onClicked: root.activate(entry.modelData)
                    }
                }
            }
        }
    }

    component MenuRow: Item {
        id: mrow
        property string text: ""
        property string icon: ""
        property string image: ""
        property bool enabledRow: true
        property bool submenu: false
        property var checked: undefined
        signal clicked

        width: parent ? parent.width : 200
        implicitWidth: Theme.spacing.md * 2 + 24 + label.implicitWidth + 32
        height: 32

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacing.xs
            anchors.rightMargin: Theme.spacing.xs
            radius: Theme.shape.small
            color: Theme.colors.onSurface
            opacity: hover.containsMouse && mrow.enabledRow ? 0.08 : 0
        }

        Icon {
            id: glyph
            visible: mrow.icon !== "" || mrow.checked !== undefined
            x: Theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            icon: mrow.checked !== undefined ? (mrow.checked ? "check" : "") : mrow.icon
            size: 18
            color: Theme.colors.onSurfaceVariant
        }
        IconImage {
            visible: mrow.image !== "" && !glyph.visible
            x: Theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 16
            source: mrow.image
        }

        StyledText {
            id: label
            x: Theme.spacing.md + 26
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - Theme.spacing.md - 20
            elide: Text.ElideRight
            text: mrow.text
            color: mrow.enabledRow ? Theme.colors.onSurface : Theme.colors.outline
        }

        Icon {
            visible: mrow.submenu
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacing.sm
            anchors.verticalCenter: parent.verticalCenter
            icon: "chevron_right"
            size: 18
            color: Theme.colors.onSurfaceVariant
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            enabled: mrow.enabledRow
            onClicked: mrow.clicked()
        }
    }
}
