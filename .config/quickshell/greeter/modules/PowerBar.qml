import QtQuick
import QtQuick.Layouts
import "../common"
import "../common/components"
import "../services"

ExpressiveSurface {
    id: root

    implicitHeight: 44
    implicitWidth: powerRow.implicitWidth + Theme.spacing.sm * 2

    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerHigh
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.5)
    outlineWidth: 1

    Behavior on implicitWidth {
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: powerRow
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        // Light / Dark Mode Toggle
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            sizeSpec: "xs"
            icon: Theme.mode === "dark" ? "dark_mode" : "light_mode"
            active: Theme.mode === "light"
            variant: "tonal"
            onClicked: ConfigService.setSetting("themeMode", Theme.mode === "dark" ? "light" : "dark")
        }

        // Suspend Button
        ExpressiveButton {
            Layout.alignment: Qt.AlignVCenter
            sizeSpec: "xs"
            icon: "bedtime"
            text: PowerService.pendingAction === "suspend" ? "Confirm Suspend" : ""
            active: PowerService.pendingAction === "suspend"
            variant: PowerService.pendingAction === "suspend" ? "filled" : "text"
            horizontalPadding: PowerService.pendingAction === "suspend" ? Theme.spacing.md : Theme.spacing.sm
            onClicked: PowerService.requestAction("suspend")
        }

        // Reboot Button
        ExpressiveButton {
            Layout.alignment: Qt.AlignVCenter
            sizeSpec: "xs"
            icon: "restart_alt"
            text: PowerService.pendingAction === "reboot" ? "Confirm Reboot" : ""
            active: PowerService.pendingAction === "reboot"
            variant: PowerService.pendingAction === "reboot" ? "filled" : "text"
            horizontalPadding: PowerService.pendingAction === "reboot" ? Theme.spacing.md : Theme.spacing.sm
            onClicked: PowerService.requestAction("reboot")
        }

        // Power Off Button
        ExpressiveButton {
            Layout.alignment: Qt.AlignVCenter
            sizeSpec: "xs"
            icon: "power_settings_new"
            text: PowerService.pendingAction === "poweroff" ? "Confirm Power Off" : ""
            active: PowerService.pendingAction === "poweroff"
            variant: PowerService.pendingAction === "poweroff" ? "filled" : "text"
            horizontalPadding: PowerService.pendingAction === "poweroff" ? Theme.spacing.md : Theme.spacing.sm
            onClicked: PowerService.requestAction("poweroff")
        }
    }
}
