.pragma library

// kitty colours from the shell theme, written to
// ~/.config/kitty/sxmshell-theme.conf (kitty.conf includes it, see
// scripts/install.sh). The 16 ANSI colours other than red stay kitty's.

// kitty option -> theme role
var MAP = [
    ["background", "surface"],
    ["foreground", "onSurface"],
    ["cursor", "primary"],
    ["cursor_text_color", "surface"],
    ["selection_background", "primaryContainer"],
    ["selection_foreground", "onPrimaryContainer"],
    ["url_color", "accent"],
    ["active_border_color", "primary"],
    ["inactive_border_color", "outlineVariant"],
    ["active_tab_background", "primary"],
    ["active_tab_foreground", "onPrimary"],
    ["inactive_tab_background", "surfaceContainerHigh"],
    ["inactive_tab_foreground", "onSurfaceVariant"],
    ["tab_bar_background", "surface"],
    ["color1", "primary"],
    ["color9", "accent"]
];

function kittyTheme(roles) {
    const out = ["# Written by SxMshell from its theme; changes here are overwritten."];
    for (const [opt, role] of MAP) {
        const v = String(roles[role] || "").toLowerCase();
        if (/^#[0-9a-f]{6}$/.test(v))
            out.push(opt + " " + v);
    }
    return out.join("\n") + "\n";
}
