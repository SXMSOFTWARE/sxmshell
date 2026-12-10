pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.integrations
import qs.services
import qs.themes

// Super+Esc. Each action has a letter; restart and shut down want the same
// key (or click) twice within 3 s, so a stray press never ends the session.
//
//   L lock   S sleep   E log out   R restart   P shut down   Esc close
OverlayWindow {
    id: root

    // The action waiting for its second press ("" = none).
    property string armed: ""
    property int current: 0
    // Hover selects only after the pointer moves, so a resting pointer
    // under a tile does not steal the keyboard's choice.
    property point pointerOrigin: Qt.point(-1, -1)
    property bool hoverArmed: false

    readonly property var actions: [
        { id: "lock", key: "L", icon: "lock", label: I18n.t("Lock"), confirm: false },
        { id: "suspend", key: "S", icon: "bedtime", label: I18n.t("Sleep"), confirm: false },
        { id: "logout", key: "E", icon: "logout", label: I18n.t("Log out"), confirm: true },
        { id: "reboot", key: "R", icon: "restart_alt", label: I18n.t("Restart"), confirm: true },
        { id: "poweroff", key: "P", icon: "power_settings_new", label: I18n.t("Shut down"), confirm: true }
    ]

    screen: Compositor.focusedScreen
    namespace: "sxmshell-power"
    open: ShellState.powerOpen
    exclusiveKeyboard: true
    scrimOpacity: 0.55
    onDismissed: ShellState.powerOpen = false

    onOpenChanged: {
        armed = "";
        current = 0;
        hoverArmed = false;
        pointerOrigin = Qt.point(-1, -1);
        if (open)
            keys.forceActiveFocus();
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

    function trigger(id) {
        const a = actions.find(x => x.id === id);
        if (!a)
            return;
        current = actions.indexOf(a);
        if (a.confirm && armed !== id) {
            armed = id;
            disarm.restart();
            return;
        }
        armed = "";
        ShellState.powerOpen = false;
        if (id === "lock")
            Session.lock();
        else if (id === "suspend")
            Session.suspend();
        else if (id === "logout")
            Session.logout();
        else if (id === "reboot")
            Session.reboot();
        else
            Session.poweroff();
    }

    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.armed = ""
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const k = event.key;
            const byKey = root.actions.find(a => Qt["Key_" + a.key] === k);
            if (k === Qt.Key_Escape)
                ShellState.powerOpen = false;
            else if (byKey)
                root.trigger(byKey.id);
            else if (k === Qt.Key_Left || k === Qt.Key_Backtab)
                root.current = (root.current + root.actions.length - 1) % root.actions.length;
            else if (k === Qt.Key_Right || k === Qt.Key_Tab)
                root.current = (root.current + 1) % root.actions.length;
            else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
                root.trigger(root.actions[root.current].id);
            else
                return;
            event.accepted = true;
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: Theme.spacing.xl

        opacity: root.open ? 1 : 0
        scale: root.open ? 1 : 0.97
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

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Profile.login + "@" + (SystemInfo.host || "localhost")
            font.family: Theme.font.mono
            font.pixelSize: Theme.font.label
            color: Theme.colors.onSurfaceVariant
        }

        Row {
            spacing: Theme.spacing.md

            Repeater {
                model: root.actions

                Rectangle {
                    id: tile

                    required property var modelData
                    required property int index
                    readonly property bool selected: root.current === index
                    readonly property bool isArmed: root.armed === modelData.id

                    width: 120
                    height: 120
                    radius: Theme.shape.extraLarge
                    color: isArmed ? Theme.colors.errorContainer : selected ? Theme.colors.surfaceContainerHighest : Theme.colors.popup
                    border.width: 1
                    border.color: Theme.alpha(Theme.colors.onSurface, selected ? 0.12 : 0.08)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.anim.fast
                        }
                    }

                    Keycap {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Theme.spacing.sm
                        keys: [tile.modelData.key]
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.spacing.sm
                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            icon: tile.modelData.icon
                            size: 30
                            color: tile.isArmed ? Theme.colors.onErrorContainer : tile.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                        }
                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.isArmed ? I18n.t("Again") : tile.modelData.label
                            font.pixelSize: Theme.font.label
                            color: tile.isArmed ? Theme.colors.onErrorContainer : tile.selected ? Theme.colors.onSurface : Theme.colors.onSurfaceVariant
                        }
                    }

                    // The selected tile's tick.
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottomMargin: 10
                        width: 16
                        height: 2
                        radius: 1
                        visible: tile.selected && !tile.isArmed
                        color: Theme.colors.accent
                    }

                    StateLayer {
                        onPositionChanged: mouse => {
                            if (root.trackPointer(this, mouse.x, mouse.y))
                                root.current = tile.index;
                        }
                        onClicked: root.trigger(tile.modelData.id)
                    }
                }
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.armed !== "" ? I18n.t("Press %1 again to %2", [root.actions.find(a => a.id === root.armed).key, root.actions.find(a => a.id === root.armed).label.toLowerCase()]) : I18n.t("Esc to cancel")
            font.pixelSize: Theme.font.small
            color: root.armed !== "" ? Theme.colors.onSurface : Theme.colors.outline
        }
    }
}
