.pragma library

// The SxM cat as a desktop pet (modules/widgets/cat). What it feels like
// doing, from what is going on. The first match wins:
//   petted     happy for a moment after you click it
//   loading    alert while an app starts or Wi-Fi scans
//   hovered    curious, its eyes follow the pointer
//   night      sleepy from 23:00 to 07:00 (setting "Sleeps at night")
//   dnd        sleepy while Do Not Disturb is on
//   tired      battery under 15% and not charging
//   playing    happy, and it bobs its head while music plays
//   unread     alert while notifications wait
//   else       idle
function mood(s) {
    if (s.petted)
        return "happy";
    if (s.loading)
        return "alert";
    if (s.hovered)
        return "curious";
    if (s.sleepAtNight && isNight(s.hour))
        return "sleepy";
    if (s.dnd)
        return "sleepy";
    if (s.batteryPct >= 0 && s.batteryPct < 15 && !s.charging)
        return "tired";
    if (s.playing)
        return "happy";
    if (s.unread > 0)
        return "alert";
    return "idle";
}

function isNight(hour) {
    return hour >= 23 || hour < 7;
}

// What the cat says when you click it: a purr, a meow every few clicks,
// and something about the notifications when some are waiting.
//   n  how many times it was clicked so far (from 1)
function say(n, s, t) {
    const tr = t || (x => x);
    if (s.sleeping)
        return tr("Zzz…");
    if (n % 5 === 0)
        return tr("Meow!");
    if (s.unread > 0 && n % 2 === 1)
        return s.unread === 1 ? tr("1 notification") : tr("%1 notifications").replace("%1", String(s.unread));
    return n % 2 === 0 ? tr("Purr") : tr("Mrr?");
}

// The cat's size in a widget of w x h, keeping its shape (aspect = w/h of
// the cat) and room for the speech bubble above it.
function size(w, h, aspect) {
    const a = aspect > 0 ? aspect : 1;
    return Math.max(16, Math.floor(Math.min(h * 0.72, (w * 0.86) / a)));
}

// Milliseconds until the next small move (blink, ear twitch), rand in [0, 1].
function nextMove(rand) {
    const r = Math.max(0, Math.min(1, rand));
    return Math.round(2600 + r * 4400);
}
