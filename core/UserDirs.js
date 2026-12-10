.pragma library

// The user's folders from ~/.config/user-dirs.dirs, which carry the
// language's names (Resimler, Videolar…): { PICTURES, VIDEOS, … }. Missing
// ones fall back to the English defaults.
function parse(text, home) {
    const out = { PICTURES: home + "/Pictures", VIDEOS: home + "/Videos" };
    for (const line of String(text || "").split("\n")) {
        const m = /^\s*XDG_([A-Z]+)_DIR\s*=\s*"(.*)"\s*$/.exec(line);
        if (!m)
            continue;
        let v = m[2].replace(/^\$HOME/, home);
        if (v.length > 1)
            v = v.replace(/\/+$/, "");
        out[m[1]] = v;
    }
    return out;
}

// Wallpaper folders for the picker: the one chosen in Settings, then the
// pictures folder's Wallpapers and the pictures folder itself, each once.
function folders(chosen, pictures) {
    const trim = p => p.length > 1 ? p.replace(/\/+$/, "") : p;
    const list = [];
    const pics = trim(String(pictures || ""));
    for (const p of [chosen, pics === "" ? "" : pics + "/Wallpapers", pics]) {
        const t = trim(String(p || ""));
        if (t !== "" && list.indexOf(t) < 0)
            list.push(t);
    }
    return list;
}

// A path under the English default folder (e.g. "~/Videos/Recordings"
// under "~/Videos") moves to the user's own (Videolar/Recordings); any
// other path is only expanded.
function localize(path, english, own, home) {
    const p = String(path || "");
    const expand = s => s === "~" ? home : s.indexOf("~/") === 0 ? home + s.substring(1) : s;
    if (p === english || p.indexOf(english + "/") === 0)
        return own + p.substring(english.length);
    return expand(p);
}
