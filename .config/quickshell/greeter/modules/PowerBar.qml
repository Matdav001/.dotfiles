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
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: powerRow
        anchors.centerIn: parent
        spacing: Theme.spacing.xs

        // Light / Dark Mode Toggle (in-memory only under greetd when configPath is empty)
        ExpressiveIconButton {
            Layout.alignment: Qt.AlignVCenter
            sizeSpec: "xs"
            icon: Theme.mode === "dark" ? "dark_mode" : "light_mode"
            active: Theme.mode === "light"
            variant: "tonal"
            onClicked: {
                const next = Theme.mode === "dark" ? "light" : "dark";
                if (GreeterService.isLiveGreetd || ConfigService.configPath === "")
                    ConfigService.themeMode = next;
                else
                    ConfigService.setSetting("themeMode", next);
            }
        }

        Repeater {
            model: [
                { action: "suspend",  icon: "bedtime",            confirmText: "Confirm Suspend"   },
                { action: "restart",  icon: "restart_alt",        confirmText: "Confirm Reboot",  cmd: "reboot" },
                { action: "poweroff", icon: "power_settings_new", confirmText: "Confirm Power Off" }
            ]

            delegate: ExpressiveButton {
                id: pwrBtn
                required property var modelData
                readonly property string actionId: pwrBtn.modelData.cmd || pwrBtn.modelData.action
                readonly property bool isPending: PowerService.pendingAction === pwrBtn.actionId

                Layout.alignment: Qt.AlignVCenter
                sizeSpec: "xs"
                icon: pwrBtn.modelData.icon
                text: pwrBtn.isPending ? pwrBtn.modelData.confirmText : ""
                active: pwrBtn.isPending
                variant: pwrBtn.isPending ? "filled" : "text"
                horizontalPadding: pwrBtn.isPending ? Theme.spacing.md : Theme.spacing.sm
                onClicked: PowerService.requestAction(pwrBtn.actionId)
            }
        }
    }
}
