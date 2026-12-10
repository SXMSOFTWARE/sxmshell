pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "I18n.js" as T

// UI language. English strings are the keys; i18n/<lang>.json translates
// them and anything missing stays English. Bindings that call t() follow
// a language change live.
//   text: I18n.t("Settings")      I18n.t("%1 left", [label])
Singleton {
    id: root

    readonly property var available: ["en", "tr"]
    readonly property string language: T.pickLanguage(Config.locale.language, Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "", available)
    // Qt locale for dates and numbers.
    readonly property var locale: Qt.locale(language === "tr" ? "tr_TR" : "en_GB")
    property var table: ({})

    function t(s, args) {
        return T.translate(table, s, args);
    }

    FileView {
        path: root.language === "en" ? "" : Paths.shellDir + "/i18n/" + root.language + ".json"
        onLoaded: {
            try {
                root.table = JSON.parse(text());
            } catch (e) {
                console.warn("[sxmshell] bad translation file", path, e);
                root.table = {};
            }
        }
        onPathChanged: if (path === "")
            root.table = {}
    }
}
