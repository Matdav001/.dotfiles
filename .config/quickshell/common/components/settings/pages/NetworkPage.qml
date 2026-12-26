import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import "../../.."
import "../.."
import ".."

ColumnLayout {
    id: page
    required property var backend

    property var pendingWifiNetwork: null
    property string connectError: ""
    property bool connecting: false

    readonly property var wifiDevice: {
        const list = Networking.devices ? Networking.devices.values : null;
        if (!list)
            return null;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].type === DeviceType.Wifi)
                return list[i];
        }
        return null;
    }

    readonly property var wiredDevice: {
        const list = Networking.devices ? Networking.devices.values : null;
        if (!list)
            return null;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].type === DeviceType.Wired)
                return list[i];
        }
        return null;
    }

    function _clearPrompt() {
        connectTimer.stop();
        page.connecting = false;
        page.pendingWifiNetwork = null;
        page.connectError = "";
        wifiPwInput.text = "";
    }

    function _joinPending() {
        if (!page.pendingWifiNetwork || page.connecting || wifiPwInput.text.length === 0)
            return;
        page.connectError = "";
        page.connecting = true;
        page.pendingWifiNetwork.connectWithPsk(wifiPwInput.text);
        connectTimer.restart();
    }

    function handleEscape() {
        if (page.pendingWifiNetwork !== null) {
            page._clearPrompt();
            return true;
        }
        return false;
    }

    Component.onDestruction: {
        if (page.wifiDevice && page.wifiDevice.scannerEnabled)
            page.wifiDevice.scannerEnabled = false;
    }

    Connections {
        target: page.pendingWifiNetwork
        function onConnectedChanged() {
            if (page.pendingWifiNetwork && page.pendingWifiNetwork.connected) {
                page._clearPrompt();
                page.backend.refreshSystemInfo();
            }
        }
        function onConnectionFailed(reason) {
            connectTimer.stop();
            page.connecting = false;
            page.connectError = reason ? ("Failed to connect: " + reason) : "Failed to connect. Check passphrase.";
        }
    }

    Timer {
        id: connectTimer
        interval: 15000
        repeat: false
        onTriggered: {
            if (page.connecting) {
                page.connecting = false;
                page.connectError = "Connection timed out.";
            }
        }
    }

    spacing: Theme.spacing.md

    SettingCard {
        title: "Network Overview"

        InfoRow {
            label: "Local IPv4 Address"
            valueText: page.backend.localIpAddress
        }

        InfoRow {
            label: "Default Gateway"
            valueText: page.backend.netGateway
        }

        InfoRow {
            label: "DNS Server"
            valueText: page.backend.netDns
        }

        ToggleRow {
            title: "Wi-Fi"
            subtitle: Networking.wifiHardwareEnabled
                ? (Networking.wifiEnabled ? "Wireless networking enabled" : "Wireless networking disabled")
                : "Hardware switch disabled"
            controlEnabled: Networking.wifiHardwareEnabled
            checkedValue: Networking.wifiEnabled
            onSwitchToggled: newState => Networking.wifiEnabled = newState
        }

        ToggleRow {
            visible: page.wifiDevice !== null
            title: "Scan for Networks"
            subtitle: (page.wifiDevice && page.wifiDevice.scannerEnabled) ? "Scanning nearby access points…" : "Enable active scanning"
            checkedValue: Boolean(page.wifiDevice && page.wifiDevice.scannerEnabled)
            onSwitchToggled: newState => {
                if (page.wifiDevice)
                    page.wifiDevice.scannerEnabled = newState;
            }
        }
    }

    SettingCard {
        visible: page.wiredDevice !== null
        title: "Wired Ethernet"

        InfoRow {
            label: "Link Status"
            valueText: (page.wiredDevice && page.wiredDevice.hasLink) ? "Connected" : "No cable / Link down"
        }

        InfoRow {
            visible: Boolean(page.wiredDevice && page.wiredDevice.hasLink && page.wiredDevice.linkSpeed > 0)
            label: "Link Speed"
            valueText: page.wiredDevice ? (page.wiredDevice.linkSpeed + " Mbps") : ""
        }
    }

    SettingCard {
        visible: page.pendingWifiNetwork !== null
        title: page.pendingWifiNetwork ? ("Connect to " + page.pendingWifiNetwork.name) : "Connect"

        StyledTextField {
            id: wifiPwInput
            password: true
            placeholder: "Enter Wi-Fi passphrase"
            onAccepted: page._joinPending()
            onEscapePressed: page._clearPrompt()
        }

        Text {
            visible: page.connectError !== ""
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: page.connectError
            color: Theme.color.error
            font.family: Theme.typography.labelSmall.family
            font.pixelSize: Theme.typography.labelSmall.size
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Item { Layout.fillWidth: true }

            ExpressiveButton {
                sizeSpec: "xs"
                variant: "outlined"
                text: "Cancel"
                onClicked: page._clearPrompt()
            }

            ExpressiveButton {
                sizeSpec: "xs"
                variant: "filled"
                text: page.connecting ? "Joining..." : "Join"
                disabled: page.connecting || wifiPwInput.text.length === 0
                onClicked: page._joinPending()
            }
        }
    }

    SettingCard {
        title: "Available Networks"

        Text {
            visible: !page.wifiDevice || !Networking.wifiEnabled
            text: !page.wifiDevice ? "No Wi-Fi adapter detected." : "Turn on Wi-Fi to view available networks."
            color: Theme.color.onSurfaceVariant
            font.family: Theme.typography.bodyMedium.family
            font.pixelSize: Theme.typography.bodyMedium.size
        }

        Repeater {
            model: (page.wifiDevice && Networking.wifiEnabled) ? page.wifiDevice.networks : null

            delegate: ExpressiveSurface {
                id: netItem
                required property var modelData

                Layout.fillWidth: true
                implicitHeight: 48
                baseRadius: Theme.shape.medium
                surfaceColor: netItem.modelData.connected ? Theme.color.secondaryContainer : Theme.color.surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.md
                    anchors.rightMargin: Theme.spacing.sm
                    spacing: Theme.spacing.sm

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignVCenter
                        icon: "wifi"
                        iconSize: 18
                        fill: netItem.modelData.connected ? 1.0 : 0.0
                        color: netItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.primary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: netItem.modelData.name || "Hidden Network"
                            color: netItem.modelData.connected ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                            font.family: Theme.typography.bodyMedium.family
                            font.pixelSize: Theme.typography.bodyMedium.size
                            font.weight: netItem.modelData.connected ? Font.Bold : Font.Medium
                        }

                        Text {
                            text: (netItem.modelData.connected ? "Connected • " : (netItem.modelData.known ? "Saved • " : ""))
                                + Math.round(netItem.modelData.signalStrength * 100) + "%"
                            color: netItem.modelData.connected
                                ? Theme.withAlpha(Theme.color.onSecondaryContainer, 0.8)
                                : Theme.color.onSurfaceVariant
                            font.family: Theme.typography.labelSmall.family
                            font.pixelSize: Theme.typography.labelSmall.size
                        }
                    }

                    ExpressiveButton {
                        visible: netItem.modelData.known && !netItem.modelData.connected
                        sizeSpec: "xs"
                        variant: "text"
                        text: "Forget"
                        onClicked: netItem.modelData.forget()
                    }

                    ExpressiveButton {
                        sizeSpec: "xs"
                        variant: netItem.modelData.connected ? "outlined" : "tonal"
                        text: netItem.modelData.connected ? "Disconnect" : "Connect"
                        onClicked: {
                            const net = netItem.modelData;
                            if (net.connected) {
                                net.disconnect();
                            } else if (net.known || net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe) {
                                net.connect();
                            } else {
                                page.pendingWifiNetwork = net;
                                page.connectError = "";
                                wifiPwInput.text = "";
                                Qt.callLater(() => wifiPwInput.forceInputFocus());
                            }
                        }
                    }
                }
            }
        }
    }
}
