.pragma library

// Arch housekeeping: orphaned packages, the package cache, failed systemd
// units and .pacnew files. The probe prints one "#section" line before
// each part (see services/Maintenance.qml).

function parse(text) {
    const m = { orphans: [], cacheSize: "", cleanable: { count: 0, size: "" }, failed: [], pacnew: [] };
    let section = "";
    for (const raw of String(text || "").split("\n")) {
        const line = raw.trim();
        if (line === "")
            continue;
        if (/^#\w+$/.test(line)) {
            section = line.slice(1);
            continue;
        }
        if (section === "orphans") {
            m.orphans.push(line);
        } else if (section === "cache") {
            m.cacheSize = line.split(/\s+/)[0];
        } else if (section === "cacheclean") {
            const c = /(\d+) candidates? \(disk space saved: ([^)]+)\)/.exec(line);
            if (c)
                m.cleanable = { count: Number(c[1]), size: c[2].trim() };
        } else if (section === "failed" || section === "userfailed") {
            const unit = line.replace(/^[●*]\s*/, "").split(/\s+/)[0];
            if (/\.\w+$/.test(unit))
                m.failed.push({ unit: unit, user: section === "userfailed" });
        } else if (section === "pacnew") {
            if (/\.pac(new|save)$/.test(line))
                m.pacnew.push(line);
        }
    }
    return m;
}

function plural(n, one, many) {
    return n + " " + (n === 1 ? one : many);
}

function summary(m) {
    const parts = [];
    if (m.orphans.length)
        parts.push(plural(m.orphans.length, "orphan", "orphans"));
    if (m.cleanable.count)
        parts.push(m.cleanable.size + " in old packages");
    if (m.failed.length)
        parts.push(plural(m.failed.length, "failed unit", "failed units"));
    if (m.pacnew.length)
        parts.push(m.pacnew.length + " .pacnew");
    return parts.length ? parts.join(" · ") : "nothing to do";
}
