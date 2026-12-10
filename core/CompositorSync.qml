import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.integrations
import qs.themes

// Pushes theme settings that live in the compositor (blur) to Hyprland when
// theme.applyCompositorBlur is enabled. The glass material brings its own
// blur (a little larger, with vibrancy and noise).
Scope {
    id: root

    readonly property var blurState: [Config.theme.applyCompositorBlur, Config.theme.blur, Config.theme.blurSize, Config.theme.blurPasses, Theme.material]

    onBlurStateChanged: {
        if (!Config.ready || !Config.theme.applyCompositorBlur)
            return;
        const g = Theme.material.blur;
        if (g)
            Compositor.applyBlur(Config.theme.blur, Math.max(g.size, Config.theme.blurSize), Math.max(g.passes, Config.theme.blurPasses), g.vibrancy, g.noise);
        else
            Compositor.applyBlur(Config.theme.blur, Config.theme.blurSize, Config.theme.blurPasses);
    }

    // The theme's colours for things outside the shell (scripts/sxm-cat.py).
    readonly property string palette: JSON.stringify({
        fg: hex(Theme.colors.onSurface),
        dim: hex(Theme.colors.onSurfaceVariant),
        accent: hex(Theme.colors.accent),
        bg: hex(Theme.colors.surface)
    })
    // Roles are "#rrggbb" strings or colours; either way, "#rrggbb".
    function hex(c) {
        const s = String(c);
        if (/^#[0-9a-fA-F]{6}$/.test(s))
            return s.toLowerCase();
        if (/^#[0-9a-fA-F]{8}$/.test(s))
            return "#" + s.slice(3).toLowerCase();
        const h = v => Math.round(v * 255).toString(16).padStart(2, "0");
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }
    onPaletteChanged: paletteWrite.restart()

    Timer {
        id: paletteWrite
        interval: 500
        running: true
        onTriggered: {
            writer.running = false;
            writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "sh", Paths.cache + "/palette.json", root.palette];
            writer.running = true;
        }
    }
    Process {
        id: writer
    }
}
