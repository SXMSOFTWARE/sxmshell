pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery (UPower) and power profiles (power-profiles-daemon).
Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool hasBattery: device?.isLaptopBattery ?? false
    // Quickshell has reported percentage as 0..1 or 0..100 in different
    // versions; normalise to 0..1.
    readonly property real percentage: {
        const p = device?.percentage ?? 0;
        return p > 1 ? p / 100 : p;
    }
    readonly property bool charging: device?.state === UPowerDeviceState.Charging || device?.state === UPowerDeviceState.PendingCharge
    readonly property bool full: device?.state === UPowerDeviceState.FullyCharged
    readonly property bool usingBattery: UPower.onBattery
    readonly property real timeToEmpty: device?.timeToEmpty ?? 0
    readonly property real timeToFull: device?.timeToFull ?? 0

    readonly property string icon: {
        if (!hasBattery)
            return "power";
        if (charging)
            return "battery_charging_full";
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar", "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.min(7, Math.floor(percentage * 8))];
    }

    // Power profiles
    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    readonly property string profileName: profile === PowerProfile.PowerSaver ? "Power saver" : profile === PowerProfile.Performance ? "Performance" : "Balanced"
    readonly property string profileIcon: profile === PowerProfile.PowerSaver ? "energy_savings_leaf" : profile === PowerProfile.Performance ? "bolt" : "balance"

    function setProfile(p) {
        PowerProfiles.profile = p;
    }
    function cycleProfile() {
        if (profile === PowerProfile.PowerSaver)
            setProfile(PowerProfile.Balanced);
        else if (profile === PowerProfile.Balanced && hasPerformance)
            setProfile(PowerProfile.Performance);
        else
            setProfile(PowerProfile.PowerSaver);
    }
}
