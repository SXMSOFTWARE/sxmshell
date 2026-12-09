.pragma library

// SxM cat icon set: 16 glyphs for the spots where the shell shows its
// character (launcher, notifications, empty states, power, ...). Everything
// else keeps Material Symbols.
//
// 24x24 box, filled shapes, nonzero winding: holes are drawn in the
// opposite direction to the shape they cut (helpers below take `hole`).
// CatIcon.qml draws them; scripts/dev/gen-icons.js writes SVG copies.

var K = 0.5523;

function f(n) {
    return Math.round(n * 100) / 100;
}

function ellipse(cx, cy, rx, ry, hole) {
    const kx = rx * K, ky = ry * K;
    if (!hole)
        return `M ${f(cx + rx)} ${f(cy)} C ${f(cx + rx)} ${f(cy + ky)} ${f(cx + kx)} ${f(cy + ry)} ${f(cx)} ${f(cy + ry)} C ${f(cx - kx)} ${f(cy + ry)} ${f(cx - rx)} ${f(cy + ky)} ${f(cx - rx)} ${f(cy)} C ${f(cx - rx)} ${f(cy - ky)} ${f(cx - kx)} ${f(cy - ry)} ${f(cx)} ${f(cy - ry)} C ${f(cx + kx)} ${f(cy - ry)} ${f(cx + rx)} ${f(cy - ky)} ${f(cx + rx)} ${f(cy)} Z`;
    return `M ${f(cx + rx)} ${f(cy)} C ${f(cx + rx)} ${f(cy - ky)} ${f(cx + kx)} ${f(cy - ry)} ${f(cx)} ${f(cy - ry)} C ${f(cx - kx)} ${f(cy - ry)} ${f(cx - rx)} ${f(cy - ky)} ${f(cx - rx)} ${f(cy)} C ${f(cx - rx)} ${f(cy + ky)} ${f(cx - kx)} ${f(cy + ry)} ${f(cx)} ${f(cy + ry)} C ${f(cx + kx)} ${f(cy + ry)} ${f(cx + rx)} ${f(cy + ky)} ${f(cx + rx)} ${f(cy)} Z`;
}

function circle(cx, cy, r, hole) {
    return ellipse(cx, cy, r, r, hole);
}

function shoelace(pts) {
    let a = 0;
    for (let i = 0; i < pts.length; i++) {
        const p = pts[i], q = pts[(i + 1) % pts.length];
        a += p[0] * q[1] - q[0] * p[1];
    }
    return a / 2;
}

// Polygon, oriented automatically (positive = shape, negative = hole).
function poly(pts, hole) {
    let list = pts.slice();
    if ((shoelace(list) > 0) === !!hole)
        list.reverse();
    return "M " + list.map(p => f(p[0]) + " " + f(p[1])).join(" L ") + " Z";
}

function rect(x, y, w, h, hole) {
    return poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]], hole);
}

function roundRect(x, y, w, h, r, hole) {
    const R = x + w, B = y + h;
    if (!hole)
        return `M ${f(x + r)} ${f(y)} L ${f(R - r)} ${f(y)} Q ${f(R)} ${f(y)} ${f(R)} ${f(y + r)} L ${f(R)} ${f(B - r)} Q ${f(R)} ${f(B)} ${f(R - r)} ${f(B)} L ${f(x + r)} ${f(B)} Q ${f(x)} ${f(B)} ${f(x)} ${f(B - r)} L ${f(x)} ${f(y + r)} Q ${f(x)} ${f(y)} ${f(x + r)} ${f(y)} Z`;
    return `M ${f(x + r)} ${f(y)} Q ${f(x)} ${f(y)} ${f(x)} ${f(y + r)} L ${f(x)} ${f(B - r)} Q ${f(x)} ${f(B)} ${f(x + r)} ${f(B)} L ${f(R - r)} ${f(B)} Q ${f(R)} ${f(B)} ${f(R)} ${f(B - r)} L ${f(R)} ${f(y + r)} Q ${f(R)} ${f(y)} ${f(R - r)} ${f(y)} Z`;
}

// Signed area through the on-curve points (> 0: shape, < 0: hole).
function signedArea(d) {
    const tokens = d.match(/[MLCQZ]|-?\d+(\.\d+)?/g) || [];
    const pts = [];
    let cmd = "", buf = [];
    const need = { M: 2, L: 2, C: 6, Q: 4 };
    for (const t of tokens) {
        if (/[MLCQZ]/.test(t)) {
            cmd = t;
            buf = [];
            continue;
        }
        buf.push(Number(t));
        if (buf.length === need[cmd]) {
            pts.push([buf[buf.length - 2], buf[buf.length - 1]]);
            buf = [];
        }
    }
    return shoelace(pts);
}

function rotate(pts, deg, cx, cy) {
    const a = deg * Math.PI / 180, c = Math.cos(a), s = Math.sin(a);
    return pts.map(p => [cx + p[0] * c - p[1] * s, cy + p[0] * s + p[1] * c]);
}

function cross(cx, cy, a, w, hole) {
    const plus = [[-w, -a], [w, -a], [w, -w], [a, -w], [a, w], [w, w], [w, a], [-w, a], [-w, w], [-a, w], [-a, -w], [-w, -w]];
    return poly(rotate(plus, 45, cx, cy), hole);
}

var head = ellipse(12, 14.5, 9, 6.8) + " " + poly([[4.2, 12], [6.2, 3], [11, 8.5]]) + " " + poly([[13, 8.5], [17.8, 3], [19.8, 12]]);
var eyes = ellipse(8.3, 14.5, 2.2, 1.9, true) + " " + ellipse(15.7, 14.8, 1.9, 1.7, true);
var bell = "M 5 17 C 6.4 15.5 6.5 14 6.5 11.5 C 6.5 8 8.8 5.8 12 5.8 C 15.2 5.8 17.5 8 17.5 11.5 C 17.5 14 17.6 15.5 19 17 Z " + circle(12, 19.3, 1.7) + " " + poly([[7, 8.5], [7.6, 2.8], [11, 6]]) + " " + poly([[13, 6], [16.4, 2.8], [17, 8.5]]);
var zee = poly([[17.5, 0.6], [23, 0.6], [23, 2], [19.9, 5], [23, 5], [23, 6.4], [17.5, 6.4], [17.5, 5], [20.6, 2], [17.5, 2]]);

function gear() {
    const parts = [circle(12, 12.5, 6.6), circle(12, 12.5, 2.6, true)];
    for (let k = 0; k < 8; k++) {
        const deg = 22.5 + k * 45;
        // The two top teeth are cat ears (pointed), the rest square.
        const ear = deg === 247.5 || deg === 292.5;
        const tooth = ear ? [[5.2, -2.2], [10.2, 0], [5.2, 2.2]] : [[5.2, -1.7], [8.6, -1.7], [8.6, 1.7], [5.2, 1.7]];
        parts.push(poly(rotate(tooth, deg, 12, 12.5)));
    }
    return parts.join(" ");
}

var icons = {
    "cat-face": head + " " + eyes,
    "launcher": [head, rect(8.75, 11.35, 2.7, 2.7, true), rect(12.55, 11.35, 2.7, 2.7, true), rect(8.75, 15.15, 2.7, 2.7, true), rect(12.55, 15.15, 2.7, 2.7, true)].join(" "),
    "bell-cat": bell,
    "bell-cat-dot": bell + " " + circle(19.6, 4.4, 2.8),
    "bell-cat-zzz": bell + " " + zee,
    "loading": "M 12 2 C 12 2 18.5 10 18.5 14.5 C 18.5 18.5 15.5 21.5 12 21.5 C 8.5 21.5 5.5 18.5 5.5 14.5 C 5.5 10 12 2 12 2 Z " + ellipse(9.4, 15.2, 1.1, 2, true),
    "empty": [head, roundRect(6, 14, 4.6, 1.4, 0.7, true), roundRect(13.6, 14.3, 4, 1.4, 0.7, true)].join(" "),
    "no-results": [head, circle(8.4, 14.2, 2.3, true), circle(15.6, 14.2, 2.3, true), circle(12, 18.4, 1, true)].join(" "),
    "offline": [head, cross(8.4, 14.5, 2.3, 0.65, true), cross(15.6, 14.5, 2.1, 0.65, true)].join(" "),
    "battery-low": [roundRect(3, 7, 16, 11, 2.2), roundRect(4.8, 8.8, 12.4, 7.4, 1, true), rect(5.8, 9.8, 2.6, 5.4), rect(19, 10.5, 2, 4), poly([[4.8, 7.4], [6, 3], [9, 7.4]]), poly([[13, 7.4], [16, 3], [17.2, 7.4]])].join(" "),
    "lock": [roundRect(4.5, 10.5, 15, 11, 2.5), circle(12, 15, 1.6, true), rect(11.3, 16.7, 1.4, 2.8, true), poly([[6.5, 10.6], [8.2, 3.5], [11.4, 10.6]]), poly([[12.6, 10.6], [15.8, 3.5], [17.5, 10.6]])].join(" "),
    "sleep": "M 15 3.5 C 12.8 4.6 11.2 7 11.2 10 C 11.2 14.8 15 18.5 21 18 C 19.6 19.7 17.5 21 14.5 21 C 9.5 21 5 19 5 13.5 C 5 8 9.5 3.5 15 3.5 Z " + zee,
    "power": [circle(12, 13, 8), circle(12, 13, 5.6, true), rect(10.9, 3, 2.2, 9), poly([[5.4, 8], [5.6, 2.6], [9.4, 5.6]]), poly([[14.6, 5.6], [18.4, 2.6], [18.6, 8]])].join(" "),
    "settings": gear(),
    "error": [head, rect(11.1, 10.4, 1.8, 6, true), circle(12, 18.6, 1.1, true)].join(" "),
    "paw": [ellipse(12, 16, 5.2, 4.4), ellipse(6.3, 10.6, 1.9, 2.4), ellipse(10, 7.4, 2, 2.6), ellipse(14, 7.4, 2, 2.6), ellipse(17.7, 10.6, 1.9, 2.4)].join(" ")
};
