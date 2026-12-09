pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Weather.js" as W

// Current weather and a short forecast from open-meteo, through curl.
// Only the configured place is sent, and only once one is set.
Singleton {
    id: root

    property var now: null // W.parseForecast() result
    property string place: ""
    property string error: ""
    property bool loading: false
    readonly property bool configured: Config.weather.enabled && Config.weather.location.trim() !== ""
    readonly property bool ready: configured && now !== null
    property var _coords: null

    function refresh() {
        if (!configured || geo.running || fetch.running)
            return;
        const loc = Config.weather.location.trim();
        const c = W.parseCoords(loc);
        loading = true;
        error = "";
        if (c) {
            _coords = c;
            place = loc;
            fetch.running = true;
        } else if (_coords && place === loc) {
            fetch.running = true;
        } else {
            geo.running = true;
        }
    }

    // A new place forgets the old coordinates; either change refetches.
    readonly property string _key: Config.weather.location.trim() + "|" + Config.weather.units
    on_KeyChanged: {
        const loc = Config.weather.location.trim();
        if (loc !== place) {
            _coords = null;
            now = null;
        }
        error = "";
        debounce.restart();
    }

    Timer {
        id: debounce
        interval: 800
        onTriggered: root.refresh()
    }

    Timer {
        interval: Math.max(10, Config.weather.intervalMinutes) * 60 * 1000
        running: root.configured
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: geo
        command: ["curl", "-sf", "--max-time", "10", W.geocodeUrl(Config.weather.location.trim())]
        stdout: StdioCollector {
            onStreamFinished: {
                const g = W.parseGeocode(text);
                if (!g) {
                    root.loading = false;
                    root.error = "place not found";
                    return;
                }
                root._coords = { lat: g.lat, lon: g.lon };
                root.place = Config.weather.location.trim();
                fetch.running = true;
            }
        }
        onExited: code => {
            if (code !== 0) {
                root.loading = false;
                root.error = "offline";
            }
        }
    }

    Process {
        id: fetch
        command: ["curl", "-sf", "--max-time", "10", root._coords ? W.forecastUrl(root._coords.lat, root._coords.lon, Config.weather.units) : ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = W.parseForecast(text);
                if (f)
                    root.now = f;
                else
                    root.error = "bad response";
            }
        }
        onExited: code => {
            root.loading = false;
            if (code !== 0)
                root.error = "offline";
        }
    }
}
