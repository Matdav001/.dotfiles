import QtQuick
import QtQuick.Layouts
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    spacing: Theme.spacing.md

    SettingCard {
        title: "Theme & Palette"

        SegmentedRow {
            title: "Color Mode"
            subtitle: "Applies across bar, overlays, and greeter"
            currentValue: ConfigService.themeMode
            options: [
                { value: "dark", label: "Dark", icon: "dark_mode" },
                { value: "light", label: "Light", icon: "light_mode" }
            ]
            onOptionSelected: val => ConfigService.setSetting("themeMode", val)
        }

        TextInputRow {
            title: "Matugen Palette JSON Path"
            subtitle: "Leave empty to use ~/.cache/matugen/colors.json"
            placeholder: "~/.cache/matugen/colors.json"
            settingKey: "matugenPath"
            currentValue: ConfigService.matugenPath
        }

        TextInputRow {
            title: "Greeter Wallpaper Path"
            subtitle: "Optional background image path for the login greeter"
            placeholder: "/path/to/wallpaper.png"
            settingKey: "greeterWallpaper"
            currentValue: ConfigService.greeterWallpaper
        }
    }

    SettingCard {
        title: "Typography"

        TextInputRow {
            title: "UI Sans Font"
            subtitle: "Used for labels, headings, and body text"
            placeholder: "Adwaita Sans"
            settingKey: "fontFamilySans"
            currentValue: ConfigService.fontFamilySans
        }

        TextInputRow {
            title: "Monospace Font"
            subtitle: "Used for technical/code text"
            placeholder: "JetBrainsMono Nerd Font"
            settingKey: "fontFamilyMono"
            currentValue: ConfigService.fontFamilyMono
        }
    }

    SettingCard {
        title: "Motion & Springs"

        ToggleRow {
            title: "Enable Shell Animations"
            subtitle: "Master switch for all shell transitions and springs"
            settingKey: "motionEnabled"
            checkedValue: ConfigService.motionEnabled
        }

        SegmentedRow {
            title: "Motion Scheme"
            subtitle: "Expressive adds subtle spring bounce; Standard is tighter"
            currentValue: ConfigService.motionScheme
            options: [
                { value: "expressive", label: "Expressive" },
                { value: "standard", label: "Standard" }
            ]
            onOptionSelected: val => ConfigService.setSetting("motionScheme", val)
        }
    }

    SettingCard {
        title: "Top Bar Dimensions"

        SliderRow {
            title: "Bar Height"
            subtitle: "Reserved height for the top bar"
            settingKey: "barHeight"
            fromValue: 32
            toValue: 56
            currentValue: ConfigService.barHeight
            unitSuffix: " px"
        }

        SliderRow {
            title: "Pill Height"
            subtitle: "Height of individual bar pills"
            settingKey: "pillHeight"
            fromValue: 26
            toValue: Math.min(44, ConfigService.barHeight)
            currentValue: ConfigService.pillHeight
            unitSuffix: " px"
        }

        SliderRow {
            title: "Top Margin"
            settingKey: "barMarginTop"
            fromValue: 0
            toValue: 20
            currentValue: ConfigService.barMarginTop
            unitSuffix: " px"
        }

        SliderRow {
            title: "Horizontal Margin"
            settingKey: "barMarginHorizontal"
            fromValue: 0
            toValue: 28
            currentValue: ConfigService.barMarginHorizontal
            unitSuffix: " px"
        }

        SliderRow {
            title: "Workspace Count"
            subtitle: "Default number of workspace indicators shown"
            settingKey: "workspaceCount"
            fromValue: 3
            toValue: 12
            stepSize: 1
            currentValue: ConfigService.workspaceCount
        }
    }

    SettingCard {
        title: "Top Bar Layout & Modules"

        // Live 3-zone bar preview (cycle-free top/left/right anchoring)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: previewRow.implicitHeight + Theme.spacing.sm * 2
            radius: Theme.shape.large
            color: Theme.color.surfaceContainerHigh
            border.width: 1
            border.color: Theme.withAlpha(Theme.color.outlineVariant, 0.5)

            RowLayout {
                id: previewRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.sm

                Repeater {
                    model: [
                        { key: "left", label: "LEFT" },
                        { key: "center", label: "CENTER" },
                        { key: "right", label: "RIGHT" }
                    ]

                    delegate: Rectangle {
                        id: zoneCard
                        required property var modelData
                        readonly property var ids: (ConfigService.barModules && ConfigService.barModules[zoneCard.modelData.key])
                            ? ConfigService.barModules[zoneCard.modelData.key]
                            : []

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        implicitHeight: zoneCol.implicitHeight + Theme.spacing.xs * 2
                        radius: Theme.shape.medium
                        color: Theme.color.surfaceContainerLow

                        ColumnLayout {
                            id: zoneCol
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: Theme.spacing.xs
                            spacing: 4

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: zoneCard.modelData.label
                                color: Theme.color.onSurfaceVariant
                                font.family: Theme.typography.labelSmall.family
                                font.pixelSize: 10
                                font.weight: Font.Bold
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: zoneCard.ids

                                    delegate: Rectangle {
                                        id: modChip
                                        required property string modelData
                                        readonly property var meta: {
                                            const list = ConfigService.availableBarModules;
                                            for (let i = 0; i < list.length; ++i) {
                                                if (list[i].id === modChip.modelData)
                                                    return list[i];
                                            }
                                            return { label: modChip.modelData, icon: "widgets" };
                                        }

                                        implicitHeight: 22
                                        implicitWidth: chipInner.implicitWidth + 10
                                        radius: Theme.shape.full
                                        color: Theme.color.primaryContainer

                                        RowLayout {
                                            id: chipInner
                                            anchors.centerIn: parent
                                            spacing: 4

                                            MaterialSymbol {
                                                icon: modChip.meta.icon
                                                iconSize: 12
                                                fill: 1.0
                                                color: Theme.color.onPrimaryContainer
                                            }

                                            Text {
                                                text: modChip.meta.label
                                                color: Theme.color.onPrimaryContainer
                                                font.family: Theme.typography.labelSmall.family
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                            }
                                        }
                                    }
                                }

                                Text {
                                    visible: zoneCard.ids.length === 0
                                    text: "Empty"
                                    color: Theme.withAlpha(Theme.color.onSurfaceVariant, 0.6)
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: 11
                                    font.italic: true
                                }
                            }
                        }
                    }
                }
            }
        }

        // Per-module visibility, placement, and ordering controls
        Repeater {
            model: ConfigService.availableBarModules

            delegate: ColumnLayout {
                id: moduleRow
                required property var modelData
                readonly property var modInfo: {
                    const _ = ConfigService.barModules;
                    return ConfigService.moduleIndex(moduleRow.modelData.id);
                }
                readonly property string currentSection: modInfo.section
                readonly property int currentIndex: modInfo.index
                readonly property int sectionLength: (currentSection !== "" && ConfigService.barModules && ConfigService.barModules[currentSection])
                    ? ConfigService.barModules[currentSection].length
                    : 0

                Layout.fillWidth: true
                spacing: Theme.spacing.xs

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        icon: moduleRow.modelData.icon
                        iconSize: 20
                        fill: 1.0
                        color: moduleRow.currentSection !== "" ? Theme.color.primary : Theme.color.onSurfaceVariant
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: moduleRow.modelData.label
                            color: Theme.color.onSurface
                            font.family: Theme.typography.bodyMedium.family
                            font.pixelSize: Theme.typography.bodyMedium.size
                            font.weight: Font.Medium
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: moduleRow.modelData.description
                            color: Theme.color.onSurfaceVariant
                            font.family: Theme.typography.bodySmall.family
                            font.pixelSize: Theme.typography.bodySmall.size
                        }
                    }

                    // Reorder within current section
                    RowLayout {
                        visible: moduleRow.currentSection !== ""
                        spacing: 2

                        ExpressiveIconButton {
                            size: 28
                            iconSize: 16
                            sizeSpec: "xs"
                            variant: "outlined"
                            icon: "chevron_left"
                            disabled: moduleRow.currentIndex <= 0
                            onClicked: ConfigService.moveModule(moduleRow.modelData.id, -1)
                        }

                        ExpressiveIconButton {
                            size: 28
                            iconSize: 16
                            sizeSpec: "xs"
                            variant: "outlined"
                            icon: "chevron_right"
                            disabled: moduleRow.currentIndex < 0 || moduleRow.currentIndex >= moduleRow.sectionLength - 1
                            onClicked: ConfigService.moveModule(moduleRow.modelData.id, 1)
                        }
                    }

                    // Placement selector: Left / Center / Right / Hidden
                    RowLayout {
                        spacing: 4

                        Repeater {
                            model: [
                                { key: "left", label: "Left" },
                                { key: "center", label: "Center" },
                                { key: "right", label: "Right" },
                                { key: "", label: "Hidden" }
                            ]

                            delegate: ExpressiveButton {
                                id: sectionBtn
                                required property var modelData
                                readonly property bool isSelected: moduleRow.currentSection === sectionBtn.modelData.key
                                sizeSpec: "xs"
                                text: sectionBtn.modelData.label
                                variant: sectionBtn.isSelected ? "filled" : "outlined"
                                onClicked: ConfigService.setModuleSection(moduleRow.modelData.id, sectionBtn.modelData.key)
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Item { Layout.fillWidth: true }

            ExpressiveButton {
                sizeSpec: "xs"
                variant: "tonal"
                icon: "restart_alt"
                text: "Reset Layout"
                onClicked: ConfigService.resetBarModules()
            }
        }
    }

    SettingCard {
        title: "Clock, Status & OSD"

        ToggleRow {
            title: "24-Hour Format"
            subtitle: "Use 24-hour time instead of AM/PM"
            settingKey: "clockUse24Hour"
            checkedValue: ConfigService.clockUse24Hour
        }

        ToggleRow {
            title: "Show Seconds by Default"
            subtitle: "Include seconds in the bar clock"
            settingKey: "clockShowSeconds"
            checkedValue: ConfigService.clockShowSeconds
        }

        ToggleRow {
            title: "Show Unread Notification Badge"
            subtitle: "Display unread count dot in the menu button"
            settingKey: "showUnreadBadge"
            checkedValue: ConfigService.showUnreadBadge
        }

        ToggleRow {
            title: "Show Battery Percentage"
            subtitle: "Display numeric percentage beside the battery icon"
            settingKey: "showBatteryPercent"
            checkedValue: ConfigService.showBatteryPercent
        }

        SliderRow {
            title: "OSD Duration"
            subtitle: "How long volume and brightness overlays stay visible"
            settingKey: "osdTimeoutMs"
            fromValue: 800
            toValue: 4000
            stepSize: 100
            currentValue: ConfigService.osdTimeoutMs
            unitSuffix: " ms"
        }

        SegmentedRow {
            title: "OSD Position"
            subtitle: "Screen placement for volume and brightness overlays"
            currentValue: ConfigService.osdPosition
            options: [
                { value: "bottom", label: "Bottom" },
                { value: "top", label: "Top" },
                { value: "top-right", label: "Top Right" }
            ]
            onOptionSelected: val => ConfigService.setSetting("osdPosition", val)
        }

        SliderRow {
            title: "OSD Edge Margin"
            subtitle: "Distance from the screen edge or top bar"
            settingKey: "osdMargin"
            fromValue: 4
            toValue: 64
            currentValue: ConfigService.osdMargin
            unitSuffix: " px"
        }
    }

    SettingCard {
        title: "Hyprland Window Style (Live)"

        SliderRow {
            title: "Inner Gaps"
            fromValue: 0
            toValue: 24
            currentValue: page.backend.hyprGapsIn
            unitSuffix: " px"
            onValueChangedByUser: val => {
                page.backend.hyprGapsIn = val;
                page.backend.setHyprKeyword("general:gaps_in", val);
            }
        }

        SliderRow {
            title: "Outer Gaps"
            fromValue: 0
            toValue: 32
            currentValue: page.backend.hyprGapsOut
            unitSuffix: " px"
            onValueChangedByUser: val => {
                page.backend.hyprGapsOut = val;
                page.backend.setHyprKeyword("general:gaps_out", val);
            }
        }

        SliderRow {
            title: "Border Size"
            fromValue: 0
            toValue: 6
            stepSize: 1
            currentValue: page.backend.hyprBorderSize
            unitSuffix: " px"
            onValueChangedByUser: val => {
                page.backend.hyprBorderSize = val;
                page.backend.setHyprKeyword("general:border_size", val);
            }
        }

        SliderRow {
            title: "Corner Rounding"
            fromValue: 0
            toValue: 24
            currentValue: page.backend.hyprRounding
            unitSuffix: " px"
            onValueChangedByUser: val => {
                page.backend.hyprRounding = val;
                page.backend.setHyprKeyword("decoration:rounding", val);
            }
        }

        ToggleRow {
            title: "Window Blur"
            subtitle: "Enable Hyprland background blur"
            checkedValue: page.backend.hyprBlurEnabled
            onSwitchToggled: newState => {
                page.backend.hyprBlurEnabled = newState;
                page.backend.setHyprKeyword("decoration:blur:enabled", newState);
            }
        }

        ToggleRow {
            title: "Compositor Animations"
            subtitle: "Enable Hyprland window & workspace animations"
            checkedValue: page.backend.hyprAnimEnabled
            onSwitchToggled: newState => {
                page.backend.hyprAnimEnabled = newState;
                page.backend.setHyprKeyword("animations:enabled", newState);
            }
        }
    }
}
