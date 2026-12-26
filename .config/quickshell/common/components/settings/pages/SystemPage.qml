import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    spacing: Theme.spacing.md

    SettingCard {
        title: "Date & Time"

        ToggleRow {
            title: "Automatic Network Time (NTP)"
            subtitle: "Synchronize system clock automatically"
            checkedValue: page.backend.ntpEnabled
            onSwitchToggled: newState => {
                page.backend.ntpEnabled = newState;
                page.backend.runAction(["timedatectl", "set-ntp", newState ? "true" : "false"], true);
            }
        }

        InfoRow {
            label: "Timezone"
            valueText: page.backend.systemTimezone
        }

        InfoRow {
            label: "System Locale"
            valueText: page.backend.sysLocale
        }

        SegmentedRow {
            title: "Quick Timezone"
            currentValue: page.backend.systemTimezone
            options: [
                { value: "UTC", label: "UTC" },
                { value: "America/Sao_Paulo", label: "Sao Paulo" },
                { value: "America/New_York", label: "New York" },
                { value: "Europe/London", label: "London" }
            ]
            onOptionSelected: val => {
                page.backend.systemTimezone = val;
                page.backend.runAction(["timedatectl", "set-timezone", val], true);
            }
        }
    }

    SettingCard {
        title: "Storage & Disk Usage"

        InfoRow {
            label: "Root (/)"
            valueText: page.backend.sysDiskRoot
        }

        InfoRow {
            label: "Home (/home)"
            valueText: page.backend.sysDiskHome
        }
    }

    SettingCard {
        title: "Default Applications"

        InfoRow {
            label: "Web Browser"
            valueText: page.backend.defaultBrowser
        }

        InfoRow {
            label: "File Manager"
            valueText: page.backend.defaultFileManager
        }
    }

    SettingCard {
        title: "About This System"

        InfoRow {
            label: "Operating System"
            valueText: page.backend.sysOsName
        }

        InfoRow {
            label: "Hostname"
            valueText: page.backend.sysHostname
        }

        InfoRow {
            label: "Kernel"
            valueText: page.backend.sysKernel
        }

        InfoRow {
            label: "Processor"
            valueText: page.backend.sysCpu
        }

        InfoRow {
            label: "Graphics (GPU)"
            valueText: page.backend.sysGpu
        }

        InfoRow {
            label: "Memory Usage"
            valueText: page.backend.sysMemory
        }

        InfoRow {
            label: "Uptime"
            valueText: page.backend.sysUptime
        }

        InfoRow {
            label: "User"
            valueText: Quickshell.env("USER") || "unknown"
        }

        InfoRow {
            label: "Desktop Session"
            valueText: Quickshell.env("XDG_CURRENT_DESKTOP") || Quickshell.env("XDG_SESSION_DESKTOP") || "Wayland"
        }

        InfoRow {
            label: "Config File"
            valueText: ConfigService.configPath
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            ExpressiveButton {
                Layout.fillWidth: true
                sizeSpec: "s"
                variant: "tonal"
                icon: "restart_alt"
                text: "Refresh System Info"
                onClicked: page.backend.refreshSystemInfo()
            }

            ExpressiveButton {
                Layout.fillWidth: true
                sizeSpec: "s"
                variant: "outlined"
                text: "Open Config Folder"
                onClicked: page.backend.openConfigFolder()
            }
        }
    }
}
