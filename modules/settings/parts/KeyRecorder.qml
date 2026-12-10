import QtQuick
import qs.components
import qs.core
import qs.services
import qs.themes

// Shows a key combination; click, then press the new one. Esc cancels.
// Keys Hyprland already uses run their action instead of reaching here:
// turn the other one off first.
Rectangle {
    id: root

    property string keys: ""
    property bool recording: false
    // Shown with no keys: "Off" for a key that was turned off.
    property string emptyText: I18n.t("Off")
    signal recorded(string keys)

    implicitWidth: Math.max(120, row.implicitWidth + 2 * Theme.spacing.md)
    implicitHeight: 30
    radius: Theme.shape.medium
    color: recording ? Theme.alpha(Theme.colors.accent, 0.12) : Theme.colors.surfaceContainerHighest
    border.width: 1
    border.color: recording ? Theme.colors.accent : Theme.alpha(Theme.colors.onSurface, 0.08)

    function pretty(k) {
        return k === "" ? [] : k.split(" + ").map(p => p === "SUPER" ? "Super" : p === "CTRL" ? "Ctrl" : p === "ALT" ? "Alt" : p === "SHIFT" ? "Shift" : p.length > 1 && p !== "Print" ? p.charAt(0) + p.slice(1).toLowerCase() : p);
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm

        Keycap {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.recording && root.keys !== ""
            keys: root.pretty(root.keys)
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.recording || root.keys === ""
            text: root.recording ? I18n.t("Press keys…") : root.emptyText
            font.pixelSize: Theme.font.label
            color: root.recording ? Theme.colors.accent : root.enabled ? Theme.colors.onSurfaceVariant : Theme.colors.outline
        }
    }

    StateLayer {
        onClicked: {
            root.recording = !root.recording;
            if (root.recording)
                catcher.forceActiveFocus();
        }
    }

    Item {
        id: catcher
        focus: root.recording
        Keys.onPressed: event => {
            if (!root.recording)
                return;
            event.accepted = true;
            if (event.key === Qt.Key_Escape && event.modifiers === Qt.NoModifier) {
                root.recording = false;
                return;
            }
            const k = Shortcuts.fromEvent(event.key, event.modifiers);
            if (k === "")
                return;
            root.recording = false;
            root.recorded(k);
        }
        onActiveFocusChanged: if (!activeFocus)
            root.recording = false
    }
}
