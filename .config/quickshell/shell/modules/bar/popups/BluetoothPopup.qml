import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
    readonly property int popupWidth: 300
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: btMenuCol.implicitHeight + Theme.spacing.md * 2

    readonly property bool discovering: NetworkBluetooth.btAdapter ? NetworkBluetooth.btAdapter.discovering : false

    onIsOpenChanged: {
        if (!isOpen && NetworkBluetooth.btAdapter && NetworkBluetooth.btAdapter.discovering)
            NetworkBluetooth.btAdapter.discovering = false;
    }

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
                enabled: NetworkBluetooth.btAvailable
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
                        required property BluetoothDevice modelData
                        readonly property bool isConnected: modelData ? modelData.connected : false

                        Layout.fillWidth: true
                        implicitHeight: 40
                        interactive: true
                        active: isConnected
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: isConnected ? Theme.color.secondaryContainer : "transparent"
                        stateColor: isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            if (modelData)
                                modelData.connected = !modelData.connected;
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                icon: isConnected ? "bluetooth_connected" : "bluetooth"
                                iconSize: 16
                                color: isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: modelData ? (modelData.name || modelData.deviceName || modelData.address) : ""
                                color: isConnected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: isConnected ? Font.Bold : Font.Medium
                            }

                            Rectangle {
                                visible: isConnected && modelData && modelData.batteryAvailable
                                implicitHeight: 20
                                implicitWidth: btBatText.implicitWidth + 10
                                radius: Theme.shape.full
                                color: Theme.color.surfaceContainerHigh

                                Text {
                                    id: btBatText
                                    anchors.centerIn: parent
                                    text: (modelData && modelData.batteryAvailable) ? (Math.round(modelData.battery * 100) + "%") : ""
                                    color: Theme.color.onSurfaceVariant
                                    font.family: Theme.typography.labelSmall.family
                                    font.pixelSize: Theme.typography.labelSmall.size
                                    font.features: Theme.typography.tabularNums
                                }
                            }

                            Text {
                                visible: isConnected || (modelData && modelData.pairing)
                                text: (modelData && modelData.pairing) ? "Pairing..." : "Connected"
                                color: Theme.color.onSecondaryContainer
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
                    required property BluetoothDevice modelData
                    Layout.fillWidth: true
                    implicitHeight: 38
                    interactive: true
                    baseRadius: Theme.shape.medium
                    surfaceColor: Theme.color.surfaceContainerLow

                    onClicked: {
                        if (modelData)
                            modelData.pair();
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
                            text: modelData ? (modelData.name || modelData.deviceName || modelData.address) : ""
                            color: Theme.color.onSurface
                            font.family: Theme.typography.labelLarge.family
                            font.pixelSize: Theme.typography.labelLarge.size
                        }

                        Text {
                            text: (modelData && modelData.pairing) ? "Pairing..." : "Pair"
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
