import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../common/components"
import "../../services"

PanelWindow {
    id: root

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusiveZone: 0

    anchors {
        top: true
        bottom: true
        right: true
    }

    // Fixed full-height surface prevents Wayland buffer resize/clipping glitches
    // while ListView displaced transitions animate remaining cards upward.
    margins {
        top: 8
        bottom: 8
        right: Theme.spacing.barMarginHorizontal
    }

    implicitWidth: 380
    color: "transparent"

    readonly property bool hasActiveToasts: NotificationService.popupModel.count > 0 && !ShellState.controlCenterOpen

    mask: Region {
        item: root.hasActiveToasts ? toastList : null
    }

    ListView {
        id: toastList
        visible: root.hasActiveToasts
        anchors.top: parent.top
        anchors.right: parent.right
        width: 364
        height: Math.min(contentHeight, Math.max(120, (root.screen ? root.screen.height : 900) - 96))
        spacing: Theme.spacing.sm
        interactive: contentHeight > height
        clip: contentHeight > height
        model: NotificationService.popupModel

        displaced: Transition {
            NumberAnimation {
                properties: "y"
                duration: Theme.motion.enabled ? 240 : 0
                easing.type: Easing.OutCubic
            }
        }

        move: Transition {
            NumberAnimation {
                properties: "y"
                duration: Theme.motion.enabled ? 240 : 0
                easing.type: Easing.OutCubic
            }
        }

        delegate: Item {
            id: toastSlot
            required property int notifId
            required property string appName
            required property string appIcon
            required property string summary
            required property string body
            required property int urgency
            required property string timestamp

            property bool _entered: false
            Component.onCompleted: Qt.callLater(() => { if (toastSlot) toastSlot._entered = true; })

            width: ListView.view ? ListView.view.width : 0
            height: card.implicitHeight

            NotificationCard {
                id: card
                width: parent.width
                notifId: toastSlot.notifId
                appName: toastSlot.appName
                appIcon: toastSlot.appIcon
                summary: toastSlot.summary
                body: toastSlot.body
                urgency: toastSlot.urgency
                timestamp: toastSlot.timestamp
                compact: false

                x: toastSlot._entered ? 0 : 28
                opacity: toastSlot._entered ? 1.0 : 0.0
                scale: toastSlot._entered ? 1.0 : 0.96
                transformOrigin: Item.TopRight

                Behavior on x {
                    enabled: Theme.motion.enabled
                    SpatialSpring { speed: "fast" }
                }
                Behavior on opacity {
                    enabled: Theme.motion.enabled
                    EffectsSpring { speed: "fast" }
                }
                Behavior on scale {
                    enabled: Theme.motion.enabled
                    SpatialSpring { speed: "fast" }
                }

                onDismissed: id => NotificationService.removePopupById(id)
            }
        }
    }
}
