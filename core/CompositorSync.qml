import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.integrations
import qs.services
import qs.themes
import "Hypr.js" as Hypr
import "Terminal.js" as Terminal
import "Gtk.js" as Gtk

// Pushes theme settings that live in the compositor (blur) to Hyprland when
// theme.applyCompositorBlur is enabled. The glass material brings its own
// blur (a little larger, with vibrancy and noise).
Scope {
    id: root

    // Window borders and corners: the theme's colours in Hyprland. With a Lua
    // config the theme (and blur, when applied) goes to sxmshell-theme.lua,
    // which sxmshell.lua loads; a classic config gets hyprctl keywords.
    readonly property var hyprTheme: {
        const t = {
            active: [hex(Theme.colors.primary), hex(Theme.colors.accent)],
            inactive: hex(Theme.colors.outlineVariant),
            rounding: Theme.shape.large,
            // Off for game mode and the "off" preset.
            animations: { enabled: Config.theme.windowAnimations !== "off" && !GameMode.active && !Config.accessibility.reduceMotion, preset: Config.theme.windowAnimations, workspaces: Config.theme.workspaceAnimation, speed: Config.theme.windowAnimationSpeed }
        };
        // Window opacity and dimming: left to the Hyprland config until
        // changed here; changed back, the opaque values are written once
        // more (a classic config keeps keywords until it reloads).
        if (windowLookChanged || windowLookSet)
            t.windows = { active: Config.theme.windowOpacity, inactive: Config.theme.inactiveOpacity, fullscreen: Config.theme.fullscreenOpaque, dim: GameMode.active ? 0 : Config.theme.dimInactive };
        if (Config.theme.applyCompositorBlur) {
            const g = Theme.material.blur;
            t.blur = g ? {
                enabled: Config.theme.blur,
                size: Math.max(g.size, Config.theme.blurSize),
                passes: Math.max(g.passes, Config.theme.blurPasses),
                vibrancy: g.vibrancy,
                noise: g.noise
            } : {
                enabled: Config.theme.blur,
                size: Config.theme.blurSize,
                passes: Config.theme.blurPasses,
                vibrancy: 0.1696,
                noise: 0.0117
            };
        }
        return t;
    }
    readonly property bool windowLookChanged: Config.theme.windowOpacity < 1 || Config.theme.inactiveOpacity < 1 || Config.theme.dimInactive > 0
    property bool windowLookSet: false
    onWindowLookChangedChanged: if (windowLookChanged)
        windowLookSet = true
    readonly property bool hyprReady: Config.ready && Compositor.isHyprland && Compositor.probed && Config.theme.hyprlandColors
    onHyprThemeChanged: if (hyprReady)
        hyprWrite.restart()
    onHyprReadyChanged: if (hyprReady)
        hyprWrite.restart()
    // A classic config loses the colours and blur on every reload.
    Connections {
        target: Compositor
        function onConfigReloaded() {
            if (root.hyprReady && !Compositor.luaConfig)
                hyprWrite.restart();
        }
    }

    Timer {
        id: hyprWrite
        interval: 400
        onTriggered: Compositor.applyConfig("theme", Paths.configHome + "/hypr/sxmshell-theme.lua", Hypr.themeLua(root.hyprTheme), Hypr.themeKeywords(root.hyprTheme))
    }

    // kitty: the theme's colours in ~/.config/kitty/sxmshell-theme.conf
    // (only when kitty's config folder exists), then kitty reloads.
    readonly property string kittyTheme: {
        const r = {};
        for (const k of ["surface", "onSurface", "onSurfaceVariant", "primary", "onPrimary", "accent", "primaryContainer", "onPrimaryContainer", "outlineVariant", "surfaceContainerHigh"])
            r[k] = hex(Theme.colors[k]);
        return Terminal.kittyTheme(r);
    }
    onKittyThemeChanged: if (Config.ready && Config.theme.terminalColors)
        kittyWrite.restart()
    Timer {
        id: kittyWrite
        interval: 450
        running: Config.ready && Config.theme.terminalColors
        onTriggered: {
            kittyWriter.running = false;
            kittyWriter.command = ["sh", "-c", "d=$1; f=$d/sxmshell-theme.conf; [ -d \"$d\" ] || exit 0; printf '%s' \"$2\" > \"$f.tmp\" && if cmp -s \"$f.tmp\" \"$f\"; then rm -f \"$f.tmp\"; else mv \"$f.tmp\" \"$f\" && pkill -USR1 -x kitty; fi; exit 0", "sh", Paths.configHome + "/kitty", root.kittyTheme];
            kittyWriter.running = true;
        }
    }
    Process {
        id: kittyWriter
    }

    // GTK apps (Thunar, file pickers, libadwaita): dark or light with the
    // theme, and its colours (scripts/gtk-theme.sh). First settings.ini is
    // read, so only the dark preference in it changes.
    readonly property var gtkColors: {
        const r = {};
        for (const k of ["surface", "onSurface", "surfaceContainer", "surfaceContainerHigh", "accent", "onPrimary", "outlineVariant"])
            r[k] = hex(Theme.colors[k]);
        return r;
    }
    readonly property string gtkState: JSON.stringify([Theme.dark, gtkColors])
    onGtkStateChanged: if (Config.ready && Config.theme.gtkColors)
        gtkWrite.restart()
    Timer {
        id: gtkWrite
        interval: 600
        running: Config.ready && Config.theme.gtkColors
        onTriggered: {
            gtkRead.running = false;
            gtkRead.running = true;
        }
    }
    Process {
        id: gtkRead
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null; exit 0", "sh", Paths.configHome + "/gtk-3.0/settings.ini"]
        stdout: StdioCollector {
            onStreamFinished: {
                gtkWriter.running = false;
                gtkWriter.command = [Paths.scripts + "/gtk-theme.sh", Paths.configHome, Theme.dark ? "1" : "0", Gtk.css3(root.gtkColors), Gtk.css4(root.gtkColors), Gtk.settingsIni(text, Theme.dark)];
                gtkWriter.running = true;
            }
        }
    }
    Process {
        id: gtkWriter
    }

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
