import QtQuick
import Quickshell
import qs.config
import qs.core
import qs.services

// Settings → Account: the name comes from GECOS, the photo from ~/.face
// (here a fixture), and Pictures fills the picker grid.
QtObject {
    property bool checked: false
    property int grabAt: 1400
    property int finishAt: 1500

    property Timer check: Timer {
        interval: 1300
        running: true
        onTriggered: {
            checked = true;
            if (Profile.name !== "Deniz Kaya")
                console.warn("name from GECOS:", Profile.name);
            if (Profile.initials !== "DK")
                console.warn("initials:", Profile.initials);
            const w = StubDesktop.windowByNamespace("sxmshell-settings");
            if (!w || w.current.id !== "account")
                return console.warn("account page not open");
        }
    }

    function run() {
        Config.session.avatar = StubDesktop.repoDir + "/tests/preview/fixtures/pictures/avatar.png";
        ShellState.openSettings("account");
    }
}
