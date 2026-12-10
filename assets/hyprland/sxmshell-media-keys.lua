-- Volume / brightness / media keys for hyprland.lua. Only added by the
-- installer when hyprland.lua doesn't bind these keys already (Hyprland's
-- example config does), so they never fire twice.
local held = { locked = true, repeating = true }
local once = { locked = true }
local function key(k, cmd, flags)
    pcall(hl.bind, k, hl.dsp.exec_cmd(cmd), flags)
end
key("XF86AudioRaiseVolume",  "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+", held)
key("XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", held)
key("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", once)
key("XF86AudioMicMute",      "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", once)
key("XF86MonBrightnessUp",   "brightnessctl set 5%+", held)
key("XF86MonBrightnessDown", "brightnessctl set 5%-", held)
key("XF86AudioPlay",         "playerctl play-pause", once)
key("XF86AudioNext",         "playerctl next", once)
key("XF86AudioPrev",         "playerctl previous", once)
