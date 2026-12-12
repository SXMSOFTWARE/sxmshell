pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../core/ConfigCheck.js" as CC

// Central configuration.
//
// Lives in ~/.config/sxmshell/config.json, outside the shell's code, so it
// survives updates. Missing keys fall back to the defaults declared below,
// and the file is created with every default on first launch. Edits to the
// file are picked up live; changes made from the UI are written back.
//
// Usage from any component:   import qs.config   ...   Config.bar.height
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/sxmshell"
    readonly property string path: dir + "/config.json"
    property bool ready: false
    // config.json could not be read (a typo, a half-written file): "restored"
    // (the last good copy came back) or "defaults" (the settings in use were
    // written), and where the broken file was kept. services/Health tells
    // the user. Nothing is written while the file is being put right.
    property string recovered: ""
    property string brokenCopy: ""
    property bool _recovering: false
    property int _recoveries: 0

    readonly property alias theme: adapter.theme
    readonly property alias sound: adapter.sound
    readonly property alias tools: adapter.tools
    readonly property alias bar: adapter.bar
    readonly property alias workspaces: adapter.workspaces
    readonly property alias dock: adapter.dock
    readonly property alias launcher: adapter.launcher
    readonly property alias controlCenter: adapter.controlCenter
    readonly property alias notifications: adapter.notifications
    readonly property alias system: adapter.system
    readonly property alias calendar: adapter.calendar
    readonly property alias weather: adapter.weather
    readonly property alias nightLight: adapter.nightLight
    readonly property alias session: adapter.session
    readonly property alias idle: adapter.idle
    readonly property alias performance: adapter.performance
    readonly property alias screenshot: adapter.screenshot
    readonly property alias disks: adapter.disks
    readonly property alias focus: adapter.focus
    readonly property alias displays: adapter.displays
    readonly property alias wallpaper: adapter.wallpaper
    readonly property alias widgets: adapter.widgets
    readonly property alias identity: adapter.identity
    readonly property alias mascot: adapter.mascot
    readonly property alias layout: adapter.layout
    readonly property alias locale: adapter.locale
    readonly property alias keybinds: adapter.keybinds
    readonly property alias switcher: adapter.switcher
    readonly property alias hotCorners: adapter.hotCorners
    readonly property alias gestures: adapter.gestures
    readonly property alias windowRules: adapter.windowRules
    readonly property alias accessibility: adapter.accessibility
    readonly property alias phone: adapter.phone
    readonly property alias lyrics: adapter.lyrics
    readonly property alias timer: adapter.timer
    readonly property alias shellUpdates: adapter.shellUpdates
    readonly property alias firstRun: adapter.firstRun
    readonly property alias visualizer: adapter.visualizer

    function save() {
        saveLater.stop();
        if (!_recovering)
            file.writeAdapter();
    }

    // A daily copy put back (services/ConfigBackups.qml): nothing still
    // waiting is written over it, then the file is read again.
    signal restoreFinished(bool ok)
    function restoreFrom(copy) {
        if (restorer.running || _recovering)
            return;
        saveLater.stop();
        backupLater.stop();
        restorer.command = ["cp", "-f", copy, root.path];
        restorer.running = true;
    }
    Process {
        id: restorer
        onExited: code => {
            if (code === 0)
                file.reload();
            root.restoreFinished(code === 0);
        }
    }

    Timer {
        id: saveLater
        interval: 300
        onTriggered: if (!root._recovering)
            file.writeAdapter()
    }
    // A change still waiting when the shell quits is written then.
    Component.onDestruction: if (saveLater.running && !_recovering)
        file.writeAdapter()

    // The file as read. A good one becomes the last good copy (a little
    // later, once a run of changes settled); a broken one is kept aside and
    // replaced, once by the last good copy, after that by the settings in
    // use, so a broken backup cannot make it go round.
    function checkLoaded(text) {
        const c = CC.check(text);
        if (c === "broken") {
            _recovering = true;
            saveLater.stop();
            brokenCopy = CC.brokenName(path);
            recover.command = CC.recoverCommand(path, brokenCopy, _recoveries === 0);
            _recoveries += 1;
            recover.running = true;
            return false;
        }
        if (c === "ok")
            backupLater.restart();
        return true;
    }
    Timer {
        id: backupLater
        interval: 30000
        onTriggered: {
            backup.command = CC.backupCommand(root.path);
            backup.running = true;
        }
    }
    Process {
        id: backup
    }
    Process {
        id: recover
        stdout: StdioCollector {
            onStreamFinished: {
                const how = text.trim();
                // Not even a copy could be made: write nothing over it.
                if (how !== "restored" && how !== "defaults") {
                    root.recovered = "failed";
                    return;
                }
                root._recovering = false;
                root.recovered = how;
                // The last good copy is read again by the file watcher;
                // otherwise the settings in use go into the file.
                if (how === "defaults")
                    file.writeAdapter();
                else
                    file.reload();
            }
        }
    }

    // The layout of config.json. A file written by a newer SxMshell (after
    // going back to an older one) is read as far as this one knows it.
    readonly property int schemaVersion: 1
    readonly property bool fromNewer: adapter.schema > schemaVersion

    // Settings whose defaults changed, for a config file written before.
    function migrate() {
        if (adapter.schema > schemaVersion)
            return;
        if (adapter.workspaces.rev < 1) {
            if (adapter.workspaces.count === 6)
                adapter.workspaces.count = 5;
            adapter.workspaces.rev = 1;
        }
        // 2: no workspace limit by default (it was 10).
        if (adapter.workspaces.rev < 2) {
            if (adapter.workspaces.limit === 10)
                adapter.workspaces.limit = 0;
            adapter.workspaces.rev = 2;
        }
        if (adapter.schema < schemaVersion)
            adapter.schema = schemaVersion;
    }

    // Make sure ~/.config/sxmshell exists before the file is opened.
    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: file.path = root.path
    }

    FileView {
        id: file

        watchChanges: true
        // Not while a change of ours waits to be written: it would be lost.
        onFileChanged: if (!saveLater.running)
            reload()
        onLoaded: {
            if (root.checkLoaded(text()))
                root.migrate();
            root.ready = true;
        }
        // A slider sends a change for every step: write once it settles.
        onAdapterUpdated: saveLater.restart()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                // A new config: the welcome screen runs once.
                adapter.firstRun.done = false;
                adapter.schema = root.schemaVersion;
                writeAdapter();
            }
            root.ready = true;
        }

        JsonAdapter {
            id: adapter

            // See schemaVersion; 0 for a file from before it was written.
            property int schema: 0

            // Screen recording, colour picker, keyboard layout, staying awake,
            // low battery, profiles and game mode.
            property JsonObject tools: JsonObject {
                property string recordDirectory: "~/Videos/Recordings"
                // Record what plays (the default output's monitor).
                property bool recordAudio: true
                // Picked colours, newest first (at most 8).
                property var colors: []
                // Keyboard layout in the bar (only with more than one layout).
                property bool keyboardIndicator: true
                // Stay awake by itself while a window is fullscreen.
                property bool autoCaffeine: true
                // Low battery: a warning, then the action at the critical level.
                property int batteryWarn: 15
                property int batteryCritical: 5
                // suspend | hibernate | nothing
                property string batteryAction: "suspend"
                // A notification when a Bluetooth device's battery gets to
                // 20% and to 10% (headphones, mice, controllers).
                property bool bluetoothBatteryWarn: true
                // Game mode by itself while a game (Steam, Lutris, Heroic,
                // gamescope, Wine) is running.
                property bool autoGameMode: true
                // The active profile ("" = none): game | work | present.
                property string profile: ""
                // A snapshot (snapper or timeshift) before system updates.
                property bool snapshotBeforeUpdate: true
            }

            // Alt+Tab: the open windows, the one used last first.
            property JsonObject switcher: JsonObject {
                property bool enabled: true
                // all | workspace (this workspace) | monitor (this screen)
                property string scope: "all"
                // A live picture of each window (needs Hyprland's
                // toplevel export; off = the app's icon).
                property bool previews: true
                property bool showWorkspace: true
            }

            // Resting the pointer in a screen corner runs an action:
            // none | overview | launcher | controlcenter | notifications |
            // switcher | lock | screenshot | settings
            property JsonObject hotCorners: JsonObject {
                property bool enabled: false
                // Milliseconds the pointer must stay in the corner.
                property int delay: 250
                property string topLeft: "overview"
                property string topRight: "none"
                property string bottomLeft: "none"
                property string bottomRight: "none"
            }

            // Touchpad gestures, given to Hyprland (core/HyprExtras.js).
            property JsonObject gestures: JsonObject {
                property bool enabled: false
                // [{ fingers: 3..5, direction, action }]
                property var list: [
                    { "fingers": 3, "direction": "horizontal", "action": "workspace" },
                    { "fingers": 4, "direction": "up", "action": "overview" },
                    { "fingers": 4, "direction": "down", "action": "notifications" }
                ]
            }

            // Settings -> Windows -> Window rules, given to Hyprland:
            // [{ app, workspace (0 = any), silent, float, pin, opacity }]
            property JsonObject windowRules: JsonObject {
                property var list: []
            }

            // Settings -> Accessibility.
            property JsonObject accessibility: JsonObject {
                // Screen magnifier (Hyprland's cursor zoom): 1 = off.
                property real zoom: 1
                property real zoomStep: 0.5
                // Stronger text and outlines, opaque panels.
                property bool highContrast: false
                // No animations in the shell or in Hyprland.
                property bool reduceMotion: false
            }

            // Phone link through KDE Connect (pair the phone in the KDE
            // Connect app first).
            property JsonObject phone: JsonObject {
                property bool enabled: true
                // Start kdeconnectd with the shell: Hyprland runs no XDG
                // autostart, so nothing else would.
                property bool startDaemon: true
                // The device shown ("" = the first one that is reachable).
                property string device: ""
                property int intervalSeconds: 30
            }

            // Lyrics: a .lrc file next to the song, else lrclib.net (only
            // the artist, title, album and length are sent).
            property JsonObject lyrics: JsonObject {
                property bool enabled: true
                property bool online: true
                // The line being sung, in Cat Island and the media card.
                property bool island: true
                property bool card: true
            }

            // Timer and Pomodoro (minutes).
            property JsonObject timer: JsonObject {
                property int work: 25
                property int shortBreak: 5
                property int longBreak: 15
                // A long break after this many work rounds.
                property int every: 4
                // Start the next round by itself.
                property bool autoNext: true
                // Silent (do not disturb) during work rounds.
                property bool focusDuringWork: false
                property bool sound: true
                // The last plain timer, for the quick start button.
                property int lastMinutes: 10
            }

            // The shell's own updates from its git checkout.
            property JsonObject shellUpdates: JsonObject {
                property bool check: true
                // Install what it finds by itself (a clean fast-forward only)
                // and reload the shell, instead of waiting for a click.
                property bool auto: true
                property int intervalHours: 3
            }

            // The welcome screen: done once it was finished or skipped.
            property JsonObject firstRun: JsonObject {
                property bool done: true
            }

            // Shell sounds: a tick when the volume changes, a bell at login.
            property JsonObject sound: JsonObject {
                property bool feedback: true
                property bool welcome: true
            }
            property JsonObject theme: JsonObject {
                // crimson | ocean | emerald | violet | amber | graphite | custom
                property string preset: "crimson"
                // dark | light
                property string mode: "dark"
                // Switch dark/light by itself: off | sun (dark from sunset to
                // sunrise, at the weather location) | wallpaper (dark for a
                // dark wallpaper)
                property string autoMode: "off"
                // Hyprland window animations: smooth | snappy | bouncy |
                // slide | fade | zoom | off
                property string windowAnimations: "smooth"
                // How workspaces change: auto (the preset's) | slide |
                // vertical | fade | slidefade
                property string workspaceAnimation: "auto"
                // Window animation speed in Hyprland: 2 = twice as fast.
                property real windowAnimationSpeed: 1.0
                // Window opacity in Hyprland (1 = opaque): the focused
                // window, the others, and whether fullscreen ones stay
                // opaque. Left to the Hyprland config while both are 1 and
                // nothing is dimmed. Windows programs (Wine) stay opaque.
                property real windowOpacity: 1.0
                property real inactiveOpacity: 1.0
                property bool fullscreenOpaque: true
                // Darken windows that are not focused (0 = off, 0.6 max).
                property real dimInactive: 0
                // How panels and popups appear: auto (the motion profile's
                // slide and scale) | slide | zoom | fade
                property string popupStyle: "auto"
                // Optional hex overrides ("" = use the preset).
                property JsonObject colors: JsonObject {
                    property string primary: ""
                    property string secondary: ""
                    property string tertiary: ""
                    property string accent: ""
                    property string background: ""
                    property string surface: ""
                }
                // Corner radius of cards; panels use 1.5x, controls 0.75x.
                property real radius: 12
                // 0 = graphite surfaces, 1 = surfaces tinted with the preset.
                property real surfaceTint: 0.08
                // 0 = fully opaque panels, 1 = fully transparent.
                property real transparency: 0.12
                // solid | glass (see-through panels with a rim and a top
                // light; pair with Hyprland blur, see themes/Material.js)
                property string material: "solid"

                // Blur is drawn by Hyprland; these values are applied with
                // `hyprctl keyword` when applyCompositorBlur is true.
                property bool blur: true
                property int blurSize: 8
                property int blurPasses: 3
                property bool applyCompositorBlur: false
                // Window borders and corners in Hyprland follow the theme.
                property bool hyprlandColors: true
                // Mouse cursor: "auto" (Bibata Modern, black on dark, white on
                // light) or an installed cursor theme; size 24 | 32 | 48.
                property string cursor: "auto"
                property int cursorSize: 24
                // kitty takes the theme's colours (sxmshell-theme.conf).
                property bool terminalColors: true
                // GTK apps (Thunar…) go dark/light with the theme and take its
                // colours (gtk-3.0 / gtk-4.0 sxmshell-colors.css, gsettings).
                property bool gtkColors: true
                property real shadow: 0.3
                // Multiplier: 2 = twice as fast, 0 = no animations.
                property real animationSpeed: 1.0
                // off | calm | standard | lively (Settings -> Appearance).
                property string motion: "standard"
                property string fontFamily: "Inter"
                property string monoFamily: "JetBrains Mono"
                property string iconFamily: "Material Symbols Rounded"
                // Wallpaper used for "colours from wallpaper" ("" = ask
                // swww / hyprpaper which one is showing).
                property string wallpaper: ""
                // Where the current custom colours came from (shown in Settings).
                property string source: ""
                property real fontScale: 1.0
            }

            property JsonObject bar: JsonObject {
                property bool enabled: true
                // top | bottom
                property string position: "top"
                property int height: 36
                // Draw tray icons grey instead of in their app colours.
                property bool trayMonochrome: true
                // Floating = detached "islands" with a gap to the screen edge.
                property bool floating: true
                property int margin: 8
                // Which sections appear where is part of the layout
                // (layouts/*.json); change it with layout.overrides.bar.
                property string timeFormat: "HH:mm"
                property string dateFormat: "ddd d MMM"
                property bool showSeconds: false
                property int activeWindowMaxWidth: 320
                // Audio levels (cava) in the bar: off | playing | always.
                // On, it goes next to "media" or first on the right unless
                // the layout places "visualizer" itself.
                property string visualizer: "playing"
                property int visualizerBars: 10
                // bars | mirror | dots
                property string visualizerLook: "mirror"
                // Audio levels next to the track in Cat Island.
                property bool islandVisualizer: true
            }

            // How every audio visualizer looks (bar, Cat Island, widgets).
            property JsonObject visualizer: JsonObject {
                // theme (each place's own colour) | accent | gradient | rainbow
                property string colors: "theme"
                // A small cap above each bar that falls slowly.
                property bool peaks: false
                // How cava smooths the levels: fast | smooth | silky
                property string smoothing: "smooth"
            }

            // Settings -> Shortcuts (see core/Keybinds.js).
            property JsonObject keybinds: JsonObject {
                // action id -> keys ("SUPER + D"); "" turns the key off.
                property var keys: ({})
                // Added keys: [{ keys, action: exec | workspace | move-to-workspace, arg }]
                property var extra: []
                // Right Ctrl types what AltGr types (@ with Right Ctrl + Q).
                property bool altgrRightCtrl: true
            }

            property JsonObject workspaces: JsonObject {
                property int count: 5
                // 1: the default count went from 6 to 5 (an untouched 6 becomes 5).
                property int rev: 0
                // Super+N opens the first unused workspace, up to this many
                // (0: no limit).
                property int limit: 0
                property bool showEmpty: true
                property bool perMonitor: false
                property bool showNumbers: true
            }

            property JsonObject dock: JsonObject {
                property bool enabled: true
                // bottom | left | right
                property string position: "bottom"
                // all | primary
                property string screens: "primary"
                property bool autoHide: false
                property bool floating: true
                property int iconSize: 44
                property int spacing: 6
                property bool showRunning: true
                property bool launcherButton: true
                property list<string> pinned: ["kitty", "firefox", "org.gnome.Nautilus", "code", "spotify"]
            }

            property JsonObject launcher: JsonObject {
                // list | grid
                property string layout: "list"
                property int width: 620
                property int maxResults: 60
                property bool showRecents: true
                property bool allowCommands: true
                property string commandPrefix: ">"
                property string terminal: "kitty"
                property list<string> favorites: []
                // "?query" opens this; %s is the query.
                property string searchUrl: "https://duckduckgo.com/?q=%s"
            }

            property JsonObject controlCenter: JsonObject {
                property int width: 420
                property bool showPerformance: true
                property bool showMedia: true
                property bool showNotifications: true
            }

            property JsonObject notifications: JsonObject {
                property bool dnd: false
                // top-right | top-left | top-center | bottom-right | bottom-left
                property string position: "top-right"
                property int timeout: 6000
                property int maxHistory: 50
                property int maxPopups: 4
                // Popup cards: auto (the layout decides; Cat Island shows
                // notifications in the island instead) | on | off
                property string popups: "auto"
                property list<string> mutedApps: []
                // app name -> silent | important | hide (normal is left out)
                property var rules: ({})
                // Silent every day between two times ("HH:MM", 24 h; may
                // run past midnight). Only the start and the end act.
                property JsonObject quietHours: JsonObject {
                    property bool enabled: false
                    property string from: "22:00"
                    property string to: "07:00"
                }
            }

            property JsonObject system: JsonObject {
                // Milliseconds between CPU/RAM/temperature samples.
                property int pollInterval: 2000
                property int gpuPollInterval: 3000
                property int tempWarning: 80
                // How fixes that need root ask for the password:
                // terminal (sudo in a terminal) | dialog (pkexec, answered
                // in the shell's polkit box; only for fixes that ask
                // nothing else, so pacdiff and upgrades stay in a terminal)
                property string privileged: "terminal"
                // Pending pacman (+ AUR) updates, checked with checkupdates
                // from pacman-contrib. Never syncs the real database.
                property JsonObject updates: JsonObject {
                    property bool enabled: true
                    property int intervalMinutes: 60
                    // auto | yay | paru | none
                    property string aurHelper: "auto"
                    // Arch news (archlinux.org/feeds/news) posted since the
                    // last full upgrade, shown above the update list.
                    property bool news: true
                }
            }

            // Calendar popout (click the clock) and its weather line.
            property JsonObject calendar: JsonObject {
                property int firstDay: 1 // 0 Sunday, 1 Monday
                property bool weekNumbers: true
                // Events from .ics files: ~/.local/share/sxmshell/calendars,
                // khal / vdirsyncer folders, Evolution, and these folders.
                property bool events: true
                property list<string> eventFolders: []
            }

            // open-meteo, no key. Nothing is fetched until a location is set:
            // a city name or "lat, lon".
            property JsonObject weather: JsonObject {
                property bool enabled: true
                property string location: ""
                property string units: "metric" // or "imperial"
                property int intervalMinutes: 30
            }

            property JsonObject nightLight: JsonObject {
                property bool enabled: false
                property int temperature: 4500
            }

            // Built-in idle actions (instead of hypridle): after this many
            // minutes without input, lock, turn the screens off, sleep.
            // 0 = never. Staying awake (caffeine) and apps that ask Wayland
            // to keep the screen on (video players) hold them off.
            property JsonObject idle: JsonObject {
                property bool enabled: false
                property int lockMinutes: 10
                property int screenOffMinutes: 15
                property int suspendMinutes: 0
                // Sleep also while plugged in (else only on battery).
                property bool suspendOnPower: true
            }

            // Settings -> System -> Performance and memory (core/Perf.js).
            property JsonObject performance: JsonObject {
                // fast | balanced | low: how much is kept built ahead.
                property string memory: "balanced"
                // Seconds a closed window stays built; 0 = by memory.
                property int keepSeconds: 0
                // Nothing is sampled or animated while the screen is
                // locked or off.
                property bool pauseWhenAway: true
                // On battery: calmer motion, lighter shadows, samples
                // half as often.
                property bool batterySaver: true
            }

            property JsonObject session: JsonObject {
                // "sxmlock": the built-in lock screen (WlSessionLock + PAM).
                // "command": run lockCommand instead (e.g. hyprlock).
                property string locker: "sxmlock"
                // PAM service SxMlock authenticates against: /etc/pam.d/login
                // by default, the same stack hyprlock uses (faillock, homed,
                // fprintd if configured there).
                property string pamConfigDir: "/etc/pam.d"
                property string pamConfig: "login"
                // Seconds to wait for PAM before giving the field back.
                property int pamTimeout: 30
                property bool lockBeforeSleep: true
                // Lock as soon as the shell starts: with automatic login, the
                // lock screen is where you sign in.
                property bool lockAtStart: false
                property list<string> lockCommand: ["loginctl", "lock-session"]
                property list<string> suspendCommand: ["systemctl", "suspend"]
                property list<string> rebootCommand: ["systemctl", "reboot"]
                property list<string> poweroffCommand: ["systemctl", "poweroff"]
                // Profile photo. "" = ~/.face if there is one, "none" = no photo
                // (the cat stands in). Settings copies a chosen picture to ~/.face.
                property string avatar: ""
                // Name shown on the lock screen and in the control center.
                // "" = the full name from /etc/passwd, else the login.
                property string displayName: ""
            }

            // Super+W picker. Sets it with swww (or a running hyprpaper).
            property JsonObject wallpaper: JsonObject {
                property string folder: "~/Pictures/Wallpapers"
                // shell: the shell draws it (nothing else needed) | swww:
                // scripts/wallpaper.sh with swww/awww or hyprpaper.
                property string backend: "shell"
                // swww transition: grow (from the picked thumbnail) | fade | wipe | none
                property string transition: "grow"
                // Take the accent colors from each new wallpaper (matugen).
                property bool syncColors: false
                // A picture per workspace: { "3": path }; workspaces without
                // one show the shared wallpaper.
                property bool perWorkspace: false
                property var workspaces: ({})
                // Live wallpapers: videos (mpvpaper) and Wallpaper Engine
                // items from Steam's workshop (linux-wallpaperengine).
                property JsonObject live: JsonObject {
                    property string videoFolder: "~/Videos/Wallpapers"
                    property string workshopFolder: "~/.local/share/Steam/steamapps/workshop/content/431960"
                    property int fps: 30
                    property bool mute: true
                    // Pause while a window covers the whole screen.
                    property bool pauseHidden: true
                    // Stop the players on battery and show the item's still
                    // picture instead.
                    property bool pauseOnBattery: false
                    // Stop the players in game mode (the still picture shows),
                    // so the graphics card is the game's.
                    property bool pauseInGameMode: true
                    // What is playing ({} = a still picture); started again
                    // at login.
                    property var current: ({})
                    // Screens with their own item: { "HDMI-A-1": item }.
                    property var screens: ({})
                }
            }

            // Super+Shift+S / Print. Needs grim and slurp.
            // Focus sessions (Silent for a set time).
            // Settings -> Displays.
            property JsonObject displays: JsonObject {
                // Primary screen (a monitor name, "" = none): at 0x0, opens
                // workspace 1, X11's primary, and where shell windows go when
                // no screen has focus.
                property string primary: ""
            }

            property JsonObject focus: JsonObject {
                property int minutes: 25
                // While a session runs the bar shows only the workspaces,
                // the clock and what records or warns.
                property bool slimBar: true
            }
            property JsonObject disks: JsonObject {
                // UUIDs of disks mounted at login (Settings -> Disks).
                property var autoMount: []
            }

            property JsonObject screenshot: JsonObject {
                property string directory: "~/Pictures/Screenshots"
                // Keep a file in `directory`; off = clipboard only.
                property bool save: true
                property bool copy: true
                // Open the capture in an editor first: "" | "satty" | "swappy"
                property string editor: ""
                // Seconds to wait before capturing (0, 3, 5, 10).
                property int delay: 0
            }

            // How much SxM character is layered over the clean base:
            // off (plain UI, static logo) | subtle (default) | full
            property JsonObject identity: JsonObject {
                property string intensity: "subtle"
            }

            // The SxM cat. placement: dock | bar | island | none
            property JsonObject mascot: JsonObject {
                property bool enabled: true
                property string placement: "dock"
                // Each "cat moment" can be switched off on its own.
                property JsonObject moments: JsonObject {
                    property bool blink: true
                    property bool hover: true
                    property bool notify: true
                    property bool sleep: true
                    property bool tired: true
                    property bool loading: true
                    property bool inkLauncher: true
                }
            }

            // Overall layout. id: catisland | islands (see layouts/*.json).
            // overrides: partial layout definition merged over the chosen one,
            // e.g. { "bar": { "right": ["audio", "battery"] } }
            // auto (from LANG) | en | tr
            property JsonObject locale: JsonObject {
                property string language: "auto"
            }
            property JsonObject layout: JsonObject {
                property string id: "catisland"
                property var overrides: ({})
                // Per screen: { "HDMI-A-1": "minimal" }; others use `id`.
                property var screens: ({})
            }

            // Reserved for the desktop widget system (see WIDGET_DEVELOPMENT.md).
            property JsonObject widgets: JsonObject {
                property bool enabled: true
                // { id, widget, screen, x, y, width, height, settings }
                property var instances: []
                // Third-party widgets the user allowed: id -> "id@version:permissions".
                property var approvals: ({})
                // Lock screen: { id, widget, slot, style, opacity, settings };
                // built-in widgets only (see Widgets.js lockAllowed).
                property var lock: []
                // Where installed third-party widgets came from: id -> URL
                // (Settings -> Widgets -> Get widgets; used to update).
                property var sources: ({})
            }
        }
    }
}
