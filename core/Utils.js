.pragma library

// Small shared helpers with no Qt dependency (unit-testable with Node).

// Split one line of `nmcli -t` output. nmcli escapes ':' as '\:' and '\' as '\\'.
function splitTerse(line) {
    var out = [];
    var cur = "";
    for (var i = 0; i < line.length; i++) {
        var c = line[i];
        if (c === "\\" && i + 1 < line.length) {
            cur += line[++i];
        } else if (c === ":") {
            out.push(cur);
            cur = "";
        } else {
            cur += c;
        }
    }
    out.push(cur);
    return out;
}

// Fuzzy match score; 0 = no match, higher = better.
function fuzzyScore(query, text) {
    if (!text)
        return 0;
    var q = String(query).toLowerCase();
    var t = String(text).toLowerCase();
    if (q.length === 0)
        return 1;
    if (t === q)
        return 1000;
    if (t.indexOf(q) === 0)
        return 800 - Math.min(t.length, 200);
    // Word start match ("code" in "Visual Studio Code")
    var words = t.split(/[\s\-_.]+/);
    for (var w = 0; w < words.length; w++) {
        if (words[w].indexOf(q) === 0)
            return 600 - Math.min(t.length, 200);
    }
    var idx = t.indexOf(q);
    if (idx >= 0)
        return 400 - idx;
    // Subsequence match ("ffx" -> "firefox")
    var ti = 0, gaps = 0, last = -1;
    for (var qi = 0; qi < q.length; qi++) {
        var found = t.indexOf(q[qi], ti);
        if (found < 0)
            return 0;
        if (last >= 0)
            gaps += found - last - 1;
        last = found;
        ti = found + 1;
    }
    return Math.max(1, 200 - gaps * 5 - t.length);
}

function formatBytes(kib) {
    var units = ["KiB", "MiB", "GiB", "TiB"];
    var v = kib;
    var u = 0;
    while (v >= 1024 && u < units.length - 1) {
        v /= 1024;
        u++;
    }
    return (v >= 10 || u === 0 ? Math.round(v) : v.toFixed(1)) + " " + units[u];
}

function formatDuration(seconds) {
    seconds = Math.max(0, Math.floor(seconds));
    var d = Math.floor(seconds / 86400);
    var h = Math.floor((seconds % 86400) / 3600);
    var m = Math.floor((seconds % 3600) / 60);
    if (d > 0)
        return d + "d " + h + "h";
    if (h > 0)
        return h + "h " + m + "m";
    return m + "m";
}

function percent(v) {
    return Math.round(Math.max(0, Math.min(1, v)) * 100) + "%";
}

// A notification body for Text.StyledText with every <img> taken out, so a
// message never makes the shell load a picture from the internet (which
// tells the sender you read it, and from where). Repeated until nothing is
// left: removing "<img>" from "<<img>img src=…>" would leave a new tag.
function noImages(html) {
    var s = String(html || "");
    for (var i = 0; i < 20; i++) {
        var t = s.replace(/<\s*img\b[^>]*(>|$)/gi, "");
        if (t === s)
            return s;
        s = t;
    }
    return s.replace(/</g, "&lt;");
}
