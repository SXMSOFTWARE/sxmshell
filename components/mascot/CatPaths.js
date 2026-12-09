.pragma library

// Vector geometry of the SxM cat (logo + mascot), traced from the original
// 35x42 px graffiti logo. One source of truth: Mascot.qml draws these paths
// and scripts/dev/gen-logo.js writes assets/logo/*.svg from them.
//
// viewBox 100 x 120. Paths use absolute M/L/C/Q/Z only (QML PathSvg and the
// unit tests rely on that). Ears and drips overlap the head so they can be
// rotated / stretched without opening gaps.

var viewBox = { w: 100, h: 120 };

var parts = {
    head: "M 5 56 C 4 42, 14 33, 28 31 C 40 29, 56 30, 68 32 C 82 35, 91 46, 90 60 C 89 74, 78 84, 62 85 C 50 86, 34 85, 22 81 C 10 77, 5 68, 5 56 Z",
    // Left ear is the taller one (tip y≈3), like the original.
    earL: "M 13 47 L 35 4 C 36 2, 39 2, 40 4 L 55 36 Z",
    earR: "M 51 38 L 62 11 C 63 9, 66 9, 67 11 L 85 49 Z",
    // Eyes are drawn in the background colour: the logo's eyes are "holes".
    eyeL: "M 12 55 C 12 47, 20 43, 29 43 C 39 43, 46 48, 46 56 C 46 63, 38 67, 29 67 C 19 67, 12 62, 12 55 Z",
    eyeR: "M 55 61 C 55 55, 61 51, 69 51 C 77 51, 83 55, 83 61 C 83 67, 77 71, 69 71 C 61 71, 55 67, 55 61 Z",
    nose: "M 50 75 C 50 73, 55 73, 55 75 C 55 77, 50 77, 50 75 Z",
    dripMain: "M 56 80 L 64 80 C 64 92, 63 104, 63 112 C 63 117, 57 117, 57 112 C 57 104, 56 92, 56 80 Z",
    dripSide: "M 40 82 L 47 82 C 47 88, 46 92, 46 95 C 46 99, 41 99, 41 95 C 41 92, 40 88, 40 82 Z",
    dripDot: "M 42 105 C 42 102, 46 102, 46 105 C 46 108, 42 108, 42 105 Z"
};

// Vertical slit pupils (drawn in the body colour).
var pupilL = { cx: 23, cy: 55, rx: 2.6, ry: 8 };
var pupilR = { cx: 62, cy: 61, rx: 2.4, ry: 6.5 };

// Rotation pivots for the ears (base centre, in viewBox units).
var earPivotL = { x: 35, y: 38 };
var earPivotR = { x: 67, y: 40 };

// Conservative bounding box: includes Bézier control points.
function bbox(d) {
    var nums = (d.match(/-?\d+(\.\d+)?/g) || []).map(Number);
    var b = { x0: Infinity, y0: Infinity, x1: -Infinity, y1: -Infinity };
    for (var i = 0; i + 1 < nums.length; i += 2) {
        b.x0 = Math.min(b.x0, nums[i]);
        b.x1 = Math.max(b.x1, nums[i]);
        b.y0 = Math.min(b.y0, nums[i + 1]);
        b.y1 = Math.max(b.y1, nums[i + 1]);
    }
    return b;
}
