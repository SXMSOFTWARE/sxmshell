.pragma library

// Who is logged in, for the control center, the lock screen and settings.

// The first comma-separated part of the GECOS field.
function realName(passwdLine) {
    const f = (passwdLine || "").split(":");
    if (f.length < 5)
        return "";
    return (f[4].split(",")[0] || "").trim();
}

function displayName(setting, gecos, login) {
    return (setting || "").trim() || (gecos || "").trim() || login || "";
}

const IMAGE = /\.(png|jpe?g|webp|gif|bmp|avif)$/i;

// Lines of "<mtime> <path>" (find -printf '%T@ %p\n') -> image paths, newest first.
function imageFiles(text) {
    const rows = [];
    for (const line of (text || "").split("\n")) {
        const m = /^(\d+(?:\.\d+)?) (.+)$/.exec(line.trim());
        if (!m)
            continue;
        const path = m[2];
        const name = path.split("/").pop();
        if (name.startsWith(".") || !IMAGE.test(name))
            continue;
        rows.push({ t: Number(m[1]), path: path });
    }
    rows.sort((a, b) => b.t - a.t);
    return rows.map(r => r.path);
}

function expandHome(path, home) {
    if (!path)
        return "";
    return path === "~" ? home : path.startsWith("~/") ? home + path.slice(1) : path;
}

function initials(name) {
    const parts = (name || "").trim().split(/\s+/).filter(p => p !== "");
    return parts.slice(0, 2).map(p => p.charAt(0).toLocaleUpperCase("tr")).join("");
}
