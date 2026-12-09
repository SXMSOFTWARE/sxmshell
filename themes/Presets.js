.pragma library

// Built-in palettes. A preset only declares seed colours; ColorUtils.generate()
// derives every Material 3 role (containers, surfaces, outlines, ...) from them.
//
// To add a preset: add an entry here and to `order`. See THEME_GUIDE.md.

var presets = {
    crimson: {
        name: "Crimson Red",
        primary: "#dc143c",
        secondary: "#c4566c",
        tertiary: "#e8925c",
        accent: "#ff2d55",
        neutral: "#5a1424"
    },
    ocean: {
        name: "Ocean Blue",
        primary: "#1e88e5",
        secondary: "#5b8db8",
        tertiary: "#26c6da",
        accent: "#2fa8ff",
        neutral: "#142a40"
    },
    emerald: {
        name: "Emerald Green",
        primary: "#10b981",
        secondary: "#5b9e80",
        tertiary: "#5fb0d8",
        accent: "#1fe0a0",
        neutral: "#123326"
    },
    violet: {
        name: "Violet",
        primary: "#8b5cf6",
        secondary: "#9c80d0",
        tertiary: "#ec6fae",
        accent: "#a77bff",
        neutral: "#2a1f45"
    },
    amber: {
        name: "Amber",
        primary: "#f59e0b",
        secondary: "#c99350",
        tertiary: "#e5734a",
        accent: "#ffb020",
        neutral: "#3a2a10"
    },
    graphite: {
        name: "Graphite",
        primary: "#9aa4b2",
        secondary: "#8c929c",
        tertiary: "#b6a89a",
        accent: "#c8d0dc",
        neutral: "#24272c"
    },
    // "custom" starts from Crimson; every seed can be overridden through
    // config.json -> theme.colors.
    custom: {
        name: "Custom",
        primary: "#dc143c",
        secondary: "#c4566c",
        tertiary: "#e8925c",
        accent: "#ff2d55",
        neutral: "#5a1424"
    }
};

var order = ["crimson", "ocean", "emerald", "violet", "amber", "graphite", "custom"];

function get(id) {
    return presets[id] || presets.crimson;
}

function list() {
    return order.map(function (id) {
        return { id: id, name: presets[id].name, primary: presets[id].primary, accent: presets[id].accent };
    });
}
