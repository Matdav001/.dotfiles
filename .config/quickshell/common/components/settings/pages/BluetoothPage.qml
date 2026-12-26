import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btBusy: page.btAdapter !== null && (
        page.btAdapter.state === BluetoothAdapterState.Enabling
        || page.btAdapter.state === BluetoothAdapterState.Disabling
    )
    readonly property bool btBlocked: page.btAdapter !== null
        && page.btAdapter.state === BluetoothAdapterState.Blocked

    Component.onDestruction: {
        if (page.btAdapter && page.btAdapter.discovering)
            page.btAdapter.discovering = false;
    }

    spacing: Theme.spacing.md

    SettingCard {
        title: "Bluetooth Adapter"

        Text {
            visible: !page.btAdapter
            text: "No Bluetooth adapter detected."
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
        }

        ToggleRow {
            visible: page.btAdapter !== null
            title: "Bluetooth"
            subtitle: page.btAdapter ? ("Adapter: " + (page.btAdapter.name || page.btAdapter.adapterId)) : ""
            controlEnabled: !page.btBusy && !page.btBlocked
            checkedValue: Boolean(page.btAdapter && page.btAdapter.enabled)
            onSwitchToggled: newState => {
                if (!page.btAdapter || page.btBusy || page.btBlocked)
                    return;
                if (!newState && page.btAdapter.discovering)
                    page.btAdapter.discovering = false;
                page.btAdapter.enabled = newState;
            }
        }

        ToggleRow {
            visible: Boolean(page.btAdapter && page.btAdapter.enabled)
            title: "Scan for Devices"
            subtitle: (page.btAdapter && page.btAdapter.discovering) ? "Discovering nearby devices…" : "Search for new Bluetooth devices"
            checkedValue: Boolean(page.btAdapter && page.btAdapter.discovering)
            onSwitchToggled: newState => {
                if (page.btAdapter)
                    page.btAdapter.discovering = newState;
            }
        }

        ToggleRow {
            visible: Boolean(page.btAdapter && page.btAdapter.enabled)
            title: "Discoverable"
            subtitle: "Allow nearby devices to find this computer"
            checkedValue: Boolean(page.btAdapter && page.btAdapter.discoverable)
            onSwitchToggled: newState => {
                if (page.btAdapter)
                    page.btAdapter.discoverable = newState;
            }
        }
    }

    SettingCard {
        visible: Boolean(page.btAdapter && page.btAdapter.enabled)
        title: "Devices"

        Repeater {
            model: (page.btAdapter && page.btAdapter.enabled) ? Bluetooth.devices : null

            delegate: ExpressiveSurface {
                id: btItem
                required property BluetoothDevice modelData
                readonly property bool isBusy: Boolean(btItem.modelData && (
                    btItem.modelData.pairing
                    || btItem.modelData.state === BluetoothDeviceState.Connecting
                    || btItem.modelData.state === BluetoothDeviceState.Disconnecting
                ))

                Layout.fillWidth: true
                implicitHeight: 52
                baseRadius: Theme.shape.medium
                surfaceColor: btItem.modelData.connected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.sm
                    spacing: Theme.spacing.sm

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        icon: btItem.modelData.connected ? "bluetooth_connected" : "bluetooth"
                        iconSize: 18
                        fill: btItem.modelData.connected ? 1.0 : 0.0
                        color: btItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.primary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: btItem.modelData.name || btItem.modelData.deviceName || btItem.modelData.address
                            color: btItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.bodyMedium.family
                            font.pixelSize: Theme.typography.bodyMedium.size
                            font.weight: btItem.modelData.connected ? Font.Bold : Font.Medium
                        }

                        Text {
                            text: {
                                let parts = [];
                                if (btItem.modelData.pairing) parts.push("Pairing...");
                                else if (btItem.modelData.connected) parts.push("Connected");
                                else if (btItem.modelData.paired) parts.push("Paired");
                                else parts.push(btItem.modelData.address);
                                if (btItem.modelData.batteryAvailable)
                                    parts.push(Math.round(btItem.modelData.battery * 100) + "% battery");
                                return parts.join(" • ");
                            }
                            color: btItem.modelData.connected
                                ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                                : Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }

                    ExpressiveButton {
                        visible: btItem.modelData.paired && !btItem.modelData.connected && !btItem.isBusy
                        sizeSpec: "xs"
                        variant: "text"
                        text: "Forget"
                        onClicked: btItem.modelData.forget()
                    }

                    ExpressiveButton {
                        sizeSpec: "xs"
                        variant: btItem.modelData.connected ? "outlined" : "tonal"
                        text: {
                            if (btItem.modelData.pairing) return "Cancel";
                            if (btItem.modelData.state === BluetoothDeviceState.Connecting) return "Connecting...";
                            if (btItem.modelData.state === BluetoothDeviceState.Disconnecting) return "Disconnecting...";
                            if (btItem.modelData.connected) return "Disconnect";
                            return btItem.modelData.paired ? "Connect" : "Pair";
                        }
                        disabled: btItem.modelData.state === BluetoothDeviceState.Connecting
                            || btItem.modelData.state === BluetoothDeviceState.Disconnecting
                        onClicked: {
                            const dev = btItem.modelData;
                            if (dev.pairing)
                                dev.cancelPair();
                            else if (dev.connected)
                                dev.disconnect();
                            else if (dev.paired)
                                dev.connect();
                            else
                                dev.pair();
                        }
                    }
                }
            }
        }
    }
}
