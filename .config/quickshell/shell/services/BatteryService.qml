pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool available: root.device !== null && root.device.ready && root.device.isLaptopBattery && root.device.isPresent
    readonly property int percentage: {
        if (!root.available)
            return 100;
        const v = root.device.percentage;
        if (!Number.isFinite(v))
            return 100;
        return Math.round(Math.max(0.0, Math.min(1.0, v)) * 100);
    }

    readonly property bool charging: root.available && root.device.state === UPowerDeviceState.Charging
    readonly property bool fullyCharged: root.available && root.device.state === UPowerDeviceState.FullyCharged
    readonly property bool pluggedIn: {
        if (!root.available)
            return false;
        return root.device.state === UPowerDeviceState.Charging
            || root.device.state === UPowerDeviceState.FullyCharged
            || root.device.state === UPowerDeviceState.PendingCharge;
    }

    readonly property string statusText: {
        if (!root.available)
            return "AC Power";
        if (root.fullyCharged)
            return "Fully Charged";
        if (root.charging)
            return "Charging";
        if (root.pluggedIn)
            return "Plugged In";
        return "Discharging";
    }

    readonly property bool lowBattery: root.available && !root.pluggedIn && root.percentage <= 20
    readonly property bool criticalBattery: root.available && !root.pluggedIn && root.percentage <= 10

    readonly property string batteryIcon: {
        if (!root.available)
            return "power";
        if (root.charging || root.fullyCharged)
            return "battery_charging_full";
        if (root.pluggedIn)
            return "power";
        if (root.percentage >= 95)
            return "battery_full";
        if (root.percentage >= 80)
            return "battery_6_bar";
        if (root.percentage >= 65)
            return "battery_5_bar";
        if (root.percentage >= 50)
            return "battery_4_bar";
        if (root.percentage >= 35)
            return "battery_3_bar";
        if (root.percentage >= 20)
            return "battery_2_bar";
        if (root.percentage >= 10)
            return "battery_1_bar";
        return "battery_alert";
    }

    readonly property string timeRemainingText: {
        if (!root.available)
            return "AC Power";
        if (root.fullyCharged)
            return "Fully Charged";
        if (root.pluggedIn && !root.charging)
            return "Plugged In";
        const seconds = root.charging ? root.device.timeToFull : root.device.timeToEmpty;
        if (!seconds || seconds <= 0)
            return root.charging ? "Charging" : (root.percentage + "%");
        if (seconds < 60)
            return root.charging ? "Full in <1m" : "<1m";
        const hrs = Math.floor(seconds / 3600);
        const mins = Math.floor((seconds % 3600) / 60);
        const prefix = root.charging ? "Full in " : "";
        if (hrs > 0)
            return prefix + hrs + "h " + mins + "m";
        return prefix + mins + "m";
    }

    // Power Profiles integration (probed via D-Bus once on startup)
    property bool powerProfilesAvailable: false
    readonly property int powerProfile: root.powerProfilesAvailable ? PowerProfiles.profile : PowerProfile.Balanced
    readonly property string powerProfileName: {
        switch (root.powerProfile) {
        case PowerProfile.PowerSaver:
            return "Power Saver";
        case PowerProfile.Performance:
            return "Performance";
        case PowerProfile.Balanced:
        default:
            return "Balanced";
        }
    }

    readonly property string powerProfileIcon: {
        switch (root.powerProfile) {
        case PowerProfile.PowerSaver:
            return "energy_savings_leaf";
        case PowerProfile.Performance:
            return "bolt";
        case PowerProfile.Balanced:
        default:
            return "balance";
        }
    }

    function setPowerProfile(profile) {
        if (!root.powerProfilesAvailable)
            return;
        if (profile === PowerProfile.Performance && !PowerProfiles.hasPerformanceProfile)
            return;
        PowerProfiles.profile = profile;
    }

    function cyclePowerProfile() {
        if (!root.powerProfilesAvailable)
            return;
        if (PowerProfiles.profile === PowerProfile.PowerSaver) {
            PowerProfiles.profile = PowerProfile.Balanced;
        } else if (PowerProfiles.profile === PowerProfile.Balanced) {
            if (PowerProfiles.hasPerformanceProfile)
                PowerProfiles.profile = PowerProfile.Performance;
            else
                PowerProfiles.profile = PowerProfile.PowerSaver;
        } else {
            PowerProfiles.profile = PowerProfile.PowerSaver;
        }
    }

    Process {
        id: ppdProbeProc
        running: true
        command: [
            "busctl", "--system", "get-property",
            "org.freedesktop.UPower.PowerProfiles",
            "/org/freedesktop/UPower/PowerProfiles",
            "org.freedesktop.UPower.PowerProfiles",
            "ActiveProfile"
        ]
        onExited: code => {
            root.powerProfilesAvailable = (code === 0);
        }
    }
}
