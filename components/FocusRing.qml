import QtQuick
import qs.themes

// The keyboard focus ring: an accent outline just outside the control
// while it has keyboard focus (controls take focus only from Tab, so a
// click never shows it).
//     FocusRing {}   inside a control with activeFocusOnTab: true
Rectangle {
    property Item control: parent
    anchors.fill: parent
    anchors.margins: -3
    radius: (control?.radius ?? 0) + 3
    color: "transparent"
    border.width: 2
    border.color: Theme.colors.accent
    visible: control?.activeFocus ?? false
    z: 100
}
