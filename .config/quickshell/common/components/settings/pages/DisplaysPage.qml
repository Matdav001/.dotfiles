import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    spacing: Theme.spacing.md

    SettingCard {
        visible: page.backend.brightnessAvailable
        title: "Display Brightness"

        SliderRow {
            title: "Backlight Brightness"
            fromValue: 2
            toValue: 100
            currentValue: Math.round(page.backend.brightnessValue * 100)
            unitSuffix: "%"
            onValueChangedByUser: val => page.backend.setBrightness(val / 100.0)
        }
    }

    Repeater {
        model: page.backend.hyprMonitors

        delegate: SettingCard {
            id: monCard
            required property var modelData
            title: (monCard.modelData.name || "Display") + (monCard.modelData.description ? (" • " + monCard.modelData.description) : "")

            InfoRow {
                label: "Resolution & Refresh"
                valueText: monCard.modelData.width + " × " + monCard.modelData.height
                    + " @ " + Number(monCard.modelData.refreshRate).toFixed(2) + " Hz"
            }

            InfoRow {
                label: "Position & VRR"
                valueText: monCard.modelData.x + ", " + monCard.modelData.y
                    + " • VRR: " + (monCard.modelData.vrr ? "On" : "Off")
            }

            SegmentedRow {
                title: "Scale"
                currentValue: monCard.modelData.scale || 1.0
                options: [
                    { value: 1.0, label: "1x" },
                    { value: 1.25, label: "1.25x" },
                    { value: 1.5, label: "1.5x" },
                    { value: 2.0, label: "2x" }
                ]
                onOptionSelected: val => page.backend.setMonitorConfig(monCard.modelData, val, undefined)
            }

            SegmentedRow {
                title: "Rotation"
                currentValue: monCard.modelData.transform || 0
                options: [
                    { value: 0, label: "0°" },
                    { value: 1, label: "90°" },
                    { value: 2, label: "180°" },
                    { value: 3, label: "270°" }
                ]
                onOptionSelected: val => page.backend.setMonitorConfig(monCard.modelData, undefined, val)
            }
        }
    }

    SettingCard {
        visible: page.backend.hyprMonitors.length === 0
        title: "Connected Screens"

        Repeater {
            model: Quickshell.screens

            delegate: InfoRow {
                id: screenInfo
                required property ShellScreen modelData
                label: screenInfo.modelData.name || "Screen"
                valueText: screenInfo.modelData.width + " × " + screenInfo.modelData.height
            }
        }
    }

    SettingCard {
        title: "Night Light (Blue Light Filter)"

        ToggleRow {
            title: "Enable Night Light"
            subtitle: "Warm display color temperature using hyprsunset"
            checkedValue: page.backend.nightLightEnabled
            onSwitchToggled: newState => page.backend.setNightLight(newState, page.backend.nightLightTemp)
        }

        SegmentedRow {
            title: "Color Temperature"
            currentValue: page.backend.nightLightTemp
            options: [
                { value: 3500, label: "3500K Warm" },
                { value: 4500, label: "4500K Balanced" },
                { value: 5500, label: "5500K Mild" }
            ]
            onOptionSelected: val => {
                page.backend.nightLightTemp = val;
                if (page.backend.nightLightEnabled)
                    page.backend.setNightLight(true, val);
            }
        }
    }

    SettingCard {
        title: "Adaptive Sync (VRR)"

        SegmentedRow {
            title: "Variable Refresh Rate"
            currentValue: page.backend.hyprVrr
            options: [
                { value: 0, label: "Off" },
                { value: 1, label: "On" },
                { value: 2, label: "Fullscreen" }
            ]
            onOptionSelected: val => {
                page.backend.hyprVrr = val;
                page.backend.setHyprKeyword("misc:vrr", val);
            }
        }
    }
}
