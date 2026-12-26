import QtQuick
import QtQuick.Layouts
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    property string bindSearchQuery: ""

    function handleEscape() {
        if (bindSearchInput.inputActiveFocus && bindSearchInput.text !== "") {
            bindSearchInput.text = "";
            return true;
        }
        return false;
    }

    spacing: Theme.spacing.md

    SettingCard {
        title: "Window Management"

        SegmentedRow {
            title: "Tiling Layout"
            currentValue: page.backend.hyprLayout
            options: [
                { value: "dwindle", label: "Dwindle" },
                { value: "master", label: "Master" }
            ]
            onOptionSelected: val => {
                page.backend.hyprLayout = val;
                page.backend.setHyprKeyword("general:layout", val);
            }
        }

        SegmentedRow {
            title: "Window Focus"
            currentValue: page.backend.hyprFollowMouse
            options: [
                { value: 1, label: "Follow Mouse" },
                { value: 0, label: "Click to Focus" }
            ]
            onOptionSelected: val => {
                page.backend.hyprFollowMouse = val;
                page.backend.setHyprKeyword("input:follow_mouse", val);
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Text {
                Layout.fillWidth: true
                text: "Configuration"
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                color: Theme.color.onSurface
                font.weight: Font.Medium
            }

            ExpressiveButton {
                sizeSpec: "xs"
                icon: "restart_alt"
                text: "Reload Hyprland Config"
                variant: "tonal"
                onClicked: page.backend.reloadHyprland()
            }
        }
    }

    SettingCard {
        title: "Multitasking & Focus Effects"

        ToggleRow {
            title: "Resize Windows from Border"
            subtitle: "Drag window borders or corners with the mouse to resize"
            checkedValue: page.backend.hyprResizeOnBorder
            onSwitchToggled: newState => {
                page.backend.hyprResizeOnBorder = newState;
                page.backend.setHyprKeyword("general:resize_on_border", newState);
            }
        }

        ToggleRow {
            title: "Dim Inactive Windows"
            subtitle: "Subtly dim background windows to highlight the active one"
            checkedValue: page.backend.hyprDimInactive
            onSwitchToggled: newState => {
                page.backend.hyprDimInactive = newState;
                page.backend.setHyprKeyword("decoration:dim_inactive", newState);
            }
        }

        SliderRow {
            title: "Inactive Dim Strength"
            fromValue: 0.0
            toValue: 0.6
            stepSize: 0.05
            decimals: 2
            currentValue: page.backend.hyprDimStrength
            controlEnabled: page.backend.hyprDimInactive
            onValueChangedByUser: val => {
                page.backend.hyprDimStrength = val;
                page.backend.setHyprKeyword("decoration:dim_strength", Math.round(val * 100) / 100);
            }
        }
    }

    SettingCard {
        title: "Active Keybindings"

        StyledTextField {
            id: bindSearchInput
            placeholder: "Filter by key, dispatcher, or arg..."
            onTextChanged: page.bindSearchQuery = text
        }

        Text {
            visible: page.backend.hyprBinds.length === 0
            text: "No Hyprland keybindings detected (requires active Hyprland session)."
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
            color: Theme.color.onSurfaceVariant
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Repeater {
            model: {
                const q = page.bindSearchQuery.trim().toLowerCase();
                const list = page.backend.hyprBinds || [];
                if (!q)
                    return list.slice(0, 40);
                return list.filter(b => {
                    const combo = page.backend.formatKeyCombo(b.modmask, b.key).toLowerCase();
                    const act = ((b.dispatcher || "") + " " + (b.arg || "") + " " + (b.description || "")).toLowerCase();
                    return combo.indexOf(q) !== -1 || act.indexOf(q) !== -1;
                }).slice(0, 40);
            }

            delegate: InfoRow {
                id: bindRow
                required property var modelData
                label: page.backend.formatKeyCombo(bindRow.modelData.modmask, bindRow.modelData.key)
                valueText: (bindRow.modelData.dispatcher || "") + (bindRow.modelData.arg ? (" " + bindRow.modelData.arg) : "")
            }
        }
    }
}
