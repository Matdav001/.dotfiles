import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 280
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: batteryMenuCol.implicitHeight + Theme.spacing.md * 2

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
                color: BatteryService.pluggedIn ? Theme.color.success : Theme.color.primary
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
                        : (BatteryService.pluggedIn ? Theme.color.success : Theme.color.onSurface)
                    font.family: Theme.typography.titleLarge.family
                    font.pixelSize: Theme.typography.titleLarge.size
                    font.weight: Font.Bold
                    font.features: Theme.typography.tabularNums
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: BatteryService.statusText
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
                            return base === BatteryService.statusText && rate === "" ? "" : (base + rate);
                        }
                        visible: text !== ""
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
                    id: profileRow
                    required property var modelData
                    readonly property bool isSelected: BatteryService.powerProfile === profileRow.modelData.profile

                    visible: profileRow.modelData.show
                    Layout.fillWidth: true
                    implicitHeight: profileRow.modelData.show ? 38 : 0
                    interactive: true
                    active: profileRow.isSelected
                    baseRadius: Theme.shape.medium
                    activeRadius: Theme.shape.medium
                    surfaceColor: profileRow.isSelected ? Theme.color.secondaryContainer : "transparent"
                    stateColor: profileRow.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                    onClicked: BatteryService.setPowerProfile(profileRow.modelData.profile)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            icon: profileRow.modelData.icon
                            iconSize: 16
                            fill: profileRow.isSelected ? 1.0 : 0.0
                            color: profileRow.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                        }

                        Text {
                            Layout.fillWidth: true
                            text: profileRow.modelData.label
                            color: profileRow.isSelected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                            font.weight: profileRow.isSelected ? Font.Bold : Font.Medium
                        }

                        MaterialSymbol {
                            visible: profileRow.isSelected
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
            active: SystemActionsService.keepAwakeEnabled
            baseRadius: Theme.shape.medium
            activeRadius: Theme.shape.medium
            surfaceColor: SystemActionsService.keepAwakeEnabled ? Theme.color.tertiaryContainer : Theme.color.surfaceContainerLow
            stateColor: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
            onClicked: SystemActionsService.toggleKeepAwake()

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.sm
                anchors.rightMargin: Theme.spacing.sm
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: "coffee"
                    iconSize: 16
                    fill: SystemActionsService.keepAwakeEnabled ? 1.0 : 0.0
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                }

                Text {
                    Layout.fillWidth: true
                    text: "Keep Awake"
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: SystemActionsService.keepAwakeEnabled ? Font.Bold : Font.Medium
                }

                Text {
                    text: SystemActionsService.keepAwakeEnabled ? "Active" : "Off"
                    color: SystemActionsService.keepAwakeEnabled ? Theme.color.onTertiaryContainer : Theme.color.onSurfaceVariant
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }
            }
        }
    }
}
