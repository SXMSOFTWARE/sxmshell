pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.core
import "../core/Lyrics.js" as L

// Lyrics for what is playing: a .lrc file next to a local song first, then
// lrclib.net (only artist, title, album and length are sent), cached in
// ~/.cache/sxmshell/lyrics. `line` is the one being sung.
Singleton {
    id: root

    readonly property var player: Media.player
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string title: player?.trackTitle ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property real length: player?.length ?? 0
    readonly property string url: player?.metadata?.["xesam:url"] ?? ""
    readonly property bool wanted: Config.lyrics.enabled && Media.active && title !== ""
    readonly property string key: wanted ? L.cacheKey(artist, title) : ""
    readonly property string cacheDir: Paths.cache + "/lyrics"

    property var lines: []
    property string plain: ""
    property bool instrumental: false
    // idle | loading | found | none
    property string status: "idle"
    property real position: 0
    readonly property int index: L.lineAt(lines, position + 0.25)
    readonly property string line: index >= 0 ? lines[index].text : ""
    readonly property string nextLine: index + 1 < lines.length ? lines[index + 1].text : ""
    readonly property bool synced: lines.length > 0

    onKeyChanged: _load()
    Component.onCompleted: _load()

    function _load() {
        lines = [];
        plain = "";
        instrumental = false;
        position = 0;
        if (key === "") {
            status = "idle";
            return;
        }
        status = "loading";
        fetchDelay.restart();
    }

    // Wait for a skipped-through track to settle before asking.
    Timer {
        id: fetchDelay
        interval: 600
        onTriggered: {
            if (root.key === "")
                return;
            fetcher.running = false;
            fetcher.command = ["sh", "-c", root._script, "sh", root.cacheDir + "/" + root.key + ".json", L.sidecar(root.url), Config.lyrics.online ? L.lrclibUrl(root.artist, root.title, root.album, root.length) : ""];
            fetcher.running = true;
        }
    }

    // $1 cache file, $2 a local .lrc ("" = none), $3 lrclib url ("" = offline).
    // Prints "lrc" + the file, or lrclib's JSON (also from the cache).
    readonly property string _script: "c=$1; s=$2; u=$3; if [ -n \"$s\" ] && [ -r \"$s\" ]; then echo lrc; cat \"$s\"; exit 0; fi; if [ -s \"$c\" ]; then cat \"$c\"; exit 0; fi; [ -n \"$u\" ] || exit 0; mkdir -p \"${c%/*}\"; out=$(curl -fsS --max-time 8 -H 'User-Agent: SxMshell (https://github.com/SXMSOFTWARE/sxmshell)' \"$u\" 2>/dev/null) || { [ $? = 22 ] && echo '{}' > \"$c\"; exit 0; }; printf '%s' \"$out\" > \"$c\"; printf '%s' \"$out\""

    Process {
        id: fetcher
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.startsWith("lrc\n")) {
                    root.lines = L.parseLrc(text.slice(4));
                    root.plain = "";
                } else {
                    const r = L.fromLrclib(text);
                    root.lines = r.lines;
                    root.plain = r.plain;
                    root.instrumental = r.instrumental;
                }
                root.status = root.lines.length > 0 || root.plain !== "" ? "found" : "none";
            }
        }
    }

    // MPRIS position isn't notified while playing: read it a few times a second.
    Timer {
        running: root.synced && (root.player?.isPlaying ?? false)
        interval: 250
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.player?.position ?? 0
    }
}
