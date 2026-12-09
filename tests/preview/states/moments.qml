import QtQuick
import qs.core
import qs.services

// The seeded notifications count as unread and make the cat peek once;
// opening the control center clears the count.
QtObject {
    property bool checked: false
    property int finishAt: 900
    property int grabAt: 600
    property int peeks: 0

    property Connections c: Connections {
        target: CatMoments
        function onPeek(count) {
            peeks++;
        }
    }

    property Timer check: Timer {
        interval: 400
        running: true
        onTriggered: {
            checked = true;
            if (Notifications.unread !== 3)
                console.warn("expected unread 3, got", Notifications.unread);
            if (CatMoments.badge !== "+3")
                console.warn("expected badge +3, got", CatMoments.badge);
            if (CatMoments.mood !== "idle")
                console.warn("expected idle mood, got", CatMoments.mood);
            ShellState.toggleControlCenter("main");
            if (Notifications.unread !== 0)
                console.warn("unread not reset by control center");
        }
    }

    function run() {
    }
}
