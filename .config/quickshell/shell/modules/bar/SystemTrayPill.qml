import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    readonly property var trayItems: SystemTray.items
    readonly property bool shouldShow: trayRepeater.count > 0
    readonly property int _btnSize: Math.max(22, Theme.spacing.pillHeight - 6)
    readonly property int _padH: Math.max(2, Math.round((Theme.spacing.pillHeight - root._btnSize) / 2))

    function _syncAnchor() {
        for (let i = 0; i < trayRepeater.count; ++i) {
            const btn = trayRepeater.itemAt(i);
            if (btn && typeof btn._syncAnchor === "function")
                btn._syncAnchor();
        }
    }

    visible: root.shouldShow
    clip: true
    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: root.shouldShow ? (trayRow.implicitWidth + root._padH * 2) : 0

    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    RowLayout {
        id: trayRow
        anchors.centerIn: parent
        spacing: Theme.spacing.xxs

        Repeater {
            id: trayRepeater
            model: root.trayItems

            delegate: ExpressiveSurface {
                id: itemButton
                required property SystemTrayItem modelData

                readonly property bool menuOpen: ShellState.activeBarMenu === "traymenu"
                    && ShellState.activeTrayItem === itemButton.modelData
                    && QsWindow.window !== null
                    && ShellState.activeMenuScreen === QsWindow.window.screen

                function _syncAnchor() {
                    if (itemButton.menuOpen)
                        ShellState.barMenuAnchorX = itemButton.mapToItem(null, itemButton.width / 2, 0).x;
                }
                onWidthChanged: _syncAnchor()

                implicitWidth: root._btnSize
                implicitHeight: root._btnSize
                active: itemButton.menuOpen
                baseRadius: Theme.shape.full
                activeRadius: Theme.components.button.xs.squareRadius
                pressedRadius: Theme.components.button.xs.pressedRadius
                surfaceColor: itemButton.menuOpen ? Theme.color.primaryContainer : "transparent"
                stateColor: itemButton.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
                interactive: true
                acceptWheel: true
                acceptRightClick: true

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: itemButton.modelData ? itemButton.modelData.icon : ""
                }

                onClicked: {
                    if (!itemButton.modelData)
                        return;
                    if (itemButton.modelData.onlyMenu && itemButton.modelData.hasMenu) {
                        const pos = itemButton.mapToItem(null, itemButton.width / 2, 0);
                        ShellState.toggleTrayMenu(itemButton.modelData, pos.x, QsWindow.window ? QsWindow.window.screen : null);
                    } else {
                        itemButton.modelData.activate();
                    }
                }

                onRightClicked: {
                    if (!itemButton.modelData)
                        return;
                    if (itemButton.modelData.hasMenu) {
                        const pos = itemButton.mapToItem(null, itemButton.width / 2, 0);
                        ShellState.toggleTrayMenu(itemButton.modelData, pos.x, QsWindow.window ? QsWindow.window.screen : null);
                    } else {
                        itemButton.modelData.secondaryActivate();
                    }
                }

                onWheelScrolled: wheel => {
                    if (!itemButton.modelData)
                        return;
                    if (wheel.angleDelta.y !== 0)
                        itemButton.modelData.scroll(wheel.angleDelta.y, false);
                    else if (wheel.angleDelta.x !== 0)
                        itemButton.modelData.scroll(wheel.angleDelta.x, true);
                }
            }
        }
    }
}
