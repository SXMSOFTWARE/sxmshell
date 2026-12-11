.pragma library

// Idle actions: after some minutes without input, lock, turn the screens
// off, sleep. Minutes are whole numbers; 0 means never.

const CHOICES = [0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120];

// Anything else (text, negatives, more than 4 h) -> 0.
function minutes(value) {
    const n = Math.round(Number(value));
    return Number.isFinite(n) && n > 0 && n <= 240 ? n : 0;
}

// The minutes a dropdown offers, including a value set by hand in
// config.json, as strings (Dropdown values are strings).
function choices(current) {
    const list = CHOICES.slice();
    const c = minutes(current);
    if (list.indexOf(c) < 0)
        list.push(c);
    return list.sort((a, b) => a - b).map(String);
}

// The steps that are on, in the order they happen.
function steps(lock, screenOff, suspend) {
    const all = [
        { action: "lock", minutes: minutes(lock) },
        { action: "screenOff", minutes: minutes(screenOff) },
        { action: "suspend", minutes: minutes(suspend) }
    ];
    return all.filter(s => s.minutes > 0).sort((a, b) => a.minutes - b.minutes);
}

// Should sleeping happen now? Only with a time set, and on battery unless
// it may also sleep while plugged in.
function maySuspend(suspendMinutes, onBattery, onPower) {
    return minutes(suspendMinutes) > 0 && (onBattery || !!onPower);
}
