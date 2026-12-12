.pragma library

// Motion profile: how far, how long and how springy things move.
// Pure so it can be unit tested (tests/unit.test.js).

var PROFILES = ["off", "calm", "standard", "lively"];

// Material 3 easing curves as cubic-bezier control points (Qt's
// BezierSpline wants the end point 1,1 as well).
var CURVES = {
    standard: [0.2, 0, 0, 1, 1, 1],
    standardDecel: [0, 0, 0, 1, 1, 1],
    standardAccel: [0.3, 0, 1, 1, 1, 1],
    emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1],
    emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1],
    // A small overshoot, used by "lively" for things coming in.
    spring: [0.34, 1.56, 0.64, 1, 1, 1]
};

var SCALE = { off: 0, calm: 0.8, standard: 1, lively: 1.15 };
var TRAVEL = { off: 0, calm: 0.5, standard: 1, lively: 1.3 };

function profile(v) {
    return PROFILES.indexOf(v) >= 0 ? v : "standard";
}

// The profile in effect: reduce motion turns it off; saving power keeps
// it calm at most.
function effective(v, reduce, saving) {
    const p = profile(v);
    if (reduce || p === "off")
        return "off";
    if (saving)
        return "calm";
    return p;
}

// Duration multiplier for a profile and the speed setting (1 = normal,
// 2 = twice as fast, 0 = no animation).
function speed(p, setting) {
    const s = Math.max(0, Number(setting) || 0);
    const k = SCALE[profile(p)];
    return k === 0 || s === 0 ? 0 : s / k;
}

function ms(base, p, setting, timeScale) {
    const s = speed(p, setting);
    return s <= 0 ? 0 : Math.round(base * (timeScale || 1) / s);
}

// Leaving is quicker than arriving.
function exitMs(enter) {
    return Math.round(enter * 0.7);
}

function travel(p, px) {
    return Math.round(px * TRAVEL[profile(p)]);
}

function enterCurve(p) {
    return profile(p) === "lively" ? CURVES.spring : CURVES.emphasizedDecel;
}

function exitCurve(p) {
    return CURVES.emphasizedAccel;
}

// How popups come in (theme.popupStyle): how far they slide and how small
// they start. auto keeps what the popup asks for; slide goes further and
// does not grow; zoom grows from smaller without sliding; fade only fades.
var POPUP_STYLES = ["auto", "slide", "zoom", "fade"];

function popupShape(style, travel, closedScale) {
    const t = Number(travel) || 0;
    const c = isFinite(Number(closedScale)) ? Number(closedScale) : 0.95;
    switch (style) {
    case "slide":
        return { travel: Math.round(t * 1.8), scale: 1 };
    case "zoom":
        return { travel: 0, scale: Math.min(c, 0.85) };
    case "fade":
        return { travel: 0, scale: 1 };
    default:
        return { travel: t, scale: c };
    }
}

// Popup appearance at progress t (0 closed, 1 open; may overshoot 1).
function opacityAt(t) {
    return Math.max(0, Math.min(1, t * 1.6));
}

function scaleAt(t, closed) {
    return closed + (1 - closed) * t;
}

// Offset towards where it comes from: "top" starts above (negative y).
function offsetAt(t, from, px) {
    const d = (1 - t) * px;
    switch (from) {
    case "top":
        return { x: 0, y: 0 - d };
    case "bottom":
        return { x: 0, y: d };
    case "left":
        return { x: 0 - d, y: 0 };
    case "right":
        return { x: d, y: 0 };
    default:
        return { x: 0, y: 0 };
    }
}
