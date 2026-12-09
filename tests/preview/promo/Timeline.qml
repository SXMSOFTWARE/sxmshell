pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import qs.config
import qs.core
import qs.components.mascot
import qs.services
import qs.themes

// The promo video's script. Steps are in promo time (ms); Theme.hold()
// stretches them by SXM_TIME_SCALE so they stay in sync with the slowed
// animations while promo.py records.
Item {
    id: root

    property var desktop: null

    readonly property int duration: 55000
    property string caption: ""
    property int stepIndex: 0

    function launcher() {
        return StubDesktop.windowByNamespace("sxmshell-launcher");
    }
    function island() {
        return StubDesktop.windowByNamespace("sxmshell-island");
    }
    function type(text, at) {
        const out = [];
        for (let i = 1; i <= text.length; i++)
            out.push({ at: at + i * 230, run: () => root.launcher().query = text.substring(0, i) });
        return out;
    }

    readonly property var steps: [
        { at: 0, run: () => { title.shown = true; } },
        { at: 1100, run: () => title.cat.blink() },
        { at: 1700, run: () => title.cat.twitchEar("left") },
        { at: 2300, run: () => title.cat.drip() },
        { at: 3000, run: () => title.cat.twitchEar("right") },
        { at: 3600, run: () => { title.shown = false; root.caption = "Kedi Adası: SxM'in kendi yerleşimi"; } },
        { at: 4600, run: () => { zoom.target = Qt.rect(736, 990, 150, 90); zoom.label = "Dock'taki kedi = uygulama başlatıcı"; zoom.shown = true; } },
        { at: 5400, run: () => CatMoments.blinkNow() },
        { at: 6100, run: () => CatMoments.twitch() },
        { at: 6800, run: () => CatMoments.blinkNow() },
        { at: 7300, run: () => zoom.shown = false },
        { at: 7700, run: () => root.caption = "Bildirim gelince kedi köşeden bakar" },
        { at: 8100, run: () => StubDesktop.notify({ appName: "Discord", appIcon: "discord", summary: "Ece", body: "Akşam oyuna var mısın? 🎮" }) },
        { at: 9100, run: () => StubDesktop.notify({ appName: "Spotify", appIcon: "spotify", summary: "Yeni çalma listesi", body: "Haftalık keşif hazır" }) },
        { at: 12500, run: () => { root.caption = "Ada şekil değiştirir: müzik"; Mpris.player.isPlaying = true; } },
        { at: 14000, run: () => root.island().expanded = true },
        { at: 16200, run: () => root.island().expanded = false },
        { at: 16800, run: () => root.caption = "Ses ve parlaklık da adada" },
        { at: 17200, run: () => Audio.setVolume(0.35) },
        { at: 18000, run: () => Audio.setVolume(0.8) },
        { at: 19000, run: () => Brightness.value = 0.45 },
        { at: 20400, run: () => { root.caption = "Kontrol merkezi: önce sistemin kendisi"; ShellState.toggleControlCenter("main"); } },
        { at: 22600, run: () => { ShellState.closeAll(); Config.weather.location = "Istanbul"; root.caption = "Saate tıkla: takvim ve hava durumu"; ShellState.toggleCalendar(); } },
        { at: 25000, run: () => { root.caption = "Ayarlar: Super + ,"; ShellState.openSettings("appearance"); } },
        { at: 26600, run: () => ShellState.settingsPage = "layout" },
        { at: 27800, run: () => { root.caption = "Yerleşimi canlı değiştir: Minimal"; Config.layout.id = "minimal"; } },
        { at: 29400, run: () => { root.caption = "…ve geri Kedi Adası"; Config.layout.id = "catisland"; } },
        { at: 30600, run: () => { root.caption = "Tek vurgu rengi, grafit yüzeyler"; ShellState.settingsPage = "appearance"; } },
        { at: 31200, run: () => Config.theme.preset = "ocean" },
        { at: 32200, run: () => Config.theme.preset = "emerald" },
        { at: 33200, run: () => Config.theme.mode = "light" },
        { at: 34400, run: () => { Config.theme.mode = "dark"; Config.theme.preset = "crimson"; } },
        { at: 35200, run: () => { ShellState.closeAll(); ShellState.settingsOpen = false; Config.identity.intensity = "full"; root.caption = "Tam kimlik: mürekkep gibi açılan başlatıcı"; } },
        { at: 36000, run: () => ShellState.launcherOpen = true }
    ].concat(type("firefox", 37000)).concat([
        { at: 39400, run: () => { ShellState.launcherOpen = false; Config.identity.intensity = "subtle"; } },
        { at: 39800, run: () => { root.caption = "SxMlock: Super + L, şifre doğrudan PAM'e"; Session.lock(); } },
        { at: 42600, run: () => { ShellState.locked = false; } },
        { at: 43200, run: () => { root.caption = "Rahatsız Etme açıkken kedi uyur"; Notifications.toggleDnd(); zoom.target = Qt.rect(736, 990, 150, 90); zoom.label = "Zzz…"; zoom.shown = true; } },
        { at: 46200, run: () => { zoom.shown = false; Notifications.toggleDnd(); } },
        { at: 46600, run: () => { root.caption = "Kedinin ruh halleri"; moods.shown = true; } },
        { at: 47600, run: () => moods.everyone(m => m.blink()) },
        { at: 48400, run: () => moods.everyone(m => m.twitchEar("left")) },
        { at: 49100, run: () => moods.everyone(m => m.drip()) },
        { at: 49800, run: () => moods.everyone(m => m.blink()) },
        { at: 50600, run: () => { moods.shown = false; root.caption = ""; outro.shown = true; } },
        { at: 51800, run: () => outro.cat.blink() },
        { at: 52600, run: () => outro.cat.twitchEar("right") },
        { at: 53400, run: () => outro.cat.blink() }
    ])

    function run() {
        // A clean start: nothing playing, no notifications.
        Mpris.player.isPlaying = false;
        Notifications.clearAll();
        Notifications.unread = 0;
        CatMoments.peeking = false;
        next();
    }

    function next() {
        const prev = stepIndex > 0 ? steps[stepIndex - 1].at : 0;
        if (stepIndex >= steps.length)
            return;
        clock.interval = Math.max(1, Theme.hold(steps[stepIndex].at - prev));
        clock.start();
    }

    Timer {
        id: clock
        onTriggered: {
            root.steps[root.stepIndex].run();
            root.stepIndex++;
            root.next();
        }
    }

    anchors.fill: parent
    z: 1000

    // Zoomed inset of a part of the screen (the dock cat is small).
    Item {
        id: zoom

        property bool shown: false
        property rect target: Qt.rect(0, 0, 10, 10)
        property string label: ""
        readonly property real factor: 3

        x: 360
        y: 530
        width: target.width * factor
        height: target.height * factor + 44
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.85
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.duration(300) }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.duration(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.anim.curve }
        }

        Rectangle {
            id: zoomFrame
            width: parent.width
            height: parent.height - 44
            radius: 28
            color: "#1d0d14"
            border.width: 3
            border.color: Theme.colors.accent
            clip: true

            ShaderEffectSource {
                anchors.fill: parent
                anchors.margins: 3
                sourceItem: root.desktop ? root.desktop.layerHost : null
                sourceRect: zoom.target
                live: true
                smooth: true
            }
        }

        Text {
            anchors.top: zoomFrame.bottom
            anchors.topMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            text: zoom.label
            color: "#ffffff"
            font.family: Theme.font.family
            font.pixelSize: 24
            font.weight: Font.DemiBold
            style: Text.Outline
            styleColor: "#80000000"
        }
    }

    // Mood gallery
    Rectangle {
        id: moods

        property bool shown: false

        function everyone(fn) {
            for (let i = 0; i < moodRow.children.length; i++) {
                const c = moodRow.children[i];
                if (c.cat)
                    fn(c.cat);
            }
        }

        anchors.centerIn: parent
        width: 1500
        height: 420
        radius: 40
        color: Theme.alpha(Theme.colors.surfaceContainer, 0.96)
        border.width: 1
        border.color: Theme.alpha(Theme.colors.outlineVariant, 0.6)
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.9
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.duration(350) }
        }
        Behavior on scale {
            NumberAnimation { duration: Theme.duration(420); easing.type: Easing.OutBack }
        }

        Row {
            id: moodRow

            anchors.centerIn: parent
            spacing: 60

            Repeater {
                model: [["idle", "normal"], ["curious", "meraklı"], ["sleepy", "uykulu"], ["tired", "yorgun"], ["happy", "mutlu"], ["alert", "tetikte"]]

                Column {
                    id: moodCell

                    required property var modelData
                    property alias cat: moodCat
                    spacing: 18

                    Mascot {
                        id: moodCat
                        size: 200
                        mood: moodCell.modelData[0]
                        animated: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: moodCell.modelData[1]
                        color: Theme.colors.onSurface
                        font.family: Theme.font.family
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // Lower-third caption
    Item {
        id: lower

        readonly property bool shown: root.caption !== ""

        x: 70
        y: 900
        width: captionText.implicitWidth + 64
        height: 74
        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.duration(260) }
        }

        RectangularShadow {
            anchors.fill: captionBg
            radius: captionBg.radius
            blur: 30
            color: "#a0000000"
        }

        Rectangle {
            id: captionBg
            anchors.fill: parent
            radius: 22
            color: "#e6160a10"
            border.width: 1
            border.color: Theme.alpha(Theme.colors.accent, 0.5)

            Rectangle {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 34
                radius: 3
                color: Theme.colors.accent
            }
        }

        Text {
            id: captionText
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            text: root.caption
            color: "#ffffff"
            font.family: Theme.font.family
            font.pixelSize: 32
            font.weight: Font.Bold
        }
    }

    TitleCard {
        id: title
        subtitle: "Hyprland için kedili, baştan sona özelleştirilebilir masaüstü kabuğu"
    }

    TitleCard {
        id: outro
        subtitle: "Arch + Hyprland · tek komutla kurulum"
        footer: "github.com/SXMSOFTWARE/sxmshell"
    }
}
