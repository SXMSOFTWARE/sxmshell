pragma Singleton

import QtQuick
import Quickshell

// The one context menu (modules/menu/ContextMenu.qml): the desktop's
// right-click menu and tray apps' menus, in the shell's look.
//
// A level is either { items: [...] } built by the shell, or { handle } — an
// app's menu (a tray item's QsMenuHandle), read live with QsMenuOpener.
// An item: { label, icon, action: function, enabled, checked, separator,
// children: [items] }.
Singleton {
    id: root

    property bool open: false
    property var screen: null
    // Where the menu opens, in the screen's logical pixels.
    property real x: 0
    property real y: 0
    // Levels: the first is the menu, the rest submenus opened from it.
    property var stack: []
    readonly property var level: stack.length > 0 ? stack[stack.length - 1] : null

    function show(screen, x, y, items) {
        _open(screen, x, y, { items: items });
    }

    function showHandle(screen, x, y, handle) {
        if (!handle)
            return;
        _open(screen, x, y, { handle: handle });
    }

    function _open(screen, x, y, level) {
        root.screen = screen;
        root.x = x;
        root.y = y;
        stack = [level];
        open = true;
    }

    // A right click elsewhere while open: the menu moves there, back at its
    // first level.
    signal moved

    function moveTo(x, y) {
        root.x = x;
        root.y = y;
        moved();
        if (stack.length > 1)
            stack = [stack[0]];
    }

    function push(level) {
        stack = stack.concat([level]);
    }

    function back() {
        if (stack.length > 1)
            stack = stack.slice(0, -1);
    }

    function close() {
        open = false;
    }
}
