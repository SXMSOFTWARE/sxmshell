pragma Singleton
import QtQuick
// Canned command output for the preview. Keys are matched against the
// joined command line (substring match, first hit wins).
QtObject {
    property var outputs: [
        { match: "widget-catalog.sh", out: "$CATALOG" },
        { match: "sxm-report.py", delay: 400, out: "saved\t/home/sxm/.cache/sxmshell/reports/sxmshell-report-20261212-101500.txt\t48213\ncopied\t1\n" },
        { match: "sxmshell-doctor.sh --plain", out: "ok\tqs\tquickshell 0.2.1\nok\thyprctl\tHyprland 0.53\nwarn\tcava\taudio visualizer off (pacman -S cava)\nfail\tconfig.json\tnot valid JSON\n", code: 2 },
        { match: "config.json.broken-", out: "restored\n" },
        { match: "hyprctl -j monitors all", out: '[{"id":0,"name":"eDP-1","description":"BOE 0x0BCA","width":2880,"height":1800,"refreshRate":120.0,"x":0,"y":0,"scale":1.5,"transform":0,"disabled":false,"vrr":true,"availableModes":["2880x1800@120.00Hz","2880x1800@60.00Hz","1920x1200@60.00Hz","1280x800@59.91Hz"]},{"id":1,"name":"HDMI-A-1","description":"Dell Inc. DELL U2720Q","width":3840,"height":2160,"refreshRate":59.997,"x":1920,"y":0,"scale":2,"transform":0,"disabled":false,"vrr":false,"availableModes":["3840x2160@60.00Hz","2560x1440@59.95Hz","1920x1080@60.00Hz"]}]' },
        { match: ": switcher", out: '[{"address":"0x1","mapped":true,"hidden":false,"at":[12,52],"size":[940,1016],"workspace":{"id":2},"monitor":0,"class":"kitty","title":"nvim shell.qml","focusHistoryID":1},{"address":"0x2","mapped":true,"hidden":false,"at":[968,52],"size":[940,1016],"workspace":{"id":2},"monitor":0,"class":"firefox","title":"Arch Wiki","focusHistoryID":0},{"address":"0x3","mapped":true,"hidden":false,"at":[12,52],"size":[1896,1016],"workspace":{"id":1},"monitor":0,"class":"code","title":"sxmshell","focusHistoryID":3},{"address":"0x4","mapped":true,"hidden":false,"at":[12,52],"size":[1896,1016],"workspace":{"id":3},"monitor":0,"class":"spotify","title":"Spotify","focusHistoryID":4},{"address":"0x5","mapped":true,"hidden":false,"at":[12,52],"size":[620,1016],"workspace":{"id":5},"monitor":0,"class":"discord","title":"Discord","focusHistoryID":5}]\u001e{"id":2,"monitorID":0}' },
        { match: "gpu-status.sh", out: "gpu\t0000:01:00.0\t0x10de\tnvidia\tNVIDIA Corporation GA107 [GeForce RTX 3050 6GB]\ncard\tnvidia\nlockdown\tnone\nsecureboot\t0\nnvidia\t1\n" },
        { match: "phone.sh list", out: "dev\t4d1a9c_pixel\tPixel 8\t1\t1\t76\t1\ndev\t77aa01_tab\tGalaxy Tab\t1\t0\t-1\t0\n" },
        { match: "phone.sh", out: "" },
        { match: "self-update.sh check", out: "remote https://github.com/SXMSOFTWARE/sxmshell.git\nofficial 1\nsigned off\nbranch main\nhead 5c49a59aa0b1c2d3\nbehind 3\nahead 0\ndirty 0\nlog Alt+Tab window switcher\nlog Lyrics in Cat Island\nlog Hot corners\n" },
        { match: "self-update.sh apply", out: "updated 5c49a59..9e8d7c6\n" },
        { match: "lrclib.net/api/get", out: '{"syncedLyrics":"[00:01.00]Waiting in a car\\n[00:05.00]Waiting for a ride in the dark\\n[01:30.00]The night city grows\\n[01:36.00]Look and see her eyes, they glow\\n[01:42.00]Waiting in a car","plainLyrics":"Waiting in a car","instrumental":false}' },
        { match: "hyprctl -j clients; printf '\\036'; hyprctl -j monitors; : overview", out: '[{"address":"0x1","mapped":true,"hidden":false,"at":[12,52],"size":[940,1016],"workspace":{"id":2},"monitor":0,"class":"kitty","title":"nvim shell.qml","focusHistoryID":1},{"address":"0x2","mapped":true,"hidden":false,"at":[968,52],"size":[940,1016],"workspace":{"id":2},"monitor":0,"class":"firefox","title":"Arch Wiki","focusHistoryID":0},{"address":"0x3","mapped":true,"hidden":false,"at":[12,52],"size":[1896,1016],"workspace":{"id":1},"monitor":0,"class":"code","title":"sxmshell","focusHistoryID":3},{"address":"0x4","mapped":true,"hidden":false,"at":[12,52],"size":[1896,1016],"workspace":{"id":3},"monitor":0,"class":"spotify","title":"Spotify","focusHistoryID":4},{"address":"0x5","mapped":true,"hidden":false,"at":[12,52],"size":[620,1016],"workspace":{"id":5},"monitor":0,"class":"discord","title":"Discord","focusHistoryID":5},{"address":"0x6","mapped":true,"hidden":false,"at":[640,52],"size":[1268,1016],"workspace":{"id":5},"monitor":0,"class":"org.gnome.Nautilus","title":"Files","focusHistoryID":6}]\u001e[{"id":0,"name":"eDP-1","x":0,"y":0,"width":1920,"height":1080,"scale":1,"transform":0,"focused":true,"activeWorkspace":{"id":2}}]' },
        { match: "fd -i --max-results", out: "/home/sxm/Documents/notes.md\n/home/sxm/Documents/notes-arch-install.md\n/home/sxm/projects/sxmshell/docs/notes/\n" },
        { match: "echo '#orphans'", out: "#orphans\ngtk2\npython-setuptools-scm\nlib32-libva\n#cache\n4.2G\t/var/cache/pacman/pkg\n#cacheclean\n==> finished dry run: 37 candidates (disk space saved: 1.32 GiB)\n#failed\nbluetooth-autoconnect.service loaded failed failed Bluetooth autoconnect\n#userfailed\n#pacnew\n/etc/pacman.d/mirrorlist.pacnew\n" },
        { match: "hyprctl -j clients", out: '[{"mapped":true,"hidden":false,"at":[40,60],"size":[1000,720],"workspace":{"id":2},"title":"kitty"},{"mapped":true,"hidden":false,"at":[1080,60],"size":[800,960],"workspace":{"id":2},"title":"Firefox"},{"mapped":true,"hidden":false,"at":[0,0],"size":[10,10],"workspace":{"id":4},"title":"elsewhere"}]\u001e[{"name":"eDP-1","focused":true,"activeWorkspace":{"id":2},"specialWorkspace":{"id":0}}]' },
        { match: "live-catalog.sh", out: "#have mpvpaper\n#have linux-wallpaperengine\n#video /home/sxm/Videos/Wallpapers/harbour-night.webm\n#video /home/sxm/Videos/Wallpapers/rain-on-glass.mp4\n#we $REPO/tests/preview/fixtures/workshop/2001\n{\"title\":\"Slow nebula\",\"type\":\"video\",\"file\":\"nebula.mp4\",\"preview\":\"preview.jpg\"}\n#we $REPO/tests/preview/fixtures/workshop/2002\n{\"title\":\"Koi pond\",\"type\":\"scene\",\"file\":\"scene.json\",\"preview\":\"preview.jpg\"}\n#we $REPO/tests/preview/fixtures/workshop/2003\n{\"title\":\"Clock face\",\"type\":\"web\",\"file\":\"index.html\"}\n#we $REPO/tests/preview/fixtures/workshop/2004\n{\"title\":\"Desktop game\",\"type\":\"application\",\"file\":\"game.exe\"}\n" },
        { match: "cat -- /home/sxm/Downloads/harbour.json", out: '{"sxmshellTheme":1,"name":"Harbour","theme":{"mode":"light","material":"glass","radius":18,"blurSize":99,"colors":{"primary":"#2f6f8f","accent":"#e07a3f"},"wallpaper":"/etc/passwd"}}' },
        { match: "-maxdepth 1 -name '*.json'", out: "/home/sxm/.local/share/sxmshell/themes/dusk.json\n/home/sxm/.local/share/sxmshell/themes/harbour.json\n" },
        { match: "widget-install.sh", out: "#installed org.example.weatherpro /home/sxm/.local/share/sxmshell/widgets/org.example.weatherpro\n#error org.sxmshell.clock: built-in names are reserved\n" },
        { match: "widget-remove.sh", out: "" },
        { match: "live-thumbs.sh", out: "#thumb /home/sxm/.cache/sxmshell/live-thumbs/a.jpg\n" },
        { match: "wallpaper.sh", out: "" },
        { match: "screenshot.sh", out: "/home/sxm/Pictures/Screenshots/Screenshot_2026-12-09_14-30-00.png\n" },
        { match: "cliphist list", out: "44\thttps://archlinux.org/news/\n43\tsudo pacman -Syu --needed linux linux-headers\n42\t#dc143c\n41\t[[ binary data 118 KiB png 1920x1080 ]]\n40\t~/.config/hypr/hyprland.conf\n39\tToplantı 14:30'a alındı, odada görüşürüz.\n38\tbind = SUPER, V, global, sxmshell:clipboard\n37\t[[ binary data 31 KiB jpeg 640x640 ]]\n36\tsystemctl --user restart pipewire\n" },
        { match: "| cliphist decode sh 43\t", out: "sudo pacman -Syu --needed linux linux-headers" },
        { match: "cliphist decode > ", out: "$REPO/tests/preview/fixtures/clipboard/41.png\n$REPO/tests/preview/fixtures/clipboard/37.jpeg\n" },
        { match: "find-cpu-temp.sh", out: "" },
        { match: "gpu-detect.sh", out: "vendor=none\n" },
        { match: "nvidia-smi --query-gpu", out: "37, 61, 2048, 6144\n" },
        { match: "pgrep -x hypridle", out: "", code: 1 },
        { match: "nmcli monitor", persistent: true, out: "" },
        { match: "nmcli device wifi rescan", delay: 500, out: "" },
        { match: "nmcli device wifi connect TurkTelekom_ZT8E1 password", out: "", err: "Error: 802-11-wireless-security.key-mgmt: property is missing.\n", code: 4 },
        { match: "nmcli device wifi connect Komsu-Net password", out: "", err: "Error: Connection activation failed: Secrets were required, but not provided.\n", code: 4 },
        { match: "nmcli connection ", out: "" },
        { match: "sxm-top.py kill", out: "" },
        { match: "sxm-top.py --interval", persistent: true, out: '{"cpu":[{"pid":4242,"start":9001,"name":"blender","cpu":0.47,"rss":1932735283,"own":true},{"pid":1337,"start":120,"name":"firefox","cpu":0.12,"rss":1288490188,"own":true},{"pid":612,"start":40,"name":"Xwayland","cpu":0.03,"rss":104857600,"own":false}],"mem":[{"pid":4242,"start":9001,"name":"blender","cpu":0.47,"rss":1932735283,"own":true},{"pid":1337,"start":120,"name":"firefox","cpu":0.12,"rss":1288490188,"own":true},{"pid":901,"start":55,"name":"postgres","cpu":0,"rss":402653184,"own":false}]}' },
        { match: "gdbus monitor --session --dest org.kde.kdeconnect", persistent: true, out: "" },
        { match: "nmcli radio wifi;", out: "#radio\nenabled\n#dev\nwifi:connected:SxM-Home 5G\nethernet:unavailable:\nloopback:connected (externally):lo\n#wifi\n*:SxM-Home 5G:86:WPA2\n :SxM-Home:71:WPA2\n :Kafe\\: Misafir:54:\n :TurkTelekom_ZT8E1:38:WPA2 WPA3\n :Komsu-Net:22:WPA2\n#saved\nSxM-Home 5G:802-11-wireless\nSxM-Home:802-11-wireless\nlo:loopback\n" },
        { match: "-name cursors", out: "/usr/share/icons/Adwaita/cursors\n/usr/share/icons/Bibata-Modern-Classic/cursors\n/usr/share/icons/Bibata-Modern-Ice/cursors\n" },
        { match: "brightness.sh", out: "#detect\nDisplay 1\n   I2C bus:          /dev/i2c-4\n   DRM connector:    card1-HDMI-A-1\n   Monitor:          DEL:DELL U2720Q:AB12\n\n#vcp 4\nVCP 10 C 35 100\n#backlight\nintel_backlight,backlight,72000,60%,120000\n" },
        { match: "brightnessctl -m", out: "intel_backlight,backlight,72000,60%,120000\n" },
        { match: "hyprsunset", persistent: true, out: "" },
        { match: "hyprctl devices -j", out: '{"mice":[],"keyboards":[{"name":"power-button","layout":"us","active_keymap":"English (US)","main":false},{"name":"at-translated-set-2-keyboard","layout":"tr,us","variant":",","active_keymap":"Turkish","main":true}]}' },
        { match: "systemd-inhibit", persistent: true, out: "" },
        { match: "record.sh", persistent: true, out: "#recording\n" },
        { match: "ocr.sh", out: "Merhaba dünya\nSxMshell\n" },
        { match: "command -v mullvad", out: "#p mullvad\nConnected to se-got-wg-001 in Gothenburg, Sweden\n#c 0\n#p tailscale\nTailscale is stopped.\n#c 1\n#nm\nWork VPN:vpn:no\nwg-home:wireguard:no\nSxM-Home 5G:802-11-wireless:yes\n" },
        { match: "settings/pages", out: 'AppearancePage.qml:        title: I18n.t("Color")\nAppearancePage.qml:            label: I18n.t("Mouse cursor")\nAppearancePage.qml:            label: I18n.t("Window animations")\nSystemPage.qml:        title: I18n.t("Sounds")\nSystemPage.qml:            label: I18n.t("Volume change sound")\nSystemPage.qml:            label: I18n.t("Record sound")\n' },
        { match: "pgrep -x gamescope", code: 1, out: "" },
        { match: "hyprpicker", out: "#dc143c\n" },
        { match: "exec cava -p", persistent: true, out: "37;51;64;73;76;73;63;49;35;22;15;16;24;38;56;73;86;92;91;81;66;49;32;19;13;13;18;27;38;46;51;52;48;40;31;21;13;8;5;5;6;9;11;13;14;13;11;9;\n" },
        { match: "mkdir", out: "" },
        { match: "uname -r", out: "6.12.4-arch1-1\nsxm-thinkpad\nID=arch\nPRETTY_NAME=\"Arch Linux\"\n1184\n" },
        { match: "name=Ankara", delay: 600, out: '{"results":[{"name":"Ankara","latitude":39.93336,"longitude":32.85974}]}' },
        { match: "name=Istanbul", delay: 600, out: '{"results":[{"name":"Istanbul","latitude":41.01384,"longitude":28.94966}]}' },
        { match: "matugen image /missing", missing: true, out: "" },
        { match: "geocoding-api.open-meteo.com", out: '{"results":[{"name":"Istanbul","latitude":41.01384,"longitude":28.94966}]}' },
        { match: "api.open-meteo.com/v1/forecast", out: '{"current":{"temperature_2m":7.4,"apparent_temperature":4.9,"weather_code":2,"is_day":0,"wind_speed_10m":12.1},"current_units":{"temperature_2m":"°C","wind_speed_10m":"km/h"},"daily":{"time":["2026-12-09","2026-12-10","2026-12-11","2026-12-12"],"weather_code":[2,61,3,0],"temperature_2m_max":[9.8,8.1,7.2,10.4],"temperature_2m_min":[4.1,5.0,3.3,2.9],"precipitation_probability_max":[10,85,30,0]}}' },
        { match: "swww query", out: "eDP-1: 1920x1080, scale: 1, currently displaying: image: /home/sxm/Pictures/dunes.jpg\n" },
        { match: "matugen image", out: '{"colors":{"dark":{"primary":"#e9b98c","secondary":"#dcc2ab","tertiary":"#b8cea1","surface":"#19120c"},"light":{"primary":"#805533","secondary":"#735a43","tertiary":"#56643f","surface":"#fff8f5"}}}' },
        { match: "fixtures/pictures/avatar.png", out: "yes\n" },
        { match: "getent passwd", out: "sxm:x:1000:1000:Deniz Kaya,,,:/home/sxm:/bin/zsh\n" },
        { match: "-maxdepth 2 -type f", out: "1700000600 $REPO/tests/preview/fixtures/pictures/dunes.jpg\n1700000500 $REPO/tests/preview/fixtures/pictures/lake.jpg\n1700000400 $REPO/tests/preview/fixtures/pictures/fern.jpg\n1700000300 $REPO/tests/preview/fixtures/pictures/sunset.jpg\n1700000200 $REPO/tests/preview/fixtures/pictures/nebula.jpg\n1700000100 $REPO/tests/preview/fixtures/pictures/concrete.jpg\n1700000050 $REPO/tests/preview/fixtures/pictures/avatar.png\n" },
        { match: "archlinux.org/feeds/news", out: '<rss><channel><item><title>Manual intervention: pipewire 1.4 drops the session-manager split</title><link>https://archlinux.org/news/pipewire-14-manual-intervention/</link><pubDate>Fri, 05 Dec 2026 10:00:00 +0000</pubDate></item><item><title>Hyprland 0.46 moves to aquamarine 0.6</title><link>https://archlinux.org/news/hyprland-046/</link><pubDate>Wed, 03 Dec 2026 09:00:00 +0000</pubDate></item><item><title>Old news before the last upgrade</title><link>https://archlinux.org/news/old/</link><pubDate>Mon, 10 Nov 2026 09:00:00 +0000</pubDate></item></channel></rss>\u001e[2026-12-01T21:05:10+0300] [PACMAN] starting full system upgrade\n' },
        { match: "command -v paru", out: "/usr/bin/yay\n" },
        { match: "checkupdates", out: "linux 6.12.3.arch1-1 -> 6.12.4.arch1-1\nlinux-headers 6.12.3.arch1-1 -> 6.12.4.arch1-1\nmesa 1:24.2.7-1 -> 1:24.3.1-1\nhyprland 0.45.2-1 -> 0.46.0-1\nquickshell 0.1.0-3 -> 0.1.0-4\nfirefox 133.0-1 -> 133.0.3-1\npipewire 1:1.2.6-1 -> 1:1.2.7-1\nsystemd 256.8-1 -> 257-1\nvulkan-radeon 1:24.2.7-1 -> 1:24.3.1-1\n#aur\nyay 12.4.1-1 -> 12.4.2-1\nvesktop-bin 1.5.3-1 -> 1.5.4-1\nspotify 1:1.2.50-1 -> 1:1.2.52-1\n" }
    ]
    function lookup(cmd) {
        const line = (cmd || []).join(" ");
        for (const o of outputs)
            if (line.indexOf(o.match) >= 0)
                return o;
        return null;
    }
}
