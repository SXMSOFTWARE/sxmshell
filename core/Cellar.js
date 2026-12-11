.pragma library

// SxMcellar: what the window shows, from what scripts/sxm-cellar.py prints.
// Pure functions, tested in tests/unit.test.js.

// One command's output: progress lines ({"step"}) then the result.
function parseOutput(text) {
    const steps = [];
    let result = null;
    for (const line of String(text || "").split("\n")) {
        const s = line.trim();
        if (!s)
            continue;
        let o;
        try {
            o = JSON.parse(s);
        } catch (e) {
            continue;
        }
        if (o && typeof o === "object" && "step" in o && !("ok" in o) && !("error" in o))
            steps.push(o);
        else
            result = o;
    }
    return { steps: steps, result: result || { error: "No answer from sxm-cellar", detail: "" } };
}

// 1536 -> "1.5 KB"
function bytes(n) {
    n = Number(n) || 0;
    const units = ["B", "KB", "MB", "GB", "TB"];
    let i = 0;
    while (n >= 1024 && i < units.length - 1) {
        n /= 1024;
        i++;
    }
    return (i === 0 || n >= 100 ? Math.round(n) : n.toFixed(1)) + " " + units[i];
}

const TYPES = ["REG_SZ", "REG_EXPAND_SZ", "REG_MULTI_SZ", "REG_DWORD", "REG_QWORD", "REG_BINARY"];

function typeLabel(t) {
    return ({ REG_SZ: "Text", REG_EXPAND_SZ: "Text with %VARIABLES%", REG_MULTI_SZ: "Lines of text",
              REG_DWORD: "Number (32-bit)", REG_QWORD: "Number (64-bit)", REG_BINARY: "Binary" })[t] || t;
}

function isNumber(t) {
    return t === "REG_DWORD" || t === "REG_QWORD";
}

// A value as one line in the list.
function show(type, data) {
    if (data === null || data === undefined)
        return "";
    if (Array.isArray(data))
        return data.join(" · ");
    if (isNumber(type))
        return String(data) + "  (0x" + Number(data).toString(16) + ")";
    return String(data);
}

// A value as the editor shows it.
function editText(type, data) {
    if (data === null || data === undefined)
        return "";
    if (Array.isArray(data))
        return data.join("\n");
    return String(data);
}

// What the user typed -> {data} or {error}.
function parseInput(type, text) {
    text = String(text ?? "");
    if (isNumber(type)) {
        const s = text.trim().toLowerCase();
        let n;
        if (/^0x[0-9a-f]+$/.test(s))
            n = parseInt(s, 16);
        else if (/^[0-9]+$/.test(s))
            n = Number(s);
        else
            return { error: "Write a whole number, or hex like 0x1F" };
        const max = type === "REG_DWORD" ? 4294967295 : Number.MAX_SAFE_INTEGER;
        if (n > max)
            return { error: type === "REG_DWORD" ? "Too big for a 32-bit number" : "Too big" };
        return { data: n };
    }
    if (type === "REG_MULTI_SZ")
        return { data: text.split("\n") };
    if (type === "REG_BINARY") {
        const digits = text.replace(/[\s,]/g, "");
        if (digits.length % 2 || /[^0-9a-fA-F]/.test(digits))
            return { error: "Write pairs of hex digits, like 0a ff 3c" };
        return { data: (digits.match(/../g) || []).join(" ").toLowerCase() };
    }
    return { data: text };
}

// "HKEY_CURRENT_USER\Software\Wine" -> [{name, key}, ...] for the path bar.
function crumbs(key) {
    if (!key)
        return [];
    const parts = key.split("\\");
    const out = [];
    for (let i = 0; i < parts.length; i++)
        out.push({ name: i === 0 ? shortRoot(parts[0]) : parts[i], key: parts.slice(0, i + 1).join("\\") });
    return out;
}

function shortRoot(r) {
    return ({ HKEY_CURRENT_USER: "HKCU", HKEY_LOCAL_MACHINE: "HKLM", HKEY_CLASSES_ROOT: "HKCR", HKEY_USERS: "HKU" })[r] || r;
}

function parent(key) {
    const i = key.lastIndexOf("\\");
    return i < 0 ? "" : key.slice(0, i);
}

function join(key, name) {
    return key ? key + "\\" + name : name;
}

// Programs the list shows, in the backend's order (pinned first); hidden
// ones only when asked for; a search matches name, publisher and file name.
function filterPrograms(list, query, showHidden) {
    const q = String(query || "").trim().toLowerCase();
    return (list || []).filter(p => {
        if (p.hidden && !showHidden)
            return false;
        if (!q)
            return true;
        const file = String(p.exe || "").split("/").pop();
        return [p.name, p.publisher, file].some(s => String(s || "").toLowerCase().indexOf(q) >= 0);
    });
}

// "A=1\nB = two" <-> {A: "1", B: "two"}; lines that aren't NAME=value are
// reported, not dropped silently.
function envFromText(text) {
    const env = {};
    const bad = [];
    for (const raw of String(text || "").split("\n")) {
        const line = raw.trim();
        if (!line || line.startsWith("#"))
            continue;
        const m = /^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$/.exec(line);
        if (m)
            env[m[1]] = m[2];
        else
            bad.push(line);
    }
    return { env: env, bad: bad };
}

function envToText(env) {
    return Object.keys(env || {}).sort().map(k => k + "=" + env[k]).join("\n");
}

const WINVERS = [
    { id: "win11", label: "Windows 11" },
    { id: "win10", label: "Windows 10" },
    { id: "win81", label: "Windows 8.1" },
    { id: "win8", label: "Windows 8" },
    { id: "win7", label: "Windows 7" },
    { id: "winxp", label: "Windows XP" }
];

function winverLabel(id) {
    const w = WINVERS.find(v => v.id === id);
    return w ? w.label : id;
}

const TEMPLATES = [
    { id: "music", icon: "piano", label: "Music production", detail: "FL Studio, plugins and ASIO: Windows 10, PulseAudio, sharp fonts, no crash pop-ups" },
    { id: "general", icon: "apps", label: "General", detail: "Everyday programs: Windows 10 with sharp fonts" },
    { id: "gaming", icon: "sports_esports", label: "Gaming", detail: "DXVK and VKD3D for Direct3D on Vulkan, esync and fsync" },
    { id: "empty", icon: "check_box_outline_blank", label: "Empty", detail: "A plain Windows 10 prefix, nothing added" }
];

// The scale of the screen -> Windows DPI (96 at 100 %).
function dpiForScale(scale) {
    const s = Number(scale) || 1;
    return Math.max(96, Math.min(288, Math.round(96 * s / 24) * 24));
}

// A snapshot diff's counts in a few words of English for I18n.
function diffParts(counts) {
    const c = counts || {};
    const out = [];
    if (c["key-added"])
        out.push({ text: "%1 new keys", n: c["key-added"] });
    if (c.added)
        out.push({ text: "%1 new values", n: c.added });
    if (c.changed)
        out.push({ text: "%1 changed", n: c.changed });
    if (c.removed || c["key-removed"])
        out.push({ text: "%1 removed", n: (c.removed || 0) + (c["key-removed"] || 0) });
    return out;
}

// The colour of a cellar's tile: its own, else one picked from its id so
// the same cellar keeps its colour.
const PALETTE = ["#7c9cff", "#ff8a65", "#4db6ac", "#ba68c8", "#f06292", "#ffd54f", "#81c784", "#4fc3f7"];
function color(cellar) {
    if (cellar && /^#[0-9a-fA-F]{6}$/.test(cellar.color || ""))
        return cellar.color;
    let h = 0;
    const s = String((cellar && cellar.id) || "");
    for (let i = 0; i < s.length; i++)
        h = (h * 31 + s.charCodeAt(i)) >>> 0;
    return PALETTE[h % PALETTE.length];
}

// The FL Studio exe among an installer's new programs, as the backend picks.
function isFl(p) {
    return /(^|\/)fl(64)?\.exe$/i.test(String(p && p.exe || ""));
}

// A label the backend wrote in English ("Before setup.exe", "Installing
// corefonts") -> {text, args} for I18n.t, so the fixed part is translated.
function labelParts(s) {
    s = String(s || "");
    if (s === "Before editing" || s === "Before restoring")
        return { text: s, args: [] };
    let m = /^Before (.+)$/.exec(s);
    if (m)
        return { text: "Before %1", args: [m[1]] };
    m = /^Installing (.+)$/.exec(s);
    if (m)
        return { text: "Installing %1", args: [m[1]] };
    m = /^Waiting for (.+) to close$/.exec(s);
    if (m)
        return { text: "Waiting for %1 to close", args: [m[1]] };
    return { text: s, args: [] };
}

// Why program-keys picked a key, in words.
function whyLabel(why) {
    return ({ vendor: "Its maker's settings", product: "Its own settings", "app path": "Where Windows finds it",
              uninstall: "Its uninstall entry" })[why] || String(why || "");
}
