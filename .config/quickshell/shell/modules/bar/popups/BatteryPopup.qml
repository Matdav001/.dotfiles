import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 280
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: batteryMenuCol.implicitHeight + Theme.spacing.md * 2

    function toggleKeepAwake() {
        const next = !ShellState.keepAwakeEnabled;
        ShellState.keepAwakeEnabled = next;
        Quickshell.execDetached([
            "sh", "-c",
            next
                ? "pkill -f '^systemd-inhibit .*quickshell-awake'; systemd-inhibit --what=idle:sleep --who=quickshell-awake --why='User requested Keep Awake' sleep infinity >/dev/null 2>&1 &"
                : "pkill -f '^systemd-inhibit .*quickshell-awake'"
        ]);
    }

    ColumnLayout {
        id: batteryMenuCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: BatteryService.available ? BatteryService.batteryIcon : BatteryService.powerProfileIcon
                iconSize: 18
                fill: 1.0
                color: BatteryService.charging ? Theme.color.success : Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: BatteryService.available ? "Battery & Power" : "Power Mode"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveIconButton {
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "close"
                onClicked: ShellState.closeAllPopups()
            }
        }

        // Battery summary card (laptops)
        ExpressiveSurface {
            visible: BatteryService.available
            Layout.fillWidth: true
            implicitHeight: 54
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.md

                Text {
                    text: BatteryService.percentage + "%"
                    color: BatteryService.criticalBattery
                        ? Theme.color.error
                        : (BatteryService.charging ? Theme.color.success : Theme.color.onSurface)
                    font.family: Theme.typography.titleLarge.family
                    font.pixelSize: Theme.typography.titleLarge.size
                    font.weight: Font.Bold
                    font.features: Theme.typography.tabularNums
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: BatteryService.charging ? "Charging" : "Discharging"
                        color: Theme.color.onSurface
                        font.family: Theme.typography.labelLarge.family
                        font.pixelSize: Theme.typography.labelLarge.size
                        font.weight: Font.Medium
                    }

                    Text {
                        text: {
                            const base = BatteryService.timeRemainingText;
                            const rate = (BatteryService.device && BatteryService.device.changeRate > 0.1)
                                ? (" • " + BatteryService.device.changeRate.toFixed(1) + " W")
                                : "";
                            return base + rate;
                        }
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                    }
                }
            }
        }

        // Power profile options
        ColumnLayout {
            visible: BatteryService.powerProfilesAvailable
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Repeater {
                model: [
                    { profile: PowerProfile.PowerSaver, label: "Power Saver", icon: "energy_savings_leaf", show: true },
                    { profile: PowerProfile.Balanced, label: "Balanced", icon: "balance", show: true },
                    { profile: PowerProfile.Performance, label: "Performance", icon: "bolt", show: BatteryService.powerProfilesAvailable && PowerProfiles.hasPerformanceProfile }
                ]

                delegate: ExpressiveSurface {
                    required property var modelData
                    readonly property bool isSelected: BatteryService.powerProfile === modelData.profile

                    visible: modelData.show
                    Layout.fillWidth: true
                    implicitHeight: modelData.show ? 38 : 0
                    interactive: true
                    active: isSelected
                    baseRadius: Theme.shape.medium
                    activeRadius: Theme.shape.medium
                    surfaceColor: isSelected ? Theme.color.secondaryContainer : "transparent"
                    stateColor: isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: {
                        if (BatteryService.powerProfilesAvailable)
                            PowerProfiles.profile = modelData.profile;
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            icon: modelData.icon
                            iconSize: 16
                            fill: isSelected ? 1.0 : 0.0
                            color: isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.label
                            color: isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                            font.weight: isSelected ? Font.Bold : Font.Medium
                        }

                        MaterialSymbol {
                            visible: isSelected
                            icon: "check"
                            iconSize: 16
                            color: Theme.color.onSecondaryContainer
                        }
                    }
                }
            }
        }

        // Keep Awake (Inhibit Idle/Sleep) toggle
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 40
            interactive: true
            active: ShellState.keepAwakeEnabled
            baseRadius: Theme.shape.medium
            activeRadius: Theme.shape.medium
            surfaceColor: ShellState.keepAwakeEnabled ? Theme.color.tertiaryContainer : Theme.color.surfaceContainerLow
            stateColor: ShellState.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
            onClicked: root.toggleKeepAwake()

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.sm
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: "coffee"
                    iconSize: 16
                    fill: ShellState.keepAwakeEnabled ? 1.0 : 0.0
                    color: ShellState.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                }

                Text {
                    Layout.fillWidth: true
                    text: "Keep Awake"
                    color: ShellState.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: ShellState.keepAwakeEnabled ? Font.Bold : Font.Medium
                }

                Text {
                    text: ShellState.keepAwakeEnabled ? "On" : "Off"
                    color: ShellState.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }
            }
        }
    }
}
