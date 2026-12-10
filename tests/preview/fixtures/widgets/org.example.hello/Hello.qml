import QtQuick
import Quickshell
import qs.components
import qs.themes

// Preview fixture: a third-party widget. It notes on StubDesktop that it
// ran, so a state can prove it did not before it was approved.
Item {
    id: root
    property var settings: ({})
    Component.onCompleted: StubDesktop.ranWidgets = StubDesktop.ranWidgets.concat(["org.example.hello"])
    StyledText {
        anchors.centerIn: parent
        text: root.settings.greeting ?? ""
        font.pixelSize: Theme.font.headline
    }
}
