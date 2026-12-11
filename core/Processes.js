.pragma library

// The process page's data: frames from scripts/sxm-top.py and what an
// attempt to end a process came to.

function clean(e) {
    return {
        pid: Number(e.pid) || 0,
        start: Number(e.start) || 0,
        name: String(e.name || "?"),
        cpu: Math.max(0, Number(e.cpu) || 0),
        rss: Math.max(0, Number(e.rss) || 0),
        own: e.own === true
    };
}

// One JSON line -> { cpu: [...], mem: [...] }, or null for a line that
// isn't a frame.
function parse(line) {
    let f;
    try {
        f = JSON.parse(line);
    } catch (e) {
        return null;
    }
    if (!f || !Array.isArray(f.cpu) || !Array.isArray(f.mem))
        return null;
    return {
        cpu: f.cpu.map(clean).filter(e => e.pid > 0),
        mem: f.mem.map(clean).filter(e => e.pid > 0)
    };
}

// Same process: same pid and the same start time (pids are reused).
function same(a, b) {
    return !!a && !!b && a.pid === b.pid && a.start === b.start;
}

// Is this process still in the latest frame?
function present(frame, p) {
    if (!frame || !p)
        return false;
    return frame.cpu.some(e => same(e, p)) || frame.mem.some(e => same(e, p));
}

// Exit code of `sxm-top.py kill` -> "" when sent, else an English message
// for I18n.t.
function endMessage(code) {
    if (code === 0)
        return "";
    if (code === 2)
        return "That process has already ended";
    if (code === 3)
        return "That process belongs to another user";
    return "Couldn't end that process";
}
