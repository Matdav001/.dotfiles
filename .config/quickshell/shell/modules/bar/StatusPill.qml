import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../common"
import "../../common/components"
import "../../services"

ExpressiveSurface {
    id: root

    clip: true
    implicitHeight: Theme.spacing.pillHeight
    implicitWidth: statusRow.implicitWidth + Theme.spacing.xs * 2

    function _syncAnchor() {
        for (let i = 0; i < statusRow.children.length; ++i) {
            const child = statusRow.children[i];
            if (child && typeof child._syncAnchor === "function")
                child._syncAnchor();
        }
    }

    baseRadius: Theme.shape.full
    surfaceColor: Theme.color.surfaceContainerLow
    outlineColor: Theme.withAlpha(Theme.color.outlineVariant, 0.45)
    outlineWidth: 1

    Behavior on implicitWidth {
        enabled: root.layoutReady && Theme.motion.enabled
        SpatialSpring { speed: "fast" }
    }

    component StatusItemButton: ExpressiveSurface {
        id: btn
        required property string menuId
        property bool iconOnly: true
        default property alias content: btnRow.data

        readonly property bool menuOpen: ShellState.activeBarMenu === btn.menuId
            && QsWindow.window !== null && ShellState.activeMenuScreen === QsWindow.window.screen

        function _syncAnchor() {
            if (btn.menuOpen)
                ShellState.barMenuAnchorX = btn.mapToItem(null, btn.width / 2, 0).x;
        }
        onWidthChanged: _syncAnchor()

        Layout.alignment: Qt.AlignVCenter
        interactive: true
        active: menuOpen
        clip: true

        implicitHeight: Math.max(22, Theme.spacing.pillHeight - 6)
        implicitWidth: btn.iconOnly
            ? implicitHeight
            : Math.max(implicitHeight, btnRow.implicitWidth + Theme.spacing.sm * 2 - 2)

        baseRadius: Theme.shape.full
        activeRadius: Theme.components.button.xs.squareRadius
        pressedRadius: Theme.components.button.xs.pressedRadius

        surfaceColor: menuOpen ? Theme.color.primaryContainer : "transparent"
        stateColor: menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface

        onClicked: {
            const pos = btn.mapToItem(null, btn.width / 2, 0);
            ShellState.toggleBarMenu(btn.menuId, pos.x, QsWindow.window ? QsWindow.window.screen : null);
        }

        RowLayout {
            id: btnRow
            anchors.centerIn: parent
            spacing: 4
        }
    }

    RowLayout {
        id: statusRow
        anchors.centerIn: parent
        spacing: 2

        // 1. System Info button
        StatusItemButton {
            id: sysinfoBtn
            menuId: "sysinfo"

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: "monitoring"
                iconSize: 16
                color: sysinfoBtn.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
            }
        }

        // 2. Network button
        StatusItemButton {
            id: netBtn
            menuId: "network"

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: NetworkBluetooth.networkIcon
                iconSize: 16
                fill: (NetworkBluetooth.wifiConnected || NetworkBluetooth.ethernetConnected) ? 1.0 : 0.0
                color: netBtn.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
            }
        }

        // 3. Bluetooth button
        StatusItemButton {
            id: btBtn
            menuId: "bluetooth"

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: NetworkBluetooth.bluetoothIcon
                iconSize: 16
                fill: NetworkBluetooth.btConnectedCount > 0 ? 1.0 : 0.0
                color: btBtn.menuOpen
                    ? Theme.color.onPrimaryContainer
                    : (NetworkBluetooth.btEnabled ? Theme.color.onSurface : Theme.color.onSurfaceVariant)
            }
        }

        // 4. Audio Volume button (with scroll wheel support)
        StatusItemButton {
            id: audioBtn
            menuId: "audio"
            acceptWheel: true

            onWheelScrolled: wheel => {
                if (wheel.angleDelta.y === 0)
                    return;
                const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                AudioService.adjustVolume(delta, true);
            }

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                icon: AudioService.volumeIcon
                iconSize: 17
                fill: AudioService.muted ? 0.0 : 1.0
                color: AudioService.muted && !audioBtn.menuOpen
                    ? Theme.color.error
                    : (audioBtn.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface)
            }
        }

        // 5. Battery & Power button
        StatusItemButton {
            id: batteryBtn
            menuId: "battery"
            iconOnly: !(BatteryService.available && ConfigService.showBatteryPercent)

            MaterialSymbol {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 18
                icon: BatteryService.available ? BatteryService.batteryIcon : BatteryService.powerProfileIcon
                iconSize: 17
                fill: 1.0
                color: {
                    if (batteryBtn.menuOpen)
                        return Theme.color.onPrimaryContainer;
                    if (BatteryService.available) {
                        if (BatteryService.criticalBattery)
                            return Theme.color.error;
                        if (BatteryService.charging)
                            return Theme.color.success;
                    }
                    return Theme.color.onSurface;
                }
            }

            Text {
                visible: BatteryService.available && ConfigService.showBatteryPercent
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: BatteryService.percentage + "%"
                color: batteryBtn.menuOpen ? Theme.color.onPrimaryContainer : Theme.color.onSurface
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Theme.typography.labelMedium.weight
                font.features: Theme.typography.tabularNums
            }
        }
    }
}
