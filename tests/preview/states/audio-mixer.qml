import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core
import qs.services

// Per-app mixer in the control center's Sound page: Spotify and Firefox
// play, each gets its own slider; muting Firefox mutes only that stream and
// a recording stream (Discord's mic) is not listed.
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1200
    property int finishAt: 1500

    property Component nodeType: Component {
        PwNode {}
    }

    property Timer add: Timer {
        interval: 200
        running: true
        onTriggered: {
            const spotify = root.nodeType.createObject(root, { name: "spotify", isStream: true, isSink: true, properties: { "media.class": "Stream/Output/Audio", "application.name": "Spotify", "media.name": "Nightcall" } });
            const firefox = root.nodeType.createObject(root, { name: "firefox", isStream: true, isSink: true, properties: { "media.class": "Stream/Output/Audio", "application.name": "Firefox", "application.icon-name": "firefox" } });
            const mic = root.nodeType.createObject(root, { name: "Discord", isStream: true, isSink: false, properties: { "media.class": "Stream/Input/Audio", "application.name": "Discord" } });
            spotify.audio.volume = 0.8;
            firefox.audio.volume = 0.35;
            Pipewire.nodes.values = Pipewire.nodes.values.concat([spotify, firefox, mic]);
            ShellState.toggleControlCenter("audio");
        }
    }
    property Timer check: Timer {
        interval: 800
        running: true
        onTriggered: {
            root.checked = true;
            const s = Audio.streams;
            if (s.map(n => Audio.streamName(n)).join(",") !== "Spotify,Firefox")
                return console.warn("streams:", s.map(n => Audio.streamName(n)).join(","));
            Audio.toggleStreamMute(s[1]);
            if (!s[1].audio.muted || s[0].audio.muted || Audio.muted)
                console.warn("mute touched the wrong stream");
            Audio.setStreamVolume(s[0], 2);
            if (s[0].audio.volume !== 1.5)
                console.warn("stream volume not clamped:", s[0].audio.volume);
            Audio.setStreamVolume(s[0], 0.8);
        }
    }

    function run() {
    }
}
