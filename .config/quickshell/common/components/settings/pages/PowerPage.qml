import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    readonly property bool hasBattery: Boolean(UPower.displayDevice && UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent)

    function handleEscape() {
        if (powerActionsCard.pendingPowerAction !== "") {
            powerActionsCard.pendingPowerAction = "";
            powerConfirmTimer.stop();
            return true;
        }
        return false;
    }

    spacing: Theme.spacing.md

    SettingCard {
        visible: page.backend.powerProfilesAvailable
        title: "Power Profile"

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            ExpressiveButton {
                Layout.fillWidth: true
                sizeSpec: "s"
                icon: "energy_savings_leaf"
                text: "Power Saver"
                variant: PowerProfiles.profile === PowerProfile.PowerSaver ? "filled" : "outlined"
                onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
            }

            ExpressiveButton {
                Layout.fillWidth: true
                sizeSpec: "s"
                icon: "balance"
                text: "Balanced"
                variant: PowerProfiles.profile === PowerProfile.Balanced ? "filled" : "outlined"
                onClicked: PowerProfiles.profile = PowerProfile.Balanced
            }

            ExpressiveButton {
                visible: PowerProfiles.hasPerformanceProfile
                Layout.fillWidth: true
                sizeSpec: "s"
                icon: "bolt"
                text: "Performance"
                variant: PowerProfiles.profile === PowerProfile.Performance ? "filled" : "outlined"
                onClicked: PowerProfiles.profile = PowerProfile.Performance
            }
        }
    }

    SettingCard {
        title: "Battery & Supply"

        InfoRow {
            label: "Power Source"
            valueText: {
                if (!page.hasBattery)
                    return "AC Power";
                const st = UPower.displayDevice.state;
                if (st === UPowerDeviceState.FullyCharged)
                    return "Fully Charged";
                if (st === UPowerDeviceState.Charging)
                    return "AC / Charging";
                if (st === UPowerDeviceState.PendingCharge)
                    return "AC / Plugged In";
                return "Battery";
            }
        }

        InfoRow {
            visible: page.hasBattery
            label: "Charge Level"
            valueText: {
                if (!UPower.displayDevice)
                    return "";
                const p = UPower.displayDevice.percentage;
                if (!Number.isFinite(p))
                    return "—";
                return Math.round(p <= 1.0 ? p * 100 : p) + "%";
            }
        }
    }

    SettingCard {
        title: "Idle & Screen Lock"

        ToggleRow {
            title: "Idle Daemon (hypridle)"
            subtitle: page.backend.hypridleRunning ? "Active — automatic screen lock/DPMS enabled" : "Stopped — screen will not auto-lock"
            checkedValue: page.backend.hypridleRunning
            onSwitchToggled: newState => page.backend.setHypridle(newState)
        }

        ToggleRow {
            title: "Keep Awake (Inhibit Sleep)"
            subtitle: page.backend.caffeineEnabled ? "Preventing idle & automatic sleep" : "Normal power-saving sleep behavior"
            checkedValue: page.backend.caffeineEnabled
            onSwitchToggled: newState => page.backend.setCaffeine(newState)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Text {
                Layout.fillWidth: true
                text: "Lock Session"
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                font.weight: Font.Medium
                color: Theme.color.onSurface
            }

            ExpressiveButton {
                sizeSpec: "xs"
                text: "Lock Screen Now"
                variant: "tonal"
                onClicked: page.backend.lockScreen()
            }
        }
    }

    SettingCard {
        id: powerActionsCard
        title: "Session & Power Actions"

        property string pendingPowerAction: ""

        Timer {
            id: powerConfirmTimer
            interval: 4000
            repeat: false
            onTriggered: powerActionsCard.pendingPowerAction = ""
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Repeater {
                model: [
                    { id: "suspend", label: "Suspend", icon: "bedtime", cmd: ["systemctl", "suspend"], variant: "tonal" },
                    { id: "reboot", label: "Reboot", icon: "restart_alt", cmd: ["systemctl", "reboot"], variant: "tonal" },
                    { id: "poweroff", label: "Power Off", icon: "power_settings_new", cmd: ["systemctl", "poweroff"], variant: "outlined" }
                ]

                delegate: ExpressiveButton {
                    id: pwrBtn
                    required property var modelData
                    readonly property bool isPending: powerActionsCard.pendingPowerAction === pwrBtn.modelData.id

                    Layout.fillWidth: true
                    sizeSpec: "s"
                    variant: pwrBtn.isPending ? "filled" : pwrBtn.modelData.variant
                    icon: pwrBtn.isPending ? "check" : pwrBtn.modelData.icon
                    text: pwrBtn.isPending ? ("Confirm " + pwrBtn.modelData.label + "?") : pwrBtn.modelData.label
                    onClicked: {
                        if (!pwrBtn.isPending) {
                            powerActionsCard.pendingPowerAction = pwrBtn.modelData.id;
                            powerConfirmTimer.restart();
                            return;
                        }
                        powerActionsCard.pendingPowerAction = "";
                        powerConfirmTimer.stop();
                        page.backend.runAction(pwrBtn.modelData.cmd, false);
                    }
                }
            }
        }
    }
}
