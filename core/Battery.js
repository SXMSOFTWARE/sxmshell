.pragma library

// Low battery: a warning at `warn` percent, the action at `critical`.

function level(percent, charging, warn, critical) {
    if (charging)
        return "ok";
    if (percent <= critical)
        return "critical";
    if (percent <= warn)
        return "warn";
    return "ok";
}

// From the last state to the new one: what to tell (once per level going
// down) and whether to act (once, on reaching critical).
function step(state, percent, charging, warn, critical) {
    const next = level(percent, charging, warn, critical);
    const rank = { ok: 0, warn: 1, critical: 2 };
    const worse = rank[next] > (rank[state] || 0);
    return { state: next, notify: worse ? next : "", act: worse && next === "critical" };
}
