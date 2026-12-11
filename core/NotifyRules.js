.pragma library

// Per-app notification rules (Settings -> Notifications -> Apps):
//   normal     as usual
//   silent     kept in the list, no popup, sound or unread count
//   important  pops up even in Do not disturb
//   hide       dropped at once, never listed
// The older "muted apps" list counts as silent.

const RULES = ["normal", "silent", "important", "hide"];

function ruleFor(rules, muted, app) {
    const r = rules && Object.prototype.hasOwnProperty.call(rules, app) ? rules[app] : "";
    if (RULES.indexOf(r) >= 0)
        return r;
    return (muted || []).indexOf(app) >= 0 ? "silent" : "normal";
}

// What happens to one notification: keep it in the list, count it as
// unread (and tell the cat and the sounds), show a popup.
function decide(rule, critical, dnd) {
    if (rule === "hide")
        return { keep: false, unread: false, popup: false };
    if (rule === "silent")
        return { keep: true, unread: false, popup: false };
    const loud = critical || rule === "important";
    return { keep: true, unread: true, popup: loud || !dnd };
}

// A new rules object with `app` set to `rule` ("normal" removes it).
function withRule(rules, app, rule) {
    const out = Object.assign({}, rules || {});
    if (!app)
        return out;
    if (rule === "normal" || RULES.indexOf(rule) < 0)
        delete out[app];
    else
        out[app] = rule;
    return out;
}

// The apps to list: ones with a rule or muted first, then ones seen lately,
// each once, sorted by name within each part.
function apps(rules, muted, seen) {
    const ruled = Object.keys(rules || {}).concat(muted || []);
    const a = Array.from(new Set(ruled.filter(x => x))).sort((x, y) => x.localeCompare(y));
    const b = Array.from(new Set((seen || []).filter(x => x && a.indexOf(x) < 0))).sort((x, y) => x.localeCompare(y));
    return a.concat(b);
}
