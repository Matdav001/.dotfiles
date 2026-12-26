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
        title: "Notifications & Popups"

        ToggleRow {
            title: "Do Not Disturb"
            subtitle: "Silence desktop notification popups while keeping history"
            settingKey: "dndEnabled"
            checkedValue: ConfigService.dndEnabled
        }

        ToggleRow {
            title: "Allow Critical in DND"
            subtitle: "Always show urgent/critical notifications even when DND is on"
            settingKey: "criticalBypassDnd"
            checkedValue: ConfigService.criticalBypassDnd
        }

        SliderRow {
            title: "Max Simultaneous Popups"
            settingKey: "maxNotificationPopups"
            fromValue: 1
            toValue: 8
            stepSize: 1
            currentValue: ConfigService.maxNotificationPopups
        }

        SliderRow {
            title: "Popup Auto-Expire Timeout"
            subtitle: "How long toast popups remain visible before expiring"
            settingKey: "notificationTimeoutMs"
            fromValue: 1500
            toValue: 15000
            stepSize: 500
            unitSuffix: " ms"
            currentValue: ConfigService.notificationTimeoutMs
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Text {
                Layout.fillWidth: true
                text: "Test Delivery"
                font.family: Theme.typography.bodyMedium.family
                font.pixelSize: Theme.typography.bodyMedium.size
                font.weight: Font.Medium
                color: Theme.color.onSurface
            }

            ExpressiveButton {
                sizeSpec: "xs"
                icon: "notifications"
                text: "Normal Test"
                variant: "tonal"
                onClicked: page.backend.runAction(["notify-send", "Quickshell Settings", "Notification popups are working."], false)
            }

            ExpressiveButton {
                sizeSpec: "xs"
                icon: "notifications"
                text: "Critical Test"
                variant: "outlined"
                onClicked: page.backend.runAction(["notify-send", "-u", "critical", "Critical Alert", "Critical notifications bypass DND when enabled."], false)
            }
        }
    }
}
