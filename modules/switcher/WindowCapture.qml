import QtQuick
import Quickshell.Wayland

// A still picture of one window (Hyprland's toplevel export). Loaded on its
// own so a Quickshell without screencopy only loses the pictures.
ScreencopyView {
    property var toplevel: null

    captureSource: toplevel
    live: false
}
