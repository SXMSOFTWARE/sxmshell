.pragma library

// GTK apps (Thunar, file pickers, libadwaita apps) in the shell's colours:
// gtk-3.0 / gtk-4.0 CSS with named colours, and the dark preference in
// settings.ini. Written by core/CompositorSync.qml.

function _hex(v) {
    const s = String(v || "");
    return /^#[0-9a-fA-F]{6}$/.test(s) ? s.toLowerCase() : "";
}

function _defs(pairs) {
    return pairs.filter(p => p[1] !== "").map(p => "@define-color " + p[0] + " " + p[1] + ";").join("\n");
}

const HEAD = "/* Written by SxMshell from its theme; it is replaced when the theme changes. */\n";

// libadwaita (GTK 4) reads these named colours.
function css4(c) {
    const bg = _hex(c.surface), fg = _hex(c.onSurface), card = _hex(c.surfaceContainer), raised = _hex(c.surfaceContainerHigh);
    const acc = _hex(c.accent), onAcc = _hex(c.onPrimary);
    return HEAD + _defs([
        ["accent_color", acc], ["accent_bg_color", acc], ["accent_fg_color", onAcc],
        ["window_bg_color", bg], ["window_fg_color", fg],
        ["view_bg_color", bg], ["view_fg_color", fg],
        ["headerbar_bg_color", card], ["headerbar_fg_color", fg],
        ["sidebar_bg_color", card], ["sidebar_fg_color", fg],
        ["card_bg_color", card], ["card_fg_color", fg],
        ["popover_bg_color", raised], ["popover_fg_color", fg],
        ["dialog_bg_color", card], ["dialog_fg_color", fg]
    ]) + "\n";
}

// GTK 3 Adwaita: its theme_* colours, plus selections in the accent.
function css3(c) {
    const bg = _hex(c.surface), fg = _hex(c.onSurface), card = _hex(c.surfaceContainer);
    const acc = _hex(c.accent), onAcc = _hex(c.onPrimary), border = _hex(c.outlineVariant);
    let s = HEAD + _defs([
        ["theme_bg_color", bg], ["theme_fg_color", fg],
        ["theme_base_color", bg], ["theme_text_color", fg],
        ["theme_selected_bg_color", acc], ["theme_selected_fg_color", onAcc],
        ["insensitive_bg_color", card], ["borders", border]
    ]) + "\n";
    if (acc !== "") {
        s += "\n*:selected, selection, .view:selected, iconview:selected, treeview.view:selected, row:selected {\n";
        s += "    background-color: " + acc + ";\n" + (onAcc ? "    color: " + onAcc + ";\n" : "") + "}\n";
    }
    if (bg !== "" && fg !== "")
        s += "\nwindow, .background, .sidebar, placessidebar, .view, treeview.view, iconview {\n    background-color: " + bg + ";\n    color: " + fg + ";\n}\n";
    return s;
}

// settings.ini with gtk-application-prefer-dark-theme set; the rest kept.
function settingsIni(text, dark) {
    const key = "gtk-application-prefer-dark-theme=" + (dark ? 1 : 0);
    let lines = String(text || "").split("\n");
    if (lines.length && lines[lines.length - 1] === "")
        lines.pop();
    lines = lines.filter(l => !/^\s*gtk-application-prefer-dark-theme\s*=/.test(l));
    let i = lines.findIndex(l => l.trim() === "[Settings]");
    if (i < 0) {
        lines.unshift("[Settings]");
        i = 0;
    }
    lines.splice(i + 1, 0, key);
    return lines.join("\n") + "\n";
}
