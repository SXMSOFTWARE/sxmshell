pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.core
import "../core/Battery.js" as B

// Low battery: a notification at Config.tools.batteryWarn percent, and at
// batteryCritical another one and the action (suspend or hibernate) a
// minute later, unless the charger goes in first.
Singleton {
    id: root

    property string state: "ok"
    readonly property real percent: Math.round(Power.percentage * 100)
    property int countdown: 0

    function check() {
        if (!Power.hasBattery)
            return;
        const r = B.step(state, percent, Power.charging || !Power.usingBattery, Config.tools.batteryWarn, Config.tools.batteryCritical);
        state = r.state;
        if (r.state !== "critical")
            act.stop();
        if (r.notify === "warn")
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "normal", "-i", "battery-low", I18n.t("Battery low: %1%", [percent]), I18n.t("Plug in the charger soon.")]);
        else if (r.notify === "critical") {
            const what = Config.tools.batteryAction === "hibernate" ? I18n.t("hibernates") : Config.tools.batteryAction === "suspend" ? I18n.t("goes to sleep") : "";
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-u", "critical", "-i", "battery-caution", I18n.t("Battery critical: %1%", [percent]), what ? I18n.t("Plug in the charger: the computer %1 in a minute.", [what]) : I18n.t("Plug in the charger now.")]);
            if (r.act && Config.tools.batteryAction !== "nothing")
                act.restart();
        }
    }

    Timer {
        id: act
        interval: 60000
        onTriggered: {
            if (root.state !== "critical")
                return;
            Quickshell.execDetached(["systemctl", Config.tools.batteryAction === "hibernate" ? "hibernate" : "suspend"]);
        }
    }

    Connections {
        target: Power
        function onPercentageChanged() {
            root.check();
        }
        function onChargingChanged() {
            root.check();
        }
        function onUsingBatteryChanged() {
            root.check();
        }
    }
    Component.onCompleted: check()
}
