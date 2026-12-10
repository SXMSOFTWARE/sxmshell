.pragma library

// How panels and popups are made. solid: the transparency slider as it
// always was. glass: see-through enough for the compositor's blur to show
// through, a thin rim and a light along the top edge. Glass never goes
// under 0.35 so Hyprland's `ignorealpha 0.3` still blurs it.

function round(v) {
    return Math.round(v * 100) / 100;
}

function surfaces(material, transparency) {
    const t = Math.max(0, Math.min(0.9, Number(transparency) || 0));
    if (material === "glass") {
        const panel = round(Math.max(0.35, 0.62 - t * 0.5));
        return {
            glass: true,
            panel: panel,
            popup: round(Math.min(1, panel + 0.08)),
            rim: 0.12,
            highlight: 0.14,
            blur: { size: 10, passes: 3, vibrancy: 0.2, noise: 0.015 }
        };
    }
    const panel = round(1 - t);
    return {
        glass: false,
        panel: panel,
        popup: round(Math.min(1, panel + 0.06)),
        rim: 0,
        highlight: 0,
        blur: null
    };
}
