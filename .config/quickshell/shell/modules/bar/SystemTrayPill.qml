import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../common"
import "../../common/components"

ExpressiveSurface {
    id: root

    property var parentWindow: null
    readonly property var trayItems: SystemTray.items
    readonly property bool shouldShow: trayRepeater.count > 0

    visible: root.shouldShow
    clip: true
    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: root.shouldShow ? (trayRow.implicitWidth + Theme.spacing.sm * 2) : 0

    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1

    Behavior on implicitWidth {
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: trayRow
        anchors.right: parent.right
        anchors.rightMargin: Theme.spacing.sm
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            id: trayRepeater
            model: root.trayItems

            delegate: ExpressiveSurface {
                id: itemButton
                required property SystemTrayItem modelData

                readonly property int _btnSize: Math.max(22, Theme.spacing.pillHeight - 6)
                implicitWidth: _btnSize
                implicitHeight: _btnSize
                baseRadius: Theme.shape.full
                pressedRadius: Theme.components.button.xs.pressedRadius
                surfaceColor: "transparent"
                interactive: true
                acceptWheel: true

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: itemButton.modelData ? itemButton.modelData.icon : ""
                }

                onClicked: {
                    if (!itemButton.modelData)
                        return;
                    if (itemButton.modelData.onlyMenu && itemButton.modelData.hasMenu && root.parentWindow) {
                        const pos = itemButton.mapToItem(null, 0, itemButton.height + 4);
                        itemButton.modelData.display(root.parentWindow, Math.round(pos.x), Math.round(pos.y));
                    } else {
                        itemButton.modelData.activate();
                    }
                }

                onRightClicked: {
                    if (itemButton.modelData && itemButton.modelData.hasMenu && root.parentWindow) {
                        const pos = itemButton.mapToItem(null, 0, itemButton.height + 4);
                        itemButton.modelData.display(root.parentWindow, Math.round(pos.x), Math.round(pos.y));
                    } else if (itemButton.modelData) {
                        itemButton.modelData.secondaryActivate();
                    }
                }

                onWheelScrolled: wheel => {
                    if (itemButton.modelData) {
                        itemButton.modelData.scroll(wheel.angleDelta.y, false);
                    }
                }
            }
        }
    }
}
