import QtQuick
import qs.config
import qs.core
import qs.components
import qs.services
import qs.themes
import qs.modules.bar
import "../../../core/Cava.js" as C

// Audio levels in the bar (bar.visualizer: "playing" shows it while
// something plays, "always" all the time). It holds cava only while shown,
// so a quiet desktop runs nothing. Click = play/pause, right click = next.
BarButton {
    id: root

    readonly property bool wanted: C.barVisible(Config.bar.visualizer, Media.playing)
    property bool holding: false

    objectName: "barVisualizer"
    shown: wanted && Cava.available
    tooltip: Media.active ? Media.title + (Media.artist ? "\n" + Media.artist : "") : I18n.t("Nothing playing")

    function hold(on) {
        if (on === holding)
            return;
        holding = on;
        if (on)
            Cava.acquire();
        else
            Cava.release();
    }

    onWantedChanged: hold(wanted)
    Component.onCompleted: hold(wanted)
    Component.onDestruction: hold(false)

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Media.next();
        else
            Media.togglePlaying();
    }

    Spectrum {
        objectName: "barSpectrum"
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(24, Config.bar.visualizerBars * 4)
        height: Math.round(Config.bar.height * 0.45)
        levels: Cava.levels
        count: Config.bar.visualizerBars
        look: Config.bar.visualizerLook
        tint: Theme.colors.onSurfaceVariant
    }
}
