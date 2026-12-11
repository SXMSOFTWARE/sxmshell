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

// A cache name for a video's thumbnail: two FNV-1a hashes of the path.
function thumbKey(path) {
    const s = String(path);
    let a = 0x811c9dc5, b = 0x01000193 ^ s.length;
    for (let i = 0; i < s.length; i++) {
        const c = s.charCodeAt(i);
        a = Math.imul(a ^ c, 0x01000193) >>> 0;
        b = Math.imul(b ^ c, 0x01000193 + 0x200) >>> 0;
    }
    return ("0000000" + a.toString(16)).slice(-8) + ("0000000" + b.toString(16)).slice(-8);
}

function thumbFor(path, cacheDir) {
    return cacheDir + "/" + thumbKey(path) + ".jpg";
}

// Videos without a preview get .thumb, their cached thumbnail; jobs is
// [src, dest, src, dest, ...] for scripts/live-thumbs.sh. The preview stays
// empty until the script reports the file (applyThumbs).
function withThumbs(items, cacheDir) {
    const jobs = [];
    const out = items.map(it => {
        if (it.kind !== "video" || it.preview)
            return it;
        const t = thumbFor(it.path, cacheDir);
        jobs.push(it.path, t);
        return Object.assign({}, it, { thumb: t });
    });
    return { items: out, jobs: jobs };
}

// out: live-thumbs.sh's output, "#thumb DEST" for each thumbnail there.
// Returns items with those thumbnails as previews (the same list when none).
function applyThumbs(items, out) {
    const ready = {};
    let any = false;
    for (const line of String(out).split("\n"))
        if (line.indexOf("#thumb ") === 0) {
            ready[line.slice(7)] = true;
            any = true;
        }
    if (!any)
        return items;
    return items.map(it => it.thumb && ready[it.thumb] && it.preview !== it.thumb ? Object.assign({}, it, { preview: it.thumb }) : it);
}

function playable(item) {
    return !!(item && item.supported && item.path);
}

// Which players to run: the default item on every screen, unless a screen
// has its own (perScreen: { output: item }). mpvpaper takes one output or
// all of them, so a video shown on some screens runs once per screen;
// linux-wallpaperengine takes several.
// Returns [{ slot, outputs, item }] in screen order.
function plan(screens, def, perScreen) {
    perScreen = perScreen || {};
    const groups = [];
    screens.forEach((name, i) => {
        const own = perScreen[name];
        const item = playable(own) ? own : playable(def) ? def : null;
        if (!item)
            return;
        const key = item.kind + "\n" + item.path;
        let g = groups.find(x => x.key === key);
        if (!g)
            groups.push(g = { key: key, item: item, outputs: [], first: i });
        g.outputs.push(name);
    });
    const jobs = [];
    for (const g of groups) {
        const all = g.outputs.length === screens.length;
        if (all && screens.length > 0)
            jobs.push({ slot: "all", outputs: g.outputs, item: g.item, at: g.first });
        else if (g.item.kind === "video")
            g.outputs.forEach(o => jobs.push({ slot: o, outputs: [o], item: g.item, at: screens.indexOf(o) }));
        else
            jobs.push({ slot: g.outputs.join("+"), outputs: g.outputs, item: g.item, at: g.first });
    }
    jobs.sort((x, y) => x.at - y.at);
    return jobs.map(j => ({ slot: j.slot, outputs: j.outputs, item: j.item }));
}

// Arguments for `live-wallpaper.sh play`: SLOT PLAYER ARGS [:: SLOT ...].
function playArgs(jobs, opts) {
    let args = [];
    jobs.forEach((j, i) => {
        if (i > 0)
            args.push("::");
        args = args.concat([j.slot], command(j.item, j.outputs.length === 1 ? j.outputs[0] : j.outputs, opts));
    });
    return args;
}

// The still picture that stands for an item: for colors, and on battery.
function still(item) {
    return item && item.preview ? String(item.preview) : "";
}

// Stopped (the still picture shows) on battery when asked, and in game mode
// unless turned off, so the graphics card is left to the game.
function paused(onBattery, opts, gaming) {
    const o = opts || {};
    return (!!onBattery && !!o.pauseOnBattery) || (!!gaming && o.pauseInGameMode !== false);
}
