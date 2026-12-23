pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool available: root.device !== null && root.device.isLaptopBattery && root.device.isPresent
    readonly property int percentage: {
        if (!root.available)
            return 100;
        // Quickshell UPowerDevice.percentage is normalized 0.0..1.0
        const raw = Math.max(0.0, Math.min(1.0, root.device.percentage));
        return Math.round(raw * 100);
    }

    readonly property bool charging: {
        if (!root.available)
            return false;
        return root.device.state === UPowerDeviceState.Charging
            || root.device.state === UPowerDeviceState.FullyCharged
            || root.device.state === UPowerDeviceState.PendingCharge;
    }

    readonly property bool lowBattery: root.available && !root.charging && root.percentage <= 20
    readonly property bool criticalBattery: root.available && !root.charging && root.percentage <= 10

    readonly property string batteryIcon: {
        if (!root.available)
            return "power";
        if (root.charging)
            return "battery_charging_full";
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
        if (root.device.state === UPowerDeviceState.FullyCharged)
            return "Fully Charged";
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

    // Power Profiles integration
    readonly property bool powerProfilesAvailable: PowerProfiles !== null && PowerProfiles !== undefined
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
}
