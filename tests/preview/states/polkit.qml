import QtQuick
import Quickshell

// Polkit: a request opens the password box; a wrong password shows the
// agent's message and empties the field; the right one closes it; Esc
// cancels a second request. The typed text only ever goes to submit().
QtObject {
    id: root

    property bool checked: false
    property int grabAt: 1000
    property int finishAt: 3200

    function dialog() {
        return StubDesktop.windowByNamespace("sxmshell-polkit");
    }

    property Timer wrong: Timer {
        interval: 700
        running: true
        onTriggered: {
            const w = root.dialog();
            if (!w || !w.open)
                return console.warn("polkit dialog not open");
            w.password = "nope";
            w.submit();
            if (w.password !== "")
                console.warn("field kept the password after submit");
        }
    }
    property Timer shown: Timer {
        interval: 900
        running: true
        onTriggered: {
            const w = root.dialog();
            const f = StubDesktop.polkitAgent.lastFlow;
            if (JSON.stringify(f.submitted) !== '["nope"]')
                console.warn("submit got:", JSON.stringify(f.submitted));
            if (w.notice !== "Sorry, that didn't work." || !w.noticeIsError)
                console.warn("failure not shown:", w.notice, w.noticeIsError);
            if (!w.open)
                console.warn("dialog closed after a wrong password");
        }
    }
    property Timer right: Timer {
        interval: 1400
        running: true
        onTriggered: {
            const w = root.dialog();
            w.password = "correct";
            w.submit();
        }
    }
    property Timer closed: Timer {
        interval: 1800
        running: true
        onTriggered: {
            const w = root.dialog();
            if (w.open)
                console.warn("dialog still open after success");
            if (!StubDesktop.polkitAgent.lastFlow.isSuccessful)
                console.warn("flow not successful");
            StubDesktop.polkitAgent.request({});
        }
    }
    property Timer cancel: Timer {
        interval: 2200
        running: true
        onTriggered: {
            const w = root.dialog();
            if (!w.open)
                return console.warn("second request did not open the dialog");
            w.password = "half";
            w.cancel();
        }
    }
    property Timer cancelled: Timer {
        interval: 2700
        running: true
        onTriggered: {
            const w = root.dialog();
            const f = StubDesktop.polkitAgent.lastFlow;
            if (!f.isCancelled)
                console.warn("flow not cancelled");
            if (f.submitted.length !== 0)
                console.warn("cancel submitted:", JSON.stringify(f.submitted));
            if (w.open || w.password !== "")
                console.warn("dialog left open or kept text:", w.open, w.password);
            root.checked = true;
        }
    }

    function run() {
        StubDesktop.polkitAgent.request({});
    }
}
