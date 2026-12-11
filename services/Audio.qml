pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// PipeWire output / input state. Fully event-driven.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    // Don't depend on Pipewire.ready (not present in every Quickshell version).
    readonly property bool ready: sink !== null && (sink.audio ?? null) !== null

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    // Apps playing sound right now (the per-app mixer in Sound).
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isSink && n.isStream && n.audio)

    readonly property string icon: {
        if (!ready)
            return "volume_off";
        if (muted || volume <= 0.001)
            return "volume_off";
        if (volume < 0.34)
            return "volume_mute";
        if (volume < 0.67)
            return "volume_down";
        return "volume_up";
    }

    function nodeName(node) {
        return node?.description || node?.nickname || node?.name || "Unknown";
    }

    // "Spotify", "Firefox": the app behind a playback stream.
    function streamName(node) {
        const p = node?.properties ?? {};
        return p["application.name"] || nodeName(node);
    }
    function streamIcon(node) {
        const p = node?.properties ?? {};
        return p["application.icon-name"] || (p["application.process.binary"] || streamName(node)).toLowerCase();
    }
    function setStreamVolume(node, v) {
        if (node?.audio) {
            node.audio.muted = false;
            node.audio.volume = Math.max(0, Math.min(1.5, v));
        }
    }
    function toggleStreamMute(node) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }

    function setVolume(v) {
        if (sink?.audio) {
            sink.audio.muted = false;
            sink.audio.volume = Math.max(0, Math.min(1.5, v));
        }
    }
    function changeVolume(delta) {
        setVolume(volume + delta);
    }
    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }
    function setMicVolume(v) {
        if (source?.audio) {
            source.audio.muted = false;
            source.audio.volume = Math.max(0, Math.min(1.5, v));
        }
    }
    function toggleMicMute() {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }
    function setDefaultSink(node) {
        Pipewire.preferredDefaultAudioSink = node;
    }
    function setDefaultSource(node) {
        Pipewire.preferredDefaultAudioSource = node;
    }

    // Binding the default nodes is required to read/write their volume.
    PwObjectTracker {
        objects: [root.sink, root.source]
    }
}
