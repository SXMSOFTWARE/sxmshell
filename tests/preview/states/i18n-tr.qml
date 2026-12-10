import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Türkçe: the settings window, the clock's day names and placeholders
// switch with locale.language, and back to English with "en".
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 1600

    property Timer check: Timer {
        interval: 900
        running: true
        onTriggered: {
            if (I18n.language !== "tr")
                console.warn("language:", I18n.language);
            if (I18n.t("Settings") !== "Ayarlar")
                console.warn("Settings ->", I18n.t("Settings"));
            if (I18n.t("Going back in %1 s", [9]) !== "9 sn içinde geri alınıyor")
                console.warn("placeholder:", I18n.t("Going back in %1 s", [9]));
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w || w.pages[0].label !== "Hesap")
                console.warn("settings nav:", w ? w.pages[0].label : "no window");
            const day = Time.format("dddd");
            if (["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"].indexOf(day) < 0)
                console.warn("day name:", day);
        }
    }
    property Timer back: Timer {
        interval: 1300
        running: true
        onTriggered: {
            root.checked = true;
            Config.locale.language = "en";
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (I18n.t("Settings") !== "Settings" || !w || w.pages[0].label !== "Account")
                console.warn("not back to English:", I18n.t("Settings"), w ? w.pages[0].label : "");
        }
    }

    function run() {
        Config.locale.language = "tr";
        ShellState.openSettings("appearance");
    }
}
