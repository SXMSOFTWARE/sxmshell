import QtQuick
import Quickshell
import qs.config
import qs.integrations
import qs.themes

// Pushes theme settings that live in the compositor (blur) to Hyprland when
// theme.applyCompositorBlur is enabled. The glass material brings its own
// blur (a little larger, with vibrancy and noise).
Scope {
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
}
