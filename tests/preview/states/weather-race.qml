import QtQuick
import Quickshell
import qs.config
import qs.services

// The place changes while the previous one is still being looked up: the
// shell ends up with the new place's coordinates, not the old ones.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 4200
    property int finishAt: 4300

    property Timer change: Timer {
        interval: 300 // during the 600 ms lookup of the first place
        running: true
        onTriggered: Config.weather.location = "Ankara"
    }
    property Timer check: Timer {
        interval: 4100
        running: true
        onTriggered: {
            root.checked = true;
            if (Weather.place !== "Ankara")
                console.warn("place is", Weather.place);
            if (!Weather._coords || Math.round(Weather._coords.lat) !== 40)
                console.warn("wrong coordinates kept:", JSON.stringify(Weather._coords));
            if (!Weather.ready)
                console.warn("weather not ready", Weather.error);
        }
    }

    function run() {
        Config.weather.location = "Istanbul";
    }
}
