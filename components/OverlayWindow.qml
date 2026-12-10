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

    signal dismissed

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
        interval: Theme.anim.medium + 20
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
        onClicked: root.dismissed()
    }

    Item {
        id: contentLayer
        anchors.fill: parent
    }
}
