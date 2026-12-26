import QtQuick
import QtQuick.Layouts
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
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

    function triggerPowerAction(actionId) {
        const requireConfirm = actionId !== "lock";
        if (requireConfirm && root.pendingAction !== actionId) {
            root.pendingAction = actionId;
            confirmResetTimer.restart();
            return;
        }
        root.pendingAction = "";
        confirmResetTimer.stop();
        ShellState.closeAllPopups();
        SystemActionsService.executePowerAction(actionId);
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
            model: SystemActionsService.powerActions

            delegate: ExpressiveSurface {
                id: actionRow
                required property var modelData
                readonly property bool isPending: root.pendingAction === actionRow.modelData.id

                Layout.fillWidth: true
                implicitHeight: 42
                interactive: true
                active: actionRow.isPending

                baseRadius: Theme.shape.large
                activeRadius: Theme.shape.small
                pressedRadius: Theme.shape.small

                surfaceColor: actionRow.isPending
                    ? (actionRow.modelData.danger ? Theme.color.errorContainer : Theme.color.primaryContainer)
                    : "transparent"
                stateColor: actionRow.isPending
                    ? (actionRow.modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer)
                    : Theme.color.onSurface

                onClicked: root.triggerPowerAction(actionRow.modelData.id)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.md
                    spacing: Theme.spacing.md

                    MaterialSymbol {
                        icon: actionRow.modelData.icon
                        iconSize: 19
                        fill: actionRow.isPending ? 1.0 : 0.0
                        color: {
                            if (actionRow.isPending)
                                return actionRow.modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer;
                            if (actionRow.modelData.danger)
                                return Theme.color.error;
                            return Theme.color.onSurfaceVariant;
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: actionRow.isPending ? ("Confirm " + actionRow.modelData.label + "?") : actionRow.modelData.label
                        color: {
                            if (actionRow.isPending)
                                return actionRow.modelData.danger ? Theme.color.onErrorContainer : Theme.color.onPrimaryContainer;
                            return Theme.color.onSurface;
                        }
                        font.family: Theme.typography.labelLarge.family
                        font.pixelSize: Theme.typography.labelLarge.size
                        font.weight: actionRow.isPending ? Font.Bold : Font.Medium
                    }
                }
            }
        }
    }
}
