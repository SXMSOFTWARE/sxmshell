pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../core/Weather.js" as W

// Current weather and a short forecast from open-meteo, through curl.
// Only the configured place is sent, and only once one is set.
//
// Each request remembers the place and units it was made for; an answer
// for a place that has since changed is dropped, and a refresh asked for
// while one is running runs once it ends.
Singleton {
    id: root

    property var now: null // W.parseForecast() result
    property string place: ""
    property string error: ""
    property bool loading: false
    readonly property bool configured: Config.weather.enabled && Config.weather.location.trim() !== ""
    readonly property bool ready: configured && now !== null
    property var _coords: null
    property var _query: null // { loc, units }
    property bool _again: false
    property bool _answered: false
    property real fetchedAt: 0

    function _current() {
        return { loc: Config.weather.location.trim(), units: Config.weather.units };
    }
    function _stale() {
        const c = _current();
        return !_query || _query.loc !== c.loc || _query.units !== c.units;
    }

    function refresh() {
        if (!configured)
            return;
        if (loading) {
            _again = true;
            return;
        }
        _query = _current();
        loading = true;
        error = "";
        const c = W.parseCoords(_query.loc);
        if (c) {
            _coords = c;
            place = _query.loc;
            _fetch();
        } else if (_coords && place === _query.loc) {
            _fetch();
        } else {
            _answered = false;
            geo.command = ["curl", "-sf", "--max-time", "10", W.geocodeUrl(_query.loc)];
            geo.running = true;
        }
    }

    function _fetch() {
        _answered = false;
        fetch.command = ["curl", "-sf", "--max-time", "10", W.forecastUrl(_coords.lat, _coords.lon, _query.units)];
        fetch.running = true;
    }

    function _done(err) {
        if (err !== "")
            error = err;
        loading = false;
        if (_again) {
            _again = false;
            Qt.callLater(refresh);
        }
    }

    // A new place forgets the old coordinates; either change refetches.
    readonly property string _key: Config.weather.location.trim() + "|" + Config.weather.units
    on_KeyChanged: {
        if (Config.weather.location.trim() !== place) {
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

    // Stops while the screen is locked or off; when it comes back, a
    // forecast older than the interval is fetched again.
    Timer {
        id: every
        interval: Math.max(10, Config.weather.intervalMinutes) * 60 * 1000
        running: root.configured && !Performance.sleeping
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!root.now || Date.now() - root.fetchedAt >= every.interval - 5000)
            root.refresh()
    }

    Process {
        id: geo
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "")
                    return;
                root._answered = true;
                if (root._stale()) {
                    root._done("");
                    root._again = false;
                    Qt.callLater(root.refresh);
                    return;
                }
                const g = W.parseGeocode(text);
                if (!g)
                    return root._done("place not found");
                root._coords = { lat: g.lat, lon: g.lon };
                root.place = root._query.loc;
                root._fetch();
            }
        }
        // Missing curl or no network: no output; the process just stops.
        onRunningChanged: if (!running)
            Qt.callLater(() => {
                if (!root._answered && !fetch.running)
                    root._done("offline");
            })
    }

    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "")
                    return;
                root._answered = true;
                if (root._stale()) {
                    root._done("");
                    Qt.callLater(root.refresh);
                    return;
                }
                const f = W.parseForecast(text);
                if (f)
                    root.now = f;
                    root.fetchedAt = Date.now();
                root._done(f ? "" : "bad response");
            }
        }
        onRunningChanged: if (!running)
            Qt.callLater(() => {
                if (!root._answered)
                    root._done("offline");
            })
    }
}
