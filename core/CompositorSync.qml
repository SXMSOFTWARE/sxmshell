import QtQuick
import Quickshell
import qs.config
import qs.integrations

// Pushes theme settings that live in the compositor (blur) to Hyprland when
// theme.applyCompositorBlur is enabled.
Scope {
    readonly property var blurState: [Config.theme.applyCompositorBlur, Config.theme.blur, Config.theme.blurSize, Config.theme.blurPasses]

    onBlurStateChanged: {
        if (Config.ready && Config.theme.applyCompositorBlur)
            Compositor.applyBlur(Config.theme.blur, Config.theme.blurSize, Config.theme.blurPasses);
    }
}
