import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.integrations
import qs.themes

// Full-screen transparent layer used by popups (launcher, control center).
// Clicking outside the content closes it. The window stays mapped until the
// close animation has finished.
WlrLayershell {
    id: root

    property bool open: false
    property bool exclusiveKeyboard: false
    property real scrimOpacity: 0
    readonly property bool shown: open || hideDelay.running
    default property alias content: contentLayer.data

    // The screen it opened on. Popups set `screen: pinnedScreen`, so one that
    // is open stays on its monitor when focus moves to another one.
    property var pinnedScreen: Compositor.focusedScreen

    // How long the window stays mapped after closing: the close animation.
    property int hideAfter: Theme.anim.medium + 20
    // A right click outside the content reports where it was (a context
    // menu moves there) instead of closing.
    property bool rightClickMoves: false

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
    }
}
