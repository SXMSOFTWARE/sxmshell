-- SxMshell integration for Hyprland's Lua config (hyprland.lua).
-- scripts/install.sh links this file as ~/.config/hypr/sxmshell.lua and adds
--   require("sxmshell")
-- to hyprland.lua. For the classic hyprland.conf, see sxmshell.conf.
--
-- Every part is tried on its own: if this Hyprland version names a setting
-- differently, the rest still loads and a notification says what was skipped.

local shell = "qs -c sxmshell"
-- Starts the shell with flatpak apps and an icon theme (see the script).
local start = "~/.config/quickshell/sxmshell/scripts/start.sh"
local problems = {}

local function try(what, fn)
    local ok, err = pcall(fn)
    if not ok then
        problems[#problems + 1] = what .. ": " .. tostring(err)
    end
    return ok
end

-- Start the shell and the clipboard history watchers with Hyprland.
try("autostart", function()
    hl.on("hyprland.start", function()
        hl.exec_cmd(start)
        hl.exec_cmd("wl-paste --type text --watch cliphist store")
        hl.exec_cmd("wl-paste --type image --watch cliphist store")
    end)
end)

-- Keys, the shell's global shortcut, and the same action over IPC for a
-- Hyprland without global shortcuts in its Lua API.
local shortcuts = {
    { "SUPER + SPACE",     "launcher",          "launcher toggle" },
    { "SUPER + A",         "controlcenter",     "controlcenter toggle" },
    { "SUPER + SHIFT + N", "dnd",               "notifications toggleDnd" },
    { "SUPER + SHIFT + F", "focus",             "focus toggle" },
    { "SUPER + COMMA",     "settings",          "settings toggle" },
    { "SUPER + L",         "lock",              "lock lock" },
    { "SUPER + V",         "clipboard",         "clipboard toggle" },
    { "SUPER + SHIFT + S", "screenshot",        "screenshot edit" },
    { "SUPER + W",         "wallpaper",         "wallpaper toggle" },
    { "SUPER + ESCAPE",    "power",             "power toggle" },
    { "SUPER + TAB",       "overview",          "overview toggle" },
    { "SUPER + N",         "workspace-new",     "workspaces create" },
    { "Print",             "screenshot",        "screenshot edit" },
    { "SHIFT + Print",     "screenshot-screen", "screenshot capture screen" },
}

local function action(name, ipc)
    if type(hl.dsp.global) == "function" then
        local ok, a = pcall(hl.dsp.global, "sxmshell:" .. name)
        if ok and a ~= nil then
            return a
        end
    end
    return hl.dsp.exec_cmd(shell .. " ipc call " .. ipc)
end

for _, s in ipairs(shortcuts) do
    try("bind " .. s[1], function()
        hl.bind(s[1], action(s[2], s[3]))
    end)
end

-- Window keys. The installer comments out the example config's binds on
-- the same keys (SUPER+Q opened the terminal there).
local terminal = "kitty"
local windowKeys = {
    { "SUPER + Q",      function() return hl.dsp.window.close() end },
    { "SUPER + O",      function() return action("overview", "overview toggle") end },
    { "SUPER + RETURN", function() return hl.dsp.exec_cmd(terminal) end },
    { "SUPER + F",      function() return hl.dsp.window.fullscreen() end },
    { "SUPER + T",      function() return hl.dsp.window.float({ action = "toggle" }) end },
}
for _, k in ipairs(windowKeys) do
    try("bind " .. k[1], function()
        hl.bind(k[1], k[2]())
    end)
end

-- hypridle: lock with SxMlock on idle and before sleep, e.g. in hypridle.conf
--   general { lock_cmd = qs -c sxmshell ipc call lock lock; before_sleep_cmd = loginctl lock-session }

-- Blur and transparency for shell surfaces. Every SxMshell layer uses the
-- namespace "sxmshell-<module>".
try("layer rule blur", function()
    hl.layer_rule({
        name         = "sxmshell-blur",
        match        = { namespace = "^sxmshell-.*$" },
        blur         = true,
        ignore_alpha = 0.3,
    })
end)

local instant = {
    "launcher", "controlcenter", "settings", "clipboard", "screenshot",
    "screenshot-countdown", "screenshot-editor", "wallpaper", "power", "updates",
    "overview", "polkit", "notifications", "menu",
}
for _, ns in ipairs(instant) do
    try("layer rule " .. ns, function()
        hl.layer_rule({
            name    = "sxmshell-noanim-" .. ns,
            match   = { namespace = "^sxmshell-" .. ns .. "$" },
            no_anim = true,
        })
    end)
end

-- Hyprland's own logo and anime wallpapers would show under the shell's.
try("misc", function()
    hl.config({ misc = { disable_hyprland_logo = true, force_default_wallpaper = 0 } })
end)

-- Files the shell writes next to hyprland.lua and then reloads Hyprland:
--   sxmshell-theme.lua     window borders, corners (and blur, when the shell
--                          applies it) in the theme's colours
--   sxmshell-monitors.lua  Settings -> Displays (screens, primary screen)
-- Until the shell has written one, there is none.
local function optional(name, what)
    try(what, function()
        package.loaded[name] = nil
        local ok, err = pcall(require, name)
        if not ok and not tostring(err):find("module '" .. name .. "' not found", 1, true) then
            error(err, 0)
        end
    end)
end
optional("sxmshell-theme", "theme")
optional("sxmshell-monitors", "displays")

if #problems > 0 then
    for _, p in ipairs(problems) do
        print("sxmshell: skipped " .. p)
    end
    -- Plain text only inside the shell's single quotes.
    local msg = (#problems .. " part(s) skipped: " .. problems[1]):gsub("[^%w%.,:_%-%+%(%) ]", " "):gsub(" +", " ")
    hl.exec_cmd("sh -c 'sleep 6; notify-send SxMshell \"" .. msg .. "\"'")
end
