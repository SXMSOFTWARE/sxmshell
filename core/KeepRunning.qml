import QtQuick
import "Backoff.js" as B

// Keeps a long-running Process (a monitor, a streaming sampler) running
// while `wanted`: when it stops on its own (NetworkManager restarted, the
// NVIDIA driver reloaded, D-Bus went away) it is started again after
// 1 s, 2 s, 4 s ... up to maxDelay. Give the Process no `running` binding
// of its own; this object starts and stops it.
//
//   Process { id: monitor; command: [...] }
//   KeepRunning { process: monitor; wanted: Config.phone.enabled }
QtObject {
    id: root

    required property var process
    property bool wanted: true
    property int maxDelay: 60000
    // A run this long counts as healthy and resets the waiting.
    property int healthyAfter: 30000
    property int attempts: 0
    property int restarts: 0
    property real _startedAt: 0

    signal restarted

    function start() {
        if (!wanted || !process || process.running)
            return;
        _startedAt = Date.now();
        process.running = true;
    }
    function stop() {
        _retry.stop();
        if (process && process.running)
            process.running = false;
    }

    onWantedChanged: {
        if (wanted) {
            attempts = 0;
            start();
        } else {
            stop();
        }
    }

    property Connections _exits: Connections {
        target: root.process
        function onExited(code, status) {
            if (!root.wanted)
                return;
            if (B.healthy(root._startedAt, Date.now(), root.healthyAfter))
                root.attempts = 0;
            root._retry.interval = B.delay(root.attempts, root.maxDelay);
            root.attempts += 1;
            root._retry.restart();
        }
    }

    property Timer _retry: Timer {
        onTriggered: {
            root.restarts += 1;
            root.start();
            root.restarted();
        }
    }

    Component.onCompleted: Qt.callLater(start)
}
