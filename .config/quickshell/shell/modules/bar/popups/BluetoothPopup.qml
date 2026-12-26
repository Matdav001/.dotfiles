import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 300
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: btMenuCol.implicitHeight + Theme.spacing.md * 2

    readonly property bool discovering: NetworkBluetooth.btAdapter ? NetworkBluetooth.btAdapter.discovering : false

    function _stopDiscovery() {
        if (NetworkBluetooth.btAdapter && NetworkBluetooth.btAdapter.discovering)
            NetworkBluetooth.btAdapter.discovering = false;
    }

    onIsOpenChanged: {
        if (!isOpen)
            root._stopDiscovery();
    }

    Component.onDestruction: root._stopDiscovery()

    readonly property var pairedDevices: {
        if (!NetworkBluetooth.btEnabled || !Bluetooth.devices)
            return [];
        const all = Bluetooth.devices.values;
        const out = [];
        for (let i = 0; i < all.length; ++i) {
            const dev = all[i];
            if (dev && (dev.paired || dev.connected))
                out.push(dev);
        }
        out.sort((a, b) => (b.connected - a.connected));
        return out;
    }

    readonly property var availableDevices: {
        if (!NetworkBluetooth.btEnabled || !root.discovering || !Bluetooth.devices)
            return [];
        const all = Bluetooth.devices.values;
        const out = [];
        for (let i = 0; i < all.length; ++i) {
            const dev = all[i];
            if (dev && !dev.paired && !dev.connected && (dev.name || dev.deviceName))
                out.push(dev);
        }
        return out.slice(0, 8);
    }

    ColumnLayout {
        id: btMenuCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacing.md
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.spacing.xs
            spacing: Theme.spacing.sm

            MaterialSymbol {
                icon: NetworkBluetooth.bluetoothIcon
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Bluetooth"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveIconButton {
                visible: NetworkBluetooth.btEnabled && NetworkBluetooth.btAvailable
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: root.discovering ? "tonal" : "standard"
                active: root.discovering
                icon: "bluetooth_searching"
                onClicked: {
                    if (NetworkBluetooth.btAdapter)
                        NetworkBluetooth.btAdapter.discovering = !NetworkBluetooth.btAdapter.discovering;
                }
            }

            ExpressiveSwitch {
                checked: NetworkBluetooth.btEnabled
                enabled: NetworkBluetooth.btAvailable && !NetworkBluetooth.btBusy && !NetworkBluetooth.btBlocked
                onToggled: NetworkBluetooth.toggleBluetooth()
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

        ExpressiveSurface {
            visible: !NetworkBluetooth.btEnabled || root.pairedDevices.length === 0
            Layout.fillWidth: true
            implicitHeight: 64
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            Text {
                anchors.centerIn: parent
                text: !NetworkBluetooth.btAvailable
                    ? "No Bluetooth adapter"
                    : (NetworkBluetooth.btEnabled ? "No paired devices" : "Bluetooth is off")
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        Flickable {
            visible: NetworkBluetooth.btEnabled && root.pairedDevices.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(220, btDevCol.implicitHeight)
            contentWidth: width
            contentHeight: btDevCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: btDevCol
                width: parent.width
                spacing: Theme.spacing.xs

                Repeater {
                    model: root.pairedDevices

                    delegate: ExpressiveSurface {
                        id: pairedRow
                        required property BluetoothDevice modelData
                        readonly property bool isConnected: pairedRow.modelData ? pairedRow.modelData.connected : false
                        readonly property bool isPairing: pairedRow.modelData ? pairedRow.modelData.pairing : false

                        Layout.fillWidth: true
                        implicitHeight: 40
                        interactive: true
                        active: pairedRow.isConnected
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: pairedRow.isConnected ? Theme.color.secondaryContainer : "transparent"
                        stateColor: pairedRow.isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            if (pairedRow.modelData && !pairedRow.isPairing)
                                pairedRow.modelData.connected = !pairedRow.modelData.connected;
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                icon: pairedRow.isConnected ? "bluetooth_connected" : "bluetooth"
                                iconSize: 16
                                color: pairedRow.isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: pairedRow.modelData ? (pairedRow.modelData.name || pairedRow.modelData.deviceName || pairedRow.modelData.address) : ""
                                color: pairedRow.isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: pairedRow.isConnected ? Font.Bold : Font.Medium
                            }

                            Rectangle {
                                visible: pairedRow.isConnected && pairedRow.modelData && pairedRow.modelData.batteryAvailable
                                implicitHeight: 20
                                implicitWidth: btBatText.implicitWidth + 10
                                radius: Theme.shape.full
                                color: Theme.color.surfaceContainerHigh

                                Text {
                                    id: btBatText
                                    anchors.centerIn: parent
                                    text: (pairedRow.modelData && pairedRow.modelData.batteryAvailable) ? (Math.round(pairedRow.modelData.battery * 100) + "%") : ""
                                    color: Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                    font.features: Theme.typography.tabularNums
                                }
                            }

                            Text {
                                visible: pairedRow.isConnected || pairedRow.isPairing
                                text: pairedRow.isPairing ? "Pairing..." : "Connected"
                                color: pairedRow.isConnected ? Theme.color.onSecondaryContainer : Theme.color.primary
                                font.family: Theme.typography.labelSmall.family
                                font.pixelSize: Theme.typography.labelSmall.size
                            }
                        }
                    }
                }
            }
        }

        // Nearby unpaired devices when scanning
        ColumnLayout {
            visible: root.discovering && NetworkBluetooth.btEnabled
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            Text {
                Layout.leftMargin: Theme.spacing.xs
                text: root.availableDevices.length > 0 ? "Nearby Devices" : "Scanning for nearby devices..."
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.labelMedium.family
                font.pixelSize: Theme.typography.labelMedium.size
                font.weight: Font.DemiBold
            }

            Repeater {
                model: root.availableDevices

                delegate: ExpressiveSurface {
                    id: nearbyRow
                    required property BluetoothDevice modelData
                    readonly property bool isPairing: nearbyRow.modelData ? nearbyRow.modelData.pairing : false

                    Layout.fillWidth: true
                    implicitHeight: 38
                    interactive: true
                    baseRadius: Theme.shape.medium
                    surfaceColor: Theme.color.surfaceContainerLow

                    onClicked: {
                        if (nearbyRow.modelData && !nearbyRow.isPairing)
                            nearbyRow.modelData.pair();
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.sm
                        spacing: Theme.spacing.sm

                        MaterialSymbol {
                            icon: "bluetooth_searching"
                            iconSize: 15
                            color: Theme.color.primary
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: nearbyRow.modelData ? (nearbyRow.modelData.name || nearbyRow.modelData.deviceName || nearbyRow.modelData.address) : ""
                            color: Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                        }

                        Text {
                            text: nearbyRow.isPairing ? "Pairing..." : "Pair"
                            color: Theme.color.primary
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                            font.weight: Font.Bold
                        }
                    }
                }
            }
        }
    }
}
