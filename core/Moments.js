.pragma library

// Pure rules behind the cat's "moments" and the Cat Island state.
// QML (services/CatMoments.qml, modules/island) only feeds them live values;
// tests/unit.test.js covers every rule.

// Unread badge shown in the cat's left eye.
function badgeText(n) {
    if (!(n > 0))
        return "";
    return n > 9 ? "9+" : "+" + n;
}

// Mascot animations run only when they can be seen and are wanted.
function momentsEnabled(s) {
    return s.intensity !== "off" && s.speed > 0 && !s.fullscreen && s.visible;
}

// batteryPct < 0 means "no battery".
function moodFor(s) {
    if (s.dnd)
        return "sleepy";
    if (s.batteryPct >= 0 && s.batteryPct < 15 && !s.charging)
        return "tired";
    if (s.loading)
        return "alert";
    if (s.hovered)
        return "curious";
    return "idle";
}

// What a new notification does to the peeking cat:
//   start  - slide out of the corner
//   update - already out: just bump the badge (bursts never queue)
//   none   - stay hidden (disabled, or Do Not Disturb without urgency)
function peekDecision(s) {
    if (!s.enabled)
        return "none";
    if (s.dnd && !s.critical)
        return "none";
    return s.peeking ? "update" : "start";
}

// Delay until the next ambient blink, rand in [0, 1].
function nextBlinkDelay(rand) {
    const r = Math.max(0, Math.min(1, rand));
    return Math.round(8000 + r * 12000);
}

function islandState(s) {
    if (s.osd)
        return "osd";
    if (s.notification)
        return "notification";
    if (s.media)
        return "media";
    return "idle";
}
