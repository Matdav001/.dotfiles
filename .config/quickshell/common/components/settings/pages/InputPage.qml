import QtQuick
import QtQuick.Layouts
import "../../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    spacing: Theme.spacing.md

    SettingCard {
        title: "Keyboard"

        SliderRow {
            title: "Key Repeat Rate"
            subtitle: "Repeats per second when holding a key"
            fromValue: 10
            toValue: 80
            currentValue: page.backend.hyprRepeatRate
            unitSuffix: " Hz"
            onValueChangedByUser: val => {
                page.backend.hyprRepeatRate = val;
                page.backend.setHyprKeyword("input:repeat_rate", val);
            }
        }

        SliderRow {
            title: "Key Repeat Delay"
            subtitle: "Delay before key repeat starts"
            fromValue: 150
            toValue: 1000
            stepSize: 25
            currentValue: page.backend.hyprRepeatDelay
            unitSuffix: " ms"
            onValueChangedByUser: val => {
                page.backend.hyprRepeatDelay = val;
                page.backend.setHyprKeyword("input:repeat_delay", val);
            }
        }

        ToggleRow {
            title: "NumLock by Default"
            subtitle: "Enable NumLock automatically at startup"
            checkedValue: page.backend.hyprNumlockDefault
            onSwitchToggled: newState => {
                page.backend.hyprNumlockDefault = newState;
                page.backend.setHyprKeyword("input:numlock_by_default", newState);
            }
        }

        SegmentedRow {
            title: "Keyboard Layout"
            subtitle: "Active: " + page.backend.hyprKbLayout
            currentValue: page.backend.hyprKbLayout.split(",")[0].trim()
            options: [
                { value: "us", label: "US" },
                { value: "br", label: "BR" },
                { value: "de", label: "DE" },
                { value: "es", label: "ES" }
            ]
            onOptionSelected: val => {
                const extras = page.backend.hyprKbLayout.split(",").map(s => s.trim()).slice(1).filter(s => s !== "");
                const next = [val].concat(extras).filter((item, idx, arr) => arr.indexOf(item) === idx).join(",");
                page.backend.hyprKbLayout = next;
                page.backend.setHyprKeyword("input:kb_layout", next);
            }
        }

        ToggleRow {
            title: "Caps Lock as Escape"
            subtitle: "Remap Caps Lock key to Escape (caps:escape)"
            checkedValue: page.backend.hyprKbOptions.split(",").map(s => s.trim()).indexOf("caps:escape") !== -1
            onSwitchToggled: newState => {
                const parts = page.backend.hyprKbOptions
                    .split(",")
                    .map(s => s.trim())
                    .filter(s => s !== "" && s !== "[[EMPTY]]" && s !== "caps:escape");
                if (newState)
                    parts.push("caps:escape");
                const nextOpt = parts.join(",");
                page.backend.hyprKbOptions = nextOpt;
                page.backend.setHyprKeyword("input:kb_options", nextOpt);
            }
        }
    }

    SettingCard {
        title: "Mouse & Pointer"

        SliderRow {
            title: "Pointer Sensitivity"
            subtitle: "Hyprland pointer speed (-1.0 to 1.0)"
            fromValue: -1.0
            toValue: 1.0
            stepSize: 0.1
            decimals: 1
            currentValue: page.backend.hyprSensitivity
            onValueChangedByUser: val => {
                page.backend.hyprSensitivity = val;
                page.backend.setHyprKeyword("input:sensitivity", val);
            }
        }

        SegmentedRow {
            title: "Acceleration Profile"
            subtitle: "Flat disables pointer acceleration (raw input)"
            currentValue: page.backend.hyprAccelProfile === "flat" ? "flat" : "adaptive"
            options: [
                { value: "adaptive", label: "Adaptive" },
                { value: "flat", label: "Flat" }
            ]
            onOptionSelected: val => {
                page.backend.hyprAccelProfile = val;
                page.backend.setHyprKeyword("input:accel_profile", val);
            }
        }

        ToggleRow {
            title: "Mouse Natural Scrolling"
            subtitle: "Reverse mouse wheel scroll direction"
            checkedValue: page.backend.hyprNaturalScroll
            onSwitchToggled: newState => {
                page.backend.hyprNaturalScroll = newState;
                page.backend.setHyprKeyword("input:natural_scroll", newState);
            }
        }
    }

    SettingCard {
        title: "Touchpad"

        ToggleRow {
            title: "Tap to Click"
            subtitle: "Single tap registers as left click"
            checkedValue: page.backend.hyprTouchpadTap
            onSwitchToggled: newState => {
                page.backend.hyprTouchpadTap = newState;
                page.backend.setHyprKeyword("input:touchpad:tap-to-click", newState);
            }
        }

        ToggleRow {
            title: "Touchpad Natural Scrolling"
            subtitle: "Two-finger scroll moves content naturally"
            checkedValue: page.backend.hyprTouchpadNaturalScroll
            onSwitchToggled: newState => {
                page.backend.hyprTouchpadNaturalScroll = newState;
                page.backend.setHyprKeyword("input:touchpad:natural_scroll", newState);
            }
        }

        ToggleRow {
            title: "Disable While Typing"
            subtitle: "Prevent accidental cursor jumps while typing on keyboard"
            checkedValue: page.backend.hyprTouchpadDisableWhileTyping
            onSwitchToggled: newState => {
                page.backend.hyprTouchpadDisableWhileTyping = newState;
                page.backend.setHyprKeyword("input:touchpad:disable_while_typing", newState);
            }
        }
    }
}
