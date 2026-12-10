.pragma library

// Live (moving) wallpapers. Two sources:
//   - videos in a folder, played by mpvpaper
//   - Wallpaper Engine items from Steam's workshop folder (app 431960):
//     video items also go to mpvpaper, scene and web items to
//     linux-wallpaperengine. Application items are Windows programs and
//     are listed but cannot play.

var VIDEO = /\.(mp4|webm|mkv|mov|m4v)$/i;

function isVideo(path) {
    return VIDEO.test(String(path));
}

function basename(p) {
    const s = String(p).replace(/\/+$/, "");
    return s.slice(s.lastIndexOf("/") + 1);
}

function stem(p) {
    const b = basename(p);
    const i = b.lastIndexOf(".");
    return i > 0 ? b.slice(0, i) : b;
}

// A path inside dir, or "" when it would leave it.
function inside(dir, rel) {
    rel = String(rel || "");
    if (rel === "" || rel.charAt(0) === "/" || rel.split("/").indexOf("..") >= 0)
        return "";
    return dir + "/" + rel;
}

function parseProject(text, dir) {
    const id = basename(dir);
    const base = { kind: "we", id: id, title: id, path: dir, preview: "", dir: dir, type: "", supported: false, reason: "" };
    let p;
    try {
        p = JSON.parse(String(text).replace(/^\uFEFF/, ""));
    } catch (e) {
        base.reason = "project.json could not be read";
        return base;
    }
    if (!p || typeof p !== "object") {
        base.reason = "project.json could not be read";
        return base;
    }
    const type = String(p.type || "").toLowerCase();
    const item = Object.assign(base, {
        title: String(p.title || id),
        type: type,
        preview: p.preview ? inside(dir, p.preview) : ""
    });
    if (type === "video") {
        const file = inside(dir, p.file);
        if (!file) {
            item.reason = "file is outside the item folder";
            return item;
        }
        item.kind = "video";
        item.path = file;
        item.supported = true;
        return item;
    }
    if (type === "scene" || type === "web") {
        item.supported = true;
        return item;
    }
    item.reason = type === "application" ? "Windows programs cannot run here" : "unknown type " + (type || "(none)");
    return item;
}

// Output of scripts/live-catalog.sh:
//   #have <program>          a player that is installed
//   #video <path>            a video file
//   #we <dir>                a workshop item, its project.json below
function parseCatalog(out) {
    const have = [];
    const items = [];
    let we = null, buf = [];
    const flush = () => {
        if (we !== null)
            items.push(parseProject(buf.join("\n"), we));
        we = null;
        buf = [];
    };
    for (const line of String(out).split("\n")) {
        if (line.indexOf("#have ") === 0) {
            flush();
            have.push(line.slice(6).trim());
        } else if (line.indexOf("#video ") === 0) {
            flush();
            const path = line.slice(7);
            if (isVideo(path))
                items.push({ kind: "video", id: path, title: stem(path), path: path, preview: "", dir: "", type: "video", supported: true, reason: "" });
        } else if (line.indexOf("#we ") === 0) {
            flush();
            we = line.slice(4);
        } else if (we !== null) {
            buf.push(line);
        }
    }
    flush();
    return { have: have, items: items };
}

function player(item) {
    return item.kind === "video" ? "mpvpaper" : "linux-wallpaperengine";
}

// The command that plays item on output: a name, a list of names, or ""
// (every output; videos only).
// opts: { fps, mute, pauseHidden }
function command(item, output, opts) {
    if (!item || !item.supported)
        return [];
    opts = opts || {};
    if (item.kind === "video") {
        const mpv = (opts.mute !== false ? "no-audio " : "") + "loop-file=inf panscan=1.0 hwdec=auto";
        // mpvpaper: one output name, or * for all of them.
        const out = Array.isArray(output) ? (output.length === 1 ? output[0] : "*") : (output || "*");
        return ["mpvpaper"].concat(opts.pauseHidden !== false ? ["-p"] : []).concat(["-o", mpv, out, item.path]);
    }
    const fps = Math.max(10, Math.min(60, Math.round(Number(opts.fps) || 30)));
    const outputs = Array.isArray(output) ? output : [output || ""];
    let screens = [];
    for (const o of outputs)
        screens = screens.concat(["--screen-root", o, "--bg", item.path]);
    return ["linux-wallpaperengine"].concat(opts.mute !== false ? ["--silent"] : []).concat(["--fps", String(fps)]).concat(opts.pauseHidden === false ? ["--no-fullscreen-pause"] : []).concat(screens);
}
