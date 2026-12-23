import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 268
    readonly property string anchorSection: ConfigService.moduleSection("quickButtons") || "right"
    readonly property real anchorX: ShellState.powerBtnCenterX

    implicitHeight: powerCol.implicitHeight + Theme.spacing.md * 2

    property string pendingAction: ""

    onIsOpenChanged: {
        if (!isOpen) {
            root.pendingAction = "";
            confirmResetTimer.stop();
        }
    }

    Timer {
        id: confirmResetTimer
        interval: 4000
        repeat: false
        onTriggered: root.pendingAction = ""
    }

    function triggerPowerAction(actionId, cmd, requireConfirm) {
        if (requireConfirm && root.pendingAction !== actionId) {
            root.pendingAction = actionId;
            confirmResetTimer.restart();
            return;
        }
        root.pendingAction = "";
        confirmResetTimer.stop();
        ShellState.closeAllPopups();
        Quickshell.execDetached(cmd);
    }

    ColumnLayout {
        id: powerCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.xs

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            Layout.bottomMargin: Theme.spacing.xxs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: "power_settings_new"
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Session & Power"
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

        Repeater {
            model: [
                { id: "lock", label: "Lock Screen", icon: "lock", cmd: ["loginctl", "lock-session"], confirm: false, danger: false },
                { id: "suspend", label: "Suspend", icon: "bedtime", cmd: ["systemctl", "suspend"], confirm: true, danger: false },
                { id: "logout", label: "Log Out", icon: "logout", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"], confirm: true, danger: false },
                { id: "reboot", label: "Reboot", icon: "restart_alt", cmd: ["systemctl", "reboot"], confirm: true, danger: true },
                { id: "poweroff", label: "Power Off", icon: "power_settings_new", cmd: ["systemctl", "poweroff"], confirm: true, danger: true }
            ]

            delegate: ExpressiveSurface {
                required property var modelData
                readonly property bool isPending: root.pendingAction === modelData.id

                Layout.fillWidth: true
                implicitHeight: 42
                interactive: true
                active: isPending

                baseRadius: Theme.shape.large
                activeRadius: Theme.shape.small
                pressedRadius: Theme.shape.small

                surfaceColor: isPending
                    ? (modelData.danger ? Theme.color.errorContainer : Theme.color.primaryContainer)
                    : "transparent"
                stateColor: isPending
                    ? (modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer)
                    : Theme.color.onSurface

                onClicked: root.triggerPowerAction(modelData.id, modelData.cmd, modelData.confirm)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.md

                    MaterialSymbol {
                        icon: modelData.icon
                        iconSize: 19
                        fill: isPending ? 1.0 : 0.0
                        color: {
                            if (isPending)
                                return modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer;
                            if (modelData.danger)
                                return Theme.color.error;
                            return Theme.color.onSurfaceVariant;
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: isPending ? ("Confirm " + modelData.label + "?") : modelData.label
                        color: {
                            if (isPending)
                                return modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer;
                            return Theme.color.onSurface;
                        }
                        font.family: Theme.typography.labelLarge.family
                        font.pixelSize: Theme.typography.labelLarge.size
                        font.weight: isPending ? Font.Bold : Font.Medium
                    }
                }
            }
        }
    }
}
