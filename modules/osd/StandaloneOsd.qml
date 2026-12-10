import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.integrations
import qs.modules.island.views
import qs.components
import qs.themes

// Volume / brightness levels for layouts without the Cat Island (minimal,
// classic, frame, dock-centric, or the bar moved to the bottom): a pill at
// the bottom centre of the focused screen, over a bottom dock.
WlrLayershell {
    id: root

    readonly property var placement: Compositor.focusedScreen ? LayoutManager.forScreen(Compositor.focusedScreen.name).osdPlacement : LayoutManager.osdPlacement
    readonly property bool showing: placement !== null && Osd.active

    screen: Compositor.focusedScreen
    namespace: "sxmshell-osd"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    visible: placement !== null && (showing || fade.running)
    anchors.bottom: true
    margins.bottom: placement ? placement.margin : 0
    implicitWidth: view.implicitWidth + 2 * Theme.spacing.lg
    implicitHeight: 44
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.colors.popup
        GlassRim {
            radius: parent.radius
        }
        border.width: 1
        border.color: Theme.alpha(Theme.colors.onSurface, 0.08)
        opacity: root.showing ? 1 : 0
        scale: root.showing ? 1 : 0.96

        Behavior on opacity {
            NumberAnimation {
                id: fade
                duration: Theme.anim.fast
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.anim.fast
            }
        }

        OsdView {
            id: view
            anchors.centerIn: parent
        }
    }
}
