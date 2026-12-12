import QtQuick
import qs.services
import qs.themes

// The visualizer widget at three sizes: with "Bars follow the size" a wider
// widget gets more bars of the same size instead of stretched ones; bars sit
// on whole pixels; quiet bars stay a thin line.
Item {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1300
    readonly property string src: Qt.resolvedUrl("../../../modules/widgets/visualizer/VisualizerWidget.qml")

    x: 40
    y: 140
    width: 1300
    height: 760

    Rectangle {
        anchors.fill: parent
        color: Theme.colors.surface
        radius: 12
    }
    Column {
        x: 20
        y: 20
        spacing: 16
        Row {
            spacing: 16
            Loader { id: small; width: 240; height: 110; source: root.src; onLoaded: item.anchors.fill = small }
            Loader { id: medium; width: 600; height: 110; source: root.src; onLoaded: item.anchors.fill = medium }
        }
        Loader { id: large; width: 1240; height: 260; source: root.src; onLoaded: item.anchors.fill = large }
        Loader { id: fixed; width: 1240; height: 140; source: root.src; onLoaded: { item.anchors.fill = fixed; item.settings = { look: "mirror", fit: false, bars: 16, accent: true }; } }
        Loader { id: dots; width: 1240; height: 140; source: root.src; onLoaded: { item.anchors.fill = dots; item.settings = { look: "dots", fit: true, bars: 32, accent: false }; } }
    }

    function spectrum(w) {
        for (const c of w.item.children)
            if (c.layout !== undefined)
                return c;
        return null;
    }
    property Timer check: Timer {
        interval: 900
        running: true
        onTriggered: {
            const s = root.spectrum(small), m = root.spectrum(medium), l = root.spectrum(large);
            if (!s || !m || !l)
                return console.warn("no spectrum in the widget");
            if (!(s.count < m.count && m.count <= l.count))
                console.warn("bar counts do not follow the size:", s.count, m.count, l.count);
            for (const sp of [s, m, l]) {
                if (sp.barWidth > 12 || sp.barWidth < 4)
                    console.warn("bar width", sp.barWidth, "at", sp.width);
                for (const b of sp.layout)
                    if (b.x !== Math.round(b.x) || b.w !== Math.round(b.w))
                        console.warn("bar off the pixel grid:", JSON.stringify(b));
            }
            const f = root.spectrum(fixed);
            if (f.count !== 16 || f.barWidth > 24)
                console.warn("fixed bars:", f.count, f.barWidth);
            root.checked = true;
        }
    }
    function run() {}
}
