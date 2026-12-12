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

-- Keys. Each action has an id; Settings -> Shortcuts writes
-- sxmshell-binds.lua (data only: ids, keys, an argument) to change keys,
-- turn some off and add more. Keep the defaults in step with
-- core/Keybinds.js.
local function action(name, ipc)
    if type(hl.dsp.global) == "function" then
        local ok, a = pcall(hl.dsp.global, "sxmshell:" .. name)
        if ok and a ~= nil then
            return a
        end
    end
    return hl.dsp.exec_cmd(shell .. " ipc call " .. ipc)
end

local terminal = "kitty"
local defaults = {
    { "launcher",          "SUPER + SPACE",     function() return action("launcher", "launcher toggle") end },
    { "controlcenter",     "SUPER + A",         function() return action("controlcenter", "controlcenter toggle") end },
    { "processes",         "CTRL + SHIFT + ESCAPE", function() return action("processes", "controlcenter page processes") end },
    { "settings",          "SUPER + COMMA",     function() return action("settings", "settings toggle") end },
    { "lock",              "SUPER + L",         function() return action("lock", "lock lock") end },
    { "power",             "SUPER + ESCAPE",    function() return action("power", "power toggle") end },
    { "clipboard",         "SUPER + V",         function() return action("clipboard", "clipboard toggle") end },
    { "screenshot",        "SUPER + SHIFT + S", function() return action("screenshot", "screenshot edit") end },
    { "screenshot-print",  "Print",             function() return action("screenshot", "screenshot edit") end },
    { "screenshot-screen", "SHIFT + Print",     function() return action("screenshot-screen", "screenshot capture screen") end },
    { "record",           "SUPER + SHIFT + R",  function() return action("record", "record toggle") end },
    { "colorpicker",      "SUPER + SHIFT + C",  function() return action("colorpicker", "tools colorpicker") end },
    { "ocr",              "SUPER + SHIFT + T",  function() return action("ocr", "tools ocr") end },
    { "caffeine",         "SUPER + SHIFT + A",  function() return action("caffeine", "tools caffeine") end },
    { "gamemode",         "SUPER + SHIFT + G",  function() return action("gamemode", "tools gamemode") end },
    { "keyboard-next",    "SUPER + ALT + SPACE", function() return action("keyboard-next", "tools keyboard") end },
    { "wallpaper",         "SUPER + W",         function() return action("wallpaper", "wallpaper toggle") end },
    { "overview",          "SUPER + TAB",       function() return action("overview", "overview toggle") end },
    { "overview-2",        "SUPER + O",         function() return action("overview", "overview toggle") end },
    { "shortcuts",         "SUPER + SLASH",     function() return action("shortcuts", "shortcuts toggle") end },
    { "shortcuts-2",       "SUPER + F1",        function() return action("shortcuts", "shortcuts toggle") end },
    { "switcher",          "ALT + TAB",         function() return action("switcher", "switcher next") end },
    { "switcher-back",     "ALT + SHIFT + TAB", function() return action("switcher-back", "switcher previous") end },
    { "zoom-in",           "SUPER + EQUAL",     function() return action("zoom-in", "zoom zoomIn") end },
    { "zoom-out",          "SUPER + MINUS",     function() return action("zoom-out", "zoom zoomOut") end },
    { "workspace-new",     "SUPER + N",         function() return action("workspace-new", "workspaces create") end },
    { "dnd",               "SUPER + SHIFT + N", function() return action("dnd", "notifications toggleDnd") end },
    { "focus",             "SUPER + SHIFT + F", function() return action("focus", "focus toggle") end },
    { "cellar",            "SUPER + SHIFT + W", function() return action("cellar", "cellar toggle") end },
    { "close",             "SUPER + Q",         function() return hl.dsp.window.close() end },
    { "terminal",          "SUPER + RETURN",    function() return hl.dsp.exec_cmd(terminal) end },
    { "fullscreen",        "SUPER + F",         function() return hl.dsp.window.fullscreen({ mode = "maximized" }) end },
    { "fullscreen-full",   "SUPER + CTRL + F",  function() return hl.dsp.window.fullscreen({ mode = "fullscreen" }) end },
    { "float",             "SUPER + T",         function() return hl.dsp.window.float({ action = "toggle" }) end },
    { "monitor-next",      "SUPER + M",         function() return hl.dsp.window.move({ monitor = "+1" }) end },
}

-- Actions for keys added in Settings, each taking its argument.
local extras = {
    exec = function(arg) return hl.dsp.exec_cmd(arg) end,
    workspace = function(arg) return hl.dsp.focus({ workspace = tonumber(arg), on_current_monitor = true }) end,
    ["move-to-workspace"] = function(arg) return hl.dsp.window.move({ workspace = tonumber(arg), follow = false }) end,
}

local user = { keys = {}, extra = {}, altgr_right_ctrl = true, workspace_keys = true }
try("shortcuts", function()
    package.loaded["sxmshell-binds"] = nil
    local ok, data = pcall(require, "sxmshell-binds")
    if not ok then
        if tostring(data):find("module 'sxmshell-binds' not found", 1, true) then
            return
        end
        error(data, 0)
    end
    if type(data) == "table" then
        user.keys = type(data.keys) == "table" and data.keys or {}
        user.extra = type(data.extra) == "table" and data.extra or {}
        user.altgr_right_ctrl = data.altgr_right_ctrl ~= false
        user.workspace_keys = data.workspace_keys ~= false
    end
end)

local function bind(keys, make)
    try("bind " .. keys, function()
        -- Replace whatever was bound on these keys before (the example
        -- config's SUPER+M ends the session).
        if type(hl.unbind) == "function" then
            pcall(hl.unbind, keys)
        end
        hl.bind(keys, make())
    end)
end

-- Workspaces: Super+1..9 and 0 (10) show that workspace on this monitor,
-- empty or not; Super+Shift+number sends the window there. Next/previous
-- (Super+Ctrl+arrows, Super+scroll) count empty ones too, so going on past
-- the last opens a new one. Replaces the example config's binds.
if user.workspace_keys then
    for i = 1, 10 do
        local key = tostring(i % 10)
        bind("SUPER + " .. key, function() return hl.dsp.focus({ workspace = i, on_current_monitor = true }) end)
        bind("SUPER + SHIFT + " .. key, function() return hl.dsp.window.move({ workspace = i }) end)
    end
    for _, k in ipairs({ { "SUPER + CTRL + RIGHT", "r+1" }, { "SUPER + CTRL + LEFT", "r-1" }, { "SUPER + mouse_down", "r+1" }, { "SUPER + mouse_up", "r-1" } }) do
        bind(k[1], function() return hl.dsp.focus({ workspace = k[2] }) end)
    end
end

for _, d in ipairs(defaults) do
    local keys = d[2]
    if type(user.keys[d[1]]) == "string" then
        keys = user.keys[d[1]]
    end
    if keys ~= "" then
        bind(keys, d[3])
    end
end
for _, e in ipairs(user.extra) do
    if type(e) == "table" and type(e.keys) == "string" and e.keys ~= "" and extras[e.action] then
        local arg = tostring(e.arg or "")
        bind(e.keys, function() return extras[e.action](arg) end)
    end
end

-- Alt+Tab: letting go of Alt goes to the picked window (the switcher also
-- sees the key itself once it has the keyboard; this covers a quick tap).
if not (type(user.keys["switcher"]) == "string" and user.keys["switcher"] == "") then
    try("switcher release", function()
        hl.bind("ALT + ALT_L", action("switcher-commit", "switcher commit"), { release = true })
    end)
end

-- Right Ctrl types what AltGr types (@ with Right Ctrl + Q on a Turkish
-- keyboard), added to the keyboard options already set.
if user.altgr_right_ctrl then
    try("right ctrl as altgr", function()
        local cur = ""
        if type(hl.get_config) == "function" then
            local ok, v = pcall(hl.get_config, "input:kb_options")
            if ok and type(v) == "string" then
                cur = v
            end
        end
        if not ("," .. cur .. ","):find(",lv3:switch,", 1, true) then
            hl.config({ input = { kb_options = cur == "" and "lv3:switch" or cur .. ",lv3:switch" } })
        end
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
    "screenshot-countdown", "screenshot-editor", "record-picker", "wallpaper", "power", "updates",
    "overview", "polkit", "notifications", "menu", "widget-customize",
    "switcher", "welcome", "shortcuts",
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

-- Settings -> Windows and Accessibility: touchpad gestures, window rules
-- and the magnifier, as data in sxmshell-extras.lua (core/HyprExtras.js).
local shell_actions = { overview = true, launcher = true, controlcenter = true, notifications = true, switcher = true, lock = true }
local ipc_for = { overview = "overview toggle", launcher = "launcher toggle", controlcenter = "controlcenter toggle",
    notifications = "notifications toggle", switcher = "switcher next", lock = "lock lock" }
local function gesture_action(name)
    if name == "workspace" then
        return "workspace"
    elseif shell_actions[name] then
        return action(name, ipc_for[name])
    elseif name == "close" then
        return hl.dsp.window.close()
    elseif name == "fullscreen" then
        return hl.dsp.window.fullscreen({ mode = "fullscreen" })
    elseif name == "float" then
        return hl.dsp.window.float({ action = "toggle" })
    end
    return nil
end
try("extras", function()
    package.loaded["sxmshell-extras"] = nil
    local ok, data = pcall(require, "sxmshell-extras")
    if not ok then
        if tostring(data):find("module 'sxmshell-extras' not found", 1, true) then
            return
        end
        error(data, 0)
    end
    if type(data) ~= "table" then
        return
    end
    if type(data.zoom) == "number" then
        try("magnifier", function()
            hl.config({ cursor = { zoom_factor = data.zoom } })
        end)
    end
    for i, g in ipairs(type(data.gestures) == "table" and data.gestures or {}) do
        try("gesture " .. tostring(g.fingers) .. " " .. tostring(g.direction), function()
            if type(hl.gesture) ~= "function" then
                error("this Hyprland has no hl.gesture", 0)
            end
            local a = gesture_action(g.action)
            if a ~= nil then
                hl.gesture({ fingers = g.fingers, direction = g.direction, action = a })
            end
        end)
    end
    for i, r in ipairs(type(data.rules) == "table" and data.rules or {}) do
        try("window rule " .. tostring(r.class), function()
            if type(hl.window_rule) ~= "function" then
                error("this Hyprland has no hl.window_rule", 0)
            end
            local rule = { name = "sxmshell-rule-" .. i, match = { class = r.class } }
            if type(r.workspace) == "number" and r.workspace > 0 then
                rule.workspace = tostring(r.workspace) .. (r.silent and " silent" or "")
            end
            if r.float then
                rule.float = true
            end
            if r.pin then
                rule.pin = true
            end
            if type(r.opacity) == "number" and r.opacity < 1 then
                rule.opacity = tostring(r.opacity)
            end
            hl.window_rule(rule)
        end)
    end
end)

-- Windows programs (Wine, SxMcellar): their fades, drag images and splash
-- screens are short-lived see-through windows. Hyprland's open and close
-- animations, shadows and blur behind them left dark edges and ghosts.
-- They stay tiled: floating, Wine sized them over the bar and the dock.
try("window rule wine", function()
    if type(hl.window_rule) ~= "function" then
        error("this Hyprland has no hl.window_rule", 0)
    end
    hl.window_rule({
        name      = "sxmshell-wine",
        match     = { class = "^(.*\\.[Ee][Xx][Ee])$" },
        no_anim   = true,
        no_blur   = true,
        no_shadow = true,
    })
end)

-- FL Studio's main window asks to be fullscreen. Turned down, Wine stops
-- following where the window really is and clicks land off the pointer;
-- told it is fullscreen while it stays tiled, Wine follows again.
try("window rule fl studio", function()
    hl.window_rule({
        name             = "sxmshell-fl-studio",
        match            = { class = "^([Ff][Ll](64)?\\.[Ee][Xx][Ee])$", title = "^(.*FL Studio.*)$" },
        fullscreen_state = "0 2",
    })
end)

-- FL Studio's untitled windows are its web panels (FL Cloud, sounds,
-- plugin pages), which Wine's Edge draws as an empty white window. They go
-- straight to SxMcellar's hidden workspace when they open, so they never
-- flash on screen; SxMcellar brings one back if it gets a title.
try("window rule fl studio blank", function()
    hl.window_rule({
        name      = "sxmshell-fl-studio-blank",
        match     = { class = "^([Ff][Ll](64)?\\.[Ee][Xx][Ee])$", title = "^$" },
        workspace = "special:sxmcellar silent",
    })
end)

if #problems > 0 then
    for _, p in ipairs(problems) do
        print("sxmshell: skipped " .. p)
    end
    -- Plain text only inside the shell's single quotes.
    local msg = (#problems .. " part(s) skipped: " .. problems[1]):gsub("[^%w%.,:_%-%+%(%) ]", " "):gsub(" +", " ")
    hl.exec_cmd("sh -c 'sleep 6; notify-send SxMshell \"" .. msg .. "\"'")
end
