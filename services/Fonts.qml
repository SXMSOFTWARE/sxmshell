pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "../core/Fonts.js" as F

// The text and icon fonts the theme asks for, checked once against what
// Qt can see. Missing icons draw as words, so Welcome and About say so.
Singleton {
    id: root

    readonly property var wanted: [Config.theme.fontFamily, Config.theme.iconFamily]
    property var missing: []
    readonly property bool ok: missing.length === 0
    readonly property bool iconsMissing: missing.indexOf(Config.theme.iconFamily) >= 0
    readonly property string packages: missing.map(F.packageFor).filter(p => p !== "").join(" ")

    function check() {
        missing = F.missing(Qt.fontFamilies(), wanted);
    }

    onWantedChanged: check()
    Component.onCompleted: check()
}
