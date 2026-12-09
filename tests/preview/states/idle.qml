import QtQuick
import Quickshell.Services.Mpris
import qs.config
import qs.services

// A settled, idle desktop (for --idle-frames): no notifications, nothing
// playing, every startup transition finished.
QtObject {
    property int grabAt: 5000

    function run() {
        Notifications.clearAll();
        Mpris.player.isPlaying = false;
    }
}
