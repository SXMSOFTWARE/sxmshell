.pragma library

// The shape of one paint drip for DripEdge: paint pools along the edge, runs
// down in a stem that narrows a little, and gathers in a teardrop at the end.
// The old drip was a straight bar with a ball on it, which read as a pin or a
// thermometer rather than paint.
//
//   cx    centre of the drip
//   stem  stem width at its top
//   len   from the edge to where the drop starts
//   drop  radius of the drop
// Returns an SVG path (cubic curves only, so PathSvg draws it everywhere).

const K = 0.5523; // circle by four cubics

function f(n) {
    return Math.round(n * 100) / 100;
}

function path(cx, stem, len, drop) {
    const hw = Math.max(0.5, stem / 2);
    const base = hw * 2.8; // the pool along the edge
    const fillet = Math.min(len * 0.6, hw * 3); // where the pool meets the stem
    const neck = hw * 0.72; // narrowest point, just above the drop
    const r = Math.max(drop, neck + 0.5);
    const yb = len + r; // centre of the drop
    const p = [
        "M", f(cx - base), 0,
        "C", f(cx - hw), 0, f(cx - hw), f(fillet * 0.45), f(cx - hw), f(fillet),
        "C", f(cx - hw), f(len * 0.7), f(cx - neck), f(len * 0.85), f(cx - neck), f(len),
        "C", f(cx - neck), f(len + r * 0.35), f(cx - r), f(yb - r * 0.6), f(cx - r), f(yb),
        "C", f(cx - r), f(yb + r * K), f(cx - r * K), f(yb + r), f(cx), f(yb + r),
        "C", f(cx + r * K), f(yb + r), f(cx + r), f(yb + r * K), f(cx + r), f(yb),
        "C", f(cx + r), f(yb - r * 0.6), f(cx + neck), f(len + r * 0.35), f(cx + neck), f(len),
        "C", f(cx + neck), f(len * 0.85), f(cx + hw), f(len * 0.7), f(cx + hw), f(fillet),
        "C", f(cx + hw), f(fillet * 0.45), f(cx + hw), 0, f(cx + base), 0,
        "Z",
    ];
    return p.join(" ");
}

// Total height of a drip: stem plus the whole drop.
function height(stem, len, drop) {
    const r = Math.max(drop, Math.max(0.5, stem / 2) * 0.72 + 0.5);
    return len + 2 * r;
}

// Width it needs (the pool is the widest part unless the drop is wider).
function width(stem, drop) {
    return 2 * Math.max(Math.max(0.5, stem / 2) * 2.8, drop) + 2;
}
