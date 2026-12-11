import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.integrations
import qs.themes

// Full-screen transparent layer used by popups (launcher, control center).
// Clicking outside the content closes it. The window stays mapped until the
// close animation has finished.
WlrLayershell {
    id: root

    // A window built on demand (SafeModule lazy) sets `want` instead of
    // `open`: it opens just after it is built, so its onOpenChanged
    // handlers and opening animation run as for a window that was there.
    property bool want: false
    property bool _built: false
    property bool open: want && _built
    Component.onCompleted: Qt.callLater(() => root._built = true)
    property bool exclusiveKeyboard: false
    property real scrimOpacity: 0
    readonly property bool shown: open || hideDelay.running
    default property alias content: contentLayer.data

    // The screen it opened on. Popups set `screen: pinnedScreen`, so one that
    // is open stays on its monitor when focus moves to another one.
    property var pinnedScreen: Compositor.focusedScreen

    // How long the window stays mapped after closing: the close animation.
    property int hideAfter: Math.max(Theme.anim.medium, Theme.anim.exit) + 20
    // A right click outside the content reports where it was (a context
    // menu moves there) instead of closing.
    property bool rightClickMoves: false

    // Opened by resting the pointer on something (ShellState.hoverPopup):
    // it stays while the pointer is in one of hoverZones ({x, y, width,
    // height} in the window) and closes a moment after it moves elsewhere.
    // No pointer movement at all keeps it open.
    property string hoverName: ""
    property var hoverZones: []
    // The pointer's own hover events (the preview turns them off and calls
    // hoverAt itself).
    property bool hoverTracking: true
    readonly property bool byHover: hoverName !== "" && open && ShellState.hoverPopup === hoverName

    // Where the pointer was when it opened: nothing is decided until it
    // moves away from there (opening puts this window under a pointer that
    // is still resting on the trigger).
    property point _hoverStart: Qt.point(-1, -1)
    property bool _hoverMoved: false
    onByHoverChanged: {
        _hoverStart = Qt.point(-1, -1);
        _hoverMoved = false;
    }

    function hoverAt(x, y) {
        if (!byHover)
            return;
        if (!_hoverMoved) {
            if (_hoverStart.x < 0) {
                _hoverStart = Qt.point(x, y);
                return;
            }
            if (Math.abs(x - _hoverStart.x) + Math.abs(y - _hoverStart.y) < 6)
                return;
            _hoverMoved = true;
        }
        ShellState.hoverInside(hoverName, hoverZones.some(r => x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height));
    }
    function hoverLeft() {
        if (byHover && _hoverMoved)
            ShellState.hoverInside(hoverName, false);
    }

    signal dismissed
    signal rightClicked(real x, real y)

    // A press outside the content: closes at once (on press, not release),
    // or moves a context menu on a right click.
    function outsidePress(button, x, y) {
        if (button === Qt.RightButton && rightClickMoves)
            rightClicked(x, y);
        else
            dismissed();
    }

    visible: shown
    color: "transparent"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: open ? (exclusiveKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onOpenChanged: {
        if (open)
            pinnedScreen = Compositor.focusedScreen;
        else
            hideDelay.restart();
    }

    Timer {
        id: hideDelay
        interval: root.hideAfter
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.scrim
        opacity: root.open ? root.scrimOpacity : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.anim.medium
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: m => root.outsidePress(m.button, m.x, m.y)
    }

    Item {
        id: contentLayer
        anchors.fill: parent

        HoverHandler {
            enabled: root.byHover && root.hoverTracking
            onPointChanged: if (hovered)
                root.hoverAt(point.position.x, point.position.y)
            onHoveredChanged: if (!hovered)
                root.hoverLeft()
        }
    }
}
