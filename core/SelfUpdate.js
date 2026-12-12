.pragma library

// The shell updating itself from its git checkout (scripts/self-update.sh).
//   check: "remote <url>", "official 0|1", "signed off|all|some|none",
//          "behind N", "ahead N", "dirty 0|1", "branch <name>",
//          "head <sha>", "log <subject>" lines, or "error <text>"
//   apply: "updated <old>..<new>" or "error <text>"

function parse(text) {
    const r = { ok: true, error: "", remote: "", official: false, signed: "off", behind: 0, ahead: 0, dirty: false, branch: "", head: "", log: [], updated: "" };
    for (const line of String(text || "").split("\n")) {
        const sp = line.indexOf(" ");
        const k = sp < 0 ? line : line.slice(0, sp);
        const v = sp < 0 ? "" : line.slice(sp + 1).trim();
        switch (k) {
        case "remote":
            r.remote = v;
            break;
        case "official":
            r.official = v === "1";
            break;
        case "signed":
            if (["off", "all", "some", "none"].indexOf(v) >= 0)
                r.signed = v;
            break;
        case "behind":
            r.behind = Math.max(0, Number(v) || 0);
            break;
        case "ahead":
            r.ahead = Math.max(0, Number(v) || 0);
            break;
        case "dirty":
            r.dirty = v === "1";
            break;
        case "branch":
            r.branch = v;
            break;
        case "head":
            r.head = v.slice(0, 12);
            break;
        case "log":
            if (v !== "" && r.log.length < 20)
                r.log.push(v);
            break;
        case "updated":
            r.updated = v;
            break;
        case "error":
            r.ok = false;
            r.error = v || "error";
            break;
        }
    }
    return r;
}

// What Settings says: "up-to-date" | "available" | "unsigned" |
// "local-changes" | "diverged" | "error". "unsigned": a key list
// (~/.config/sxmshell/allowed_signers) is set and a new commit is not
// signed by one of its keys; it is never installed.
function state(r) {
    if (!r.ok)
        return "error";
    if (r.behind === 0)
        return "up-to-date";
    if (r.signed === "some" || r.signed === "none")
        return "unsigned";
    if (r.ahead > 0)
        return "diverged";
    if (r.dirty)
        return "local-changes";
    return "available";
}

// Whether a check's result is installed without a click: only a clean
// fast-forward (state "available") from the project's own repository, only
// when automatic updates are on. From any other address it waits for a click.
function autoApply(r, auto) {
    return !!auto && r.official && state(r) === "available";
}

// The notification after an update: "OLD..NEW" and the first few changes.
function appliedBody(updated, log, max) {
    const lines = (log || []).slice(0, max || 3).map(l => "· " + l);
    const more = (log || []).length - lines.length;
    if (more > 0)
        lines.push("+" + more);
    return lines.join("\n");
}
