.pragma library

// SxMwidgets: manifests, approval and placement. Pure, unit tested.

var PERMISSIONS = ["network", "exec", "filesystem-read", "filesystem-write", "notifications", "media-control"];
var SETTING_TYPES = ["string", "number", "boolean", "color", "enum"];

function parseVersion(v) {
    const m = /^(\d+)\.(\d+)\.(\d+)/.exec(String(v || ""));
    return m ? [Number(m[1]), Number(m[2]), Number(m[3])] : null;
}

function compare(a, b) {
    for (let i = 0; i < 3; i++)
        if (a[i] !== b[i])
            return a[i] < b[i] ? -1 : 1;
    return 0;
}

// Ranges like ">=0.1.0 <0.3.0"; every part must hold. Empty means any.
function satisfies(version, range) {
    const v = parseVersion(version);
    if (!v)
        return false;
    return String(range || "").trim().split(/\s+/).filter(p => p !== "").every(part => {
        const m = /^(>=|<=|>|<|=)?(.+)$/.exec(part);
        const want = parseVersion(m[2]);
        if (!want)
            return false;
        const c = compare(v, want);
        switch (m[1] || "=") {
        case ">=": return c >= 0;
        case "<=": return c <= 0;
        case ">": return c > 0;
        case "<": return c < 0;
        default: return c === 0;
        }
    });
}

function validate(m, shellVersion) {
    const errors = [];
    if (!m || typeof m !== "object")
        return ["manifest is not an object"];
    if (!/^[a-z0-9]+(\.[a-z0-9-]+)+$/.test(m.id || ""))
        errors.push("id must look like org.example.name");
    if (!m.name)
        errors.push("name is missing");
    if (!/^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$/.test(m.version || ""))
        errors.push("version must be x.y.z");
    const entry = String(m.entry || "");
    if (!/\.qml$/.test(entry) || entry.indexOf("..") >= 0 || entry.charAt(0) === "/")
        errors.push("entry must be a .qml file inside the widget folder");
    if (!m.sxmshell)
        errors.push("sxmshell version range is missing");
    else if (!satisfies(shellVersion || "0.1.0", m.sxmshell))
        errors.push("needs SxMshell " + m.sxmshell);
    for (const p of m.permissions || [])
        if (PERMISSIONS.indexOf(p) < 0)
            errors.push("unknown permission: " + p);
    for (const s of m.settings || []) {
        if (SETTING_TYPES.indexOf(s.type) < 0)
            errors.push("setting " + s.key + ": unknown type " + s.type);
        if (!("default" in s))
            errors.push("setting " + s.key + ": no default");
    }
    if (m.style !== undefined && ["card", "glass", "bare"].indexOf(m.style) < 0) // STYLES, declared below
        errors.push("style must be card, glass or bare");
    return errors;
}

// What the user approves: this id, this version, these permissions and,
// for an installed widget, a checksum of its files (scripts/widget-catalog.sh):
// code that changed under the same version number asks again.
function approvalKey(m, hash) {
    return m.id + "@" + m.version + ":" + (m.permissions || []).slice().sort().join(",") + (hash ? "#" + hash : "");
}

function mayRun(m, builtIn, approvals, hash) {
    if (builtIn)
        return true;
    return !!approvals && approvals[m.id] === approvalKey(m, hash);
}

function settingsFor(m, own) {
    const out = {};
    for (const s of m.settings || [])
        out[s.key] = own && s.key in own ? own[s.key] : s.default;
    return out;
}

function overlaps(a, b, gap) {
    return a.x < b.x + b.width + gap && b.x < a.x + a.width + gap && a.y < b.y + b.height + gap && b.y < a.y + a.height + gap;
}

// First free spot for a w x h widget: columns from the right edge, top to
// bottom, clear of the bar (96 px) and the dock, 16 px between widgets.
function freeSpot(taken, w, h, screenW, screenH) {
    const gap = 16, top = 96, bottom = screenH - 96;
    for (let x = screenW - 48 - w; x >= 0; x -= w + gap) {
        let y = top;
        while (y + h <= bottom) {
            const r = { x: x, y: y, width: w, height: h };
            const hit = taken.find(t => overlaps(r, t, gap - 1));
            if (!hit)
                return { x: x, y: y };
            y = hit.y + hit.height + gap;
        }
    }
    return { x: 48, y: top };
}

// Card styles (see chrome() below).
const STYLES = ["card", "glass", "bare"];

function newInstance(m, existing, screen, screenW, screenH) {
    let n = 0;
    for (const i of existing) {
        const k = /^w(\d+)$/.exec(i.id || "");
        if (k)
            n = Math.max(n, Number(k[1]));
    }
    const size = m.size || {};
    const sw = screenW || 1920, sh = screenH || 1080;
    const p = place({ x: 0, y: 0, width: size.defaultWidth || 240, height: size.defaultHeight || 160 }, sw, sh);
    const spot = freeSpot(existing.filter(i => i.screen === screen), p.width, p.height, sw, sh);
    const inst = {
        id: "w" + (n + 1),
        widget: m.id,
        screen: screen,
        x: spot.x,
        y: spot.y,
        width: p.width,
        height: p.height,
        settings: {}
    };
    // A widget can ask for a card style to start with ("style": "bare" for
    // the cat, which needs no card); Customize can change it later.
    if (STYLES.indexOf(m.style) >= 0 && m.style !== "card")
        inst.style = m.style;
    return inst;
}

function nextId(existing) {
    let n = 0;
    for (const i of existing) {
        const k = /^w(\d+)$/.exec(i.id || "");
        if (k)
            n = Math.max(n, Number(k[1]));
    }
    return "w" + (n + 1);
}

// A copy of a desktop widget, a grid step down-right of it (up-left when
// that would leave the screen), with its own settings.
function duplicate(inst, existing, screenW, screenH) {
    const sw = screenW || 1920, sh = screenH || 1080;
    const dx = inst.x + inst.width + 32 <= sw ? 32 : -32;
    const dy = inst.y + inst.height + 32 <= sh ? 32 : -32;
    const copy = JSON.parse(JSON.stringify(inst));
    copy.id = nextId(existing);
    copy.x = Math.max(0, inst.x + dx - (inst.x + dx) % 8);
    copy.y = Math.max(0, inst.y + dy - (inst.y + dy) % 8);
    return copy;
}

// Widgets are stacked in list order (the last one on top).
function restack(list, id, front) {
    const it = list.find(i => i.id === id);
    if (!it)
        return list.slice();
    const rest = list.filter(i => i.id !== id);
    return front ? rest.concat([it]) : [it].concat(rest);
}

function snap(v) {
    return Math.round(v / 8) * 8;
}

// On an 8 px grid, at least 80 px, and inside the screen.
function place(r, screenW, screenH) {
    const width = Math.max(80, Math.min(snap(r.width), screenW));
    const height = Math.max(80, Math.min(snap(r.height), screenH));
    return {
        x: Math.max(0, Math.min(snap(r.x), screenW - width)),
        y: Math.max(0, Math.min(snap(r.y), screenH - height)),
        width: width,
        height: height
    };
}

// Output of the catalog scan: "#dir <path> builtin|user" then the manifest.
// builtinRoot: the folder built-in widgets live in. An entry marked
// "builtin" anywhere else is treated as a third-party one, so nothing that a
// scan printed by mistake can skip the approval.
function parseCatalog(out, shellVersion, builtinRoot) {
    const list = [];
    const parts = String(out || "").split(/^#dir /m).filter(p => p.trim() !== "");
    const root = builtinRoot ? String(builtinRoot).replace(/\/+$/, "") + "/" : "";
    for (const part of parts) {
        const nl = part.indexOf("\n");
        const head = (nl < 0 ? part : part.slice(0, nl)).trim();
        let body = nl < 0 ? "" : part.slice(nl + 1);
        let hash = "";
        const hm = /^#hash ([0-9a-f]{16,128})\n/.exec(body);
        if (hm) {
            hash = hm[1];
            body = body.slice(hm[0].length);
        }
        const sp = head.lastIndexOf(" ");
        const dir = head.slice(0, sp);
        const origin = head.slice(sp + 1);
        const builtIn = origin === "builtin" && (!root || (dir.indexOf(root) === 0 && dir.indexOf("/..") < 0 && dir.slice(root.length).indexOf("/") < 0));
        let manifest = null;
        try {
            manifest = JSON.parse(body);
        } catch (e) {}
        const errors = manifest ? validate(manifest, shellVersion) : ["manifest.json is not valid JSON"];
        // Built-in widgets are scanned first, so a copy cannot take their id.
        if (manifest && manifest.id && list.some(e => e.id === manifest.id))
            errors.push("id " + manifest.id + " is already used by another widget");
        list.push({
            id: manifest && typeof manifest.id === "string" ? manifest.id : "",
            manifest: manifest,
            dir: dir,
            builtIn: builtIn,
            hash: builtIn ? "" : hash,
            errors: errors
        });
    }
    return list;
}

// How an instance's card is drawn: card (solid), glass (see-through,
// blurred by Hyprland where its layerrule is set) or bare (just the
// widget). opacity scales the fill, 0.2 to 1.

function styleOf(inst) {
    const style = STYLES.indexOf(inst && inst.style) >= 0 ? inst.style : "card";
    let opacity = Number(inst && inst.opacity);
    if (!isFinite(opacity) || opacity > 1 || (inst && inst.opacity === undefined))
        opacity = 1;
    return { style: style, opacity: Math.max(0.2, opacity) };
}

function chrome(s) {
    const round = v => Math.round(v * 100) / 100;
    if (s.style === "bare")
        return { fill: 0, border: 0, highlight: 0, blur: false };
    if (s.style === "glass")
        return { fill: round(0.42 * s.opacity), border: 0.1, highlight: 0.16, blur: true };
    return { fill: round(0.86 * s.opacity), border: 0.08, highlight: 0, blur: false };
}

// Lock screen widgets. Only built-in widgets whose manifest says
// "lockScreen": true may show there: nothing third-party ever runs while
// the session is locked, whatever was approved for the desktop.
var LOCK_SLOTS = ["top-left", "top-right", "left", "right", "bottom-left", "bottom-right"];

function lockAllowed(e) {
    return !!e && !!e.builtIn && (!e.errors || e.errors.length === 0) && !!e.manifest && e.manifest.lockScreen === true;
}

function newLockInstance(m, existing, slot) {
    let n = 0;
    for (const i of existing) {
        const k = /^l(\d+)$/.exec(i.id || "");
        if (k)
            n = Math.max(n, Number(k[1]));
    }
    return {
        id: "l" + (n + 1),
        widget: m.id,
        slot: LOCK_SLOTS.indexOf(slot) >= 0 ? slot : "bottom-right",
        style: "glass",
        opacity: 1,
        settings: {}
    };
}

function lockSlots(list) {
    const out = {};
    for (const s of LOCK_SLOTS)
        out[s] = [];
    for (const i of list || [])
        out[LOCK_SLOTS.indexOf(i.slot) >= 0 ? i.slot : "bottom-right"].push(i);
    return out;
}

// A typed-in value for a manifest setting, or undefined when it does not
// fit (the form then keeps the old value).
function coerceSetting(field, value) {
    switch (field.type) {
    case "number": {
        let v = Number(value);
        if (value === "" || !isFinite(v))
            return undefined;
        if (field.min !== undefined)
            v = Math.max(field.min, v);
        if (field.max !== undefined)
            v = Math.min(field.max, v);
        return v;
    }
    case "boolean":
        return value === true || value === 1 || value === "true";
    case "enum":
        return (field.options || []).map(String).indexOf(String(value)) >= 0 ? String(value) : undefined;
    case "color":
        return /^#[0-9a-fA-F]{6}$/.test(String(value)) ? String(value).toLowerCase() : undefined;
    default:
        return String(value);
    }
}

// The settings a form shows. Hidden ones (a note's text) are edited in the
// widget itself on the desktop; on the lock screen it is read-only, so the
// form shows them there.
function formFields(m, lock) {
    return ((m && m.settings) || []).filter(s => lock || !s.hidden);
}

// Output of scripts/widget-install.sh.
function parseInstall(out) {
    const installed = [], errors = [];
    for (const line of String(out || "").split("\n")) {
        if (line.indexOf("#installed ") === 0)
            installed.push(line.slice(11).split(" ")[0]);
        else if (line.indexOf("#error ") === 0)
            errors.push(line.slice(7));
    }
    return { installed: installed, errors: errors };
}

// The repository address typed in Settings, as widget-install.sh takes it
// (https://host/path or owner/repo on GitHub), or "" when it is not one.
function sourceUrl(text) {
    const t = String(text || "").trim();
    if (/^https:\/\/[A-Za-z0-9.-]+\/[^\s]+$/.test(t))
        return t;
    if (/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(t))
        return t;
    return "";
}
