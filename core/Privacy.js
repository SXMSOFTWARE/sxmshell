.pragma library

// Who is using the microphone, the camera or the screen. Nodes are plain
// summaries of PipeWire nodes: { isStream, isSink, audio, name, props }.

function unique(list) {
    return list.filter((v, i) => v && list.indexOf(v) === i);
}

function appName(n) {
    const p = n.props || {};
    return p["application.name"] || p["application.process.binary"] || n.name || "Unknown";
}

// Audio capture streams, minus level meters (pavucontrol) and monitors
// of an output (visualisers).
function micApps(nodes) {
    return unique(nodes.filter(n => {
        const p = n.props || {};
        return n.isStream && !n.isSink && n.audio && p["media.class"] === "Stream/Input/Audio" && p["stream.monitor"] !== "true" && p["media.name"] !== "Peak detect";
    }).map(appName));
}

// xdg-desktop-portal-hyprland keeps an xdph-streaming node while it shares.
function screenShare(nodes) {
    return nodes.some(n => (n.name || "").indexOf("xdph-streaming") === 0);
}

// Video capture streams through PipeWire (the camera portal, OBS, browsers
// that use PipeWire for the camera). Screen sharing has its own check.
function cameraApps(nodes) {
    return unique(nodes.filter(n => {
        const p = n.props || {};
        return n.isStream && !n.isSink && p["media.class"] === "Stream/Input/Video" && (n.name || "").indexOf("xdph") !== 0;
    }).map(appName));
}

// scripts/camera-users.sh: one process name per line.
function parseCamera(out) {
    return unique(String(out || "").split("\n").map(l => l.trim()));
}

function summary(s) {
    const lines = [];
    if (s.mic.length)
        lines.push("Microphone: " + s.mic.join(", "));
    if (s.camera.length)
        lines.push("Camera: " + s.camera.join(", "));
    if (s.screen)
        lines.push("Screen shared");
    return lines.join("\n");
}
