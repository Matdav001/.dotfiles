import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: false
    readonly property int popupWidth: 310
    readonly property string anchorSection: ConfigService.moduleSection("status") || "right"
    readonly property real anchorX: ShellState.barMenuAnchorX

    implicitHeight: networkMenuCol.implicitHeight + Theme.spacing.md * 2

    property var wifiNetworks: []
    property bool scanning: false
    property string passwordTargetSsid: ""
    property bool showPassword: false
    property string connectError: ""
    property bool connecting: false
    property var _activeWifiNetwork: null

    function _findNativeWifiNetwork(ssid) {
        const devs = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devs.length; ++i) {
            const d = devs[i];
            if (d && d.type === DeviceType.Wifi && d.networks) {
                const nets = d.networks.values;
                for (let j = 0; j < nets.length; ++j) {
                    if (nets[j] && nets[j].name === ssid)
                        return nets[j];
                }
            }
        }
        return null;
    }

    function _clearPasswordPrompt() {
        root.passwordTargetSsid = "";
        root.showPassword = false;
        root.connectError = "";
        passwordInput.text = "";
    }

    function scanWifi() {
        if (!root.isOpen)
            return;
        if (!NetworkBluetooth.wifiEnabled) {
            root.wifiNetworks = [];
            return;
        }
        if (!wifiListProc.running) {
            root.scanning = true;
            wifiListProc.running = true;
        }
    }

    function connectToNetwork(ssid, password, isSecured) {
        if (root.connecting)
            return;
        root.connectError = "";
        if (password && password.length > 0) {
            const nativeNet = root._findNativeWifiNetwork(ssid);
            if (nativeNet && typeof nativeNet.connectWithPsk === "function") {
                root.connecting = true;
                root._activeWifiNetwork = nativeNet;
                nativeNet.connectWithPsk(password);
                nativeConnectTimer.restart();
                return;
            }
            // Fallback: pass PSK via stdin (never in process argv)
            root.connecting = true;
            wifiConnectProc.attemptedSsid = ssid;
            wifiConnectProc.usedPassword = true;
            wifiConnectProc.wasSecured = true;
            wifiConnectProc.passwordToWrite = password + "\n";
            wifiConnectProc.stdinEnabled = true;
            wifiConnectProc.command = ["nmcli", "-w", "15", "dev", "wifi", "connect", ssid, "--ask"];
            wifiConnectProc.running = true;
            return;
        }
        root.connecting = true;
        wifiConnectProc.attemptedSsid = ssid;
        wifiConnectProc.usedPassword = false;
        wifiConnectProc.wasSecured = Boolean(isSecured);
        wifiConnectProc.passwordToWrite = "";
        wifiConnectProc.stdinEnabled = false;
        wifiConnectProc.command = ["nmcli", "-w", "15", "dev", "wifi", "connect", ssid];
        wifiConnectProc.running = true;
    }

    function disconnectWifi(ssid) {
        if (root.connecting || wifiConnectProc.running)
            return;
        root.connecting = true;
        wifiConnectProc.attemptedSsid = "";
        wifiConnectProc.usedPassword = false;
        wifiConnectProc.wasSecured = false;
        wifiConnectProc.passwordToWrite = "";
        wifiConnectProc.stdinEnabled = false;
        if (NetworkBluetooth.wifiDeviceName !== "")
            wifiConnectProc.command = ["nmcli", "device", "disconnect", NetworkBluetooth.wifiDeviceName];
        else
            wifiConnectProc.command = ["nmcli", "connection", "down", ssid];
        wifiConnectProc.running = true;
    }

    onIsOpenChanged: {
        if (root.isOpen) {
            NetworkBluetooth.refresh();
            root.scanWifi();
        } else {
            wifiRescanDelay.stop();
            nativeConnectTimer.stop();
            root._activeWifiNetwork = null;
            root._clearPasswordPrompt();
        }
    }

    Connections {
        target: root._activeWifiNetwork
        function onConnectedChanged() {
            if (root._activeWifiNetwork && root._activeWifiNetwork.connected) {
                nativeConnectTimer.stop();
                root.connecting = false;
                root._activeWifiNetwork = null;
                root._clearPasswordPrompt();
                NetworkBluetooth.refresh();
                if (root.isOpen)
                    root.scanWifi();
            }
        }
        function onConnectionFailed() {
            nativeConnectTimer.stop();
            root.connecting = false;
            const failedSsid = root.passwordTargetSsid;
            root._activeWifiNetwork = null;
            if (root.isOpen && failedSsid !== "")
                root.connectError = "Failed to connect to " + failedSsid;
        }
    }

    Timer {
        id: nativeConnectTimer
        interval: 15000
        repeat: false
        onTriggered: {
            if (root.connecting && root._activeWifiNetwork) {
                root.connecting = false;
                const ssid = root.passwordTargetSsid;
                root._activeWifiNetwork = null;
                if (root.isOpen && ssid !== "")
                    root.connectError = "Connection timed out for " + ssid;
                NetworkBluetooth.refresh();
            }
        }
    }

    Process {
        id: wifiListProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
        environment: ({ LC_ALL: "C" })
        property var collected: []
        property var seenSsids: ({})
        onStarted: {
            collected = [];
            seenSsids = ({});
        }
        stdout: SplitParser {
            onRead: line => {
                const parts = NetworkBluetooth.splitNmcli(line.trim());
                if (parts.length < 4)
                    return;
                const inUse = parts[0] === "*";
                const security = parts[parts.length - 1];
                const signal = parseInt(parts[parts.length - 2], 10) || 0;
                const ssid = parts.slice(1, parts.length - 2).join(":");
                if (!ssid || wifiListProc.seenSsids[ssid])
                    return;
                wifiListProc.seenSsids[ssid] = true;
                wifiListProc.collected.push({
                    ssid: ssid,
                    signal: signal,
                    secured: security !== "" && security !== "--",
                    inUse: inUse
                });
            }
        }
        onExited: {
            wifiListProc.collected.sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal));
            root.wifiNetworks = wifiListProc.collected.slice(0, 8);
            root.scanning = false;
        }
    }

    Process {
        id: wifiConnectProc
        environment: ({ LC_ALL: "C" })
        property string attemptedSsid: ""
        property bool usedPassword: false
        property bool wasSecured: false
        property string passwordToWrite: ""

        onStarted: {
            if (passwordToWrite.length > 0) {
                write(passwordToWrite);
                passwordToWrite = "";
                stdinEnabled = false;
            }
        }
        onExited: exitCode => {
            root.connecting = false;
            NetworkBluetooth.refresh();
            if (!root.isOpen)
                return;
            if (exitCode !== 0 && attemptedSsid !== "") {
                if (!usedPassword && wasSecured) {
                    root.passwordTargetSsid = attemptedSsid;
                    root.connectError = "";
                    Qt.callLater(() => { if (root.isOpen) passwordInput.forceActiveFocus(); });
                } else {
                    root.connectError = "Failed to connect to " + attemptedSsid;
                }
            } else {
                root._clearPasswordPrompt();
            }
            root.scanWifi();
        }
    }

    Timer {
        id: wifiRescanDelay
        interval: 1200
        repeat: false
        onTriggered: root.scanWifi()
    }

    ColumnLayout {
        id: networkMenuCol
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
                icon: NetworkBluetooth.networkIcon
                iconSize: 18
                fill: 1.0
                color: Theme.color.primary
            }

            Text {
                Layout.fillWidth: true
                text: "Network"
                color: Theme.color.onSurface
                font.family: Theme.typography.titleSmall.family
                font.pixelSize: Theme.typography.titleSmall.size
                font.weight: Font.Bold
            }

            ExpressiveIconButton {
                visible: NetworkBluetooth.wifiEnabled
                size: 28
                iconSize: 16
                sizeSpec: "xs"
                variant: "standard"
                icon: "refresh"
                onClicked: root.scanWifi()
            }

            ExpressiveSwitch {
                checked: NetworkBluetooth.wifiEnabled
                onToggled: newState => {
                    NetworkBluetooth.toggleWifi();
                    if (!newState) {
                        wifiRescanDelay.stop();
                        root.wifiNetworks = [];
                        root._clearPasswordPrompt();
                    } else {
                        wifiRescanDelay.restart();
                    }
                }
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

        // Active status summary
        ExpressiveSurface {
            Layout.fillWidth: true
            implicitHeight: 44
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacing.md
                anchors.rightMargin: Theme.spacing.md
                spacing: Theme.spacing.sm

                MaterialSymbol {
                    icon: NetworkBluetooth.ethernetConnected ? "lan" : NetworkBluetooth.networkIcon
                    iconSize: 18
                    fill: (NetworkBluetooth.wifiConnected || NetworkBluetooth.ethernetConnected) ? 1.0 : 0.0
                    color: (NetworkBluetooth.wifiConnected || NetworkBluetooth.ethernetConnected)
                        ? Theme.color.primary : Theme.color.onSurfaceVariant
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: NetworkBluetooth.ethernetConnected
                        ? "Ethernet Connected"
                        : (NetworkBluetooth.wifiConnected ? NetworkBluetooth.wifiSsid : (NetworkBluetooth.wifiEnabled ? (root.scanning ? "Scanning..." : "Not connected") : "Wi-Fi is off"))
                    color: Theme.color.onSurface
                    font.family: Theme.typography.labelLarge.family
                    font.pixelSize: Theme.typography.labelLarge.size
                    font.weight: Font.Medium
                }

                ExpressiveSurface {
                    visible: NetworkBluetooth.ipAddress !== ""
                    interactive: true
                    implicitHeight: 22
                    implicitWidth: ipText.implicitWidth + 12
                    baseRadius: Theme.shape.full
                    surfaceColor: Theme.color.surfaceContainerHigh
                    onClicked: ClipboardService.copyText(NetworkBluetooth.ipAddress)

                    Text {
                        id: ipText
                        anchors.centerIn: parent
                        text: NetworkBluetooth.ipAddress
                        color: Theme.color.onSurfaceVariant
                        font.family: Theme.typography.labelSmall.family
                        font.pixelSize: Theme.typography.labelSmall.size
                        font.features: Theme.typography.tabularNums
                    }
                }
            }
        }

        // Inline Wi-Fi password prompt
        ExpressiveSurface {
            visible: root.passwordTargetSsid !== ""
            Layout.fillWidth: true
            implicitHeight: pwCol.implicitHeight + Theme.spacing.sm * 2
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerHigh

            ColumnLayout {
                id: pwCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.xs

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: "Password for " + root.passwordTargetSsid
                    color: Theme.color.onSurface
                    font.family: Theme.typography.labelMedium.family
                    font.pixelSize: Theme.typography.labelMedium.size
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.shape.medium
                    color: Theme.color.surfaceContainerLowest
                    border.width: passwordInput.activeFocus ? 2 : 1
                    border.color: passwordInput.activeFocus ? Theme.color.primary : Theme.color.outlineVariant

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacing.sm
                        anchors.rightMargin: Theme.spacing.xs
                        spacing: Theme.spacing.xs

                        TextInput {
                            id: passwordInput
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                            color: Theme.color.onSurface
                            selectionColor: Theme.color.primaryContainer
                            selectedTextColor: Theme.color.onPrimaryContainer
                            font.family: Theme.typography.bodySmall.family
                            font.pixelSize: Theme.typography.bodySmall.size
                            clip: true
                            onAccepted: {
                                if (text.length > 0)
                                    root.connectToNetwork(root.passwordTargetSsid, text, true);
                            }
                            Keys.onEscapePressed: event => {
                                root._clearPasswordPrompt();
                                event.accepted = true;
                            }
                        }

                        ExpressiveIconButton {
                            size: 24
                            iconSize: 14
                            sizeSpec: "xs"
                            variant: "standard"
                            icon: root.showPassword ? "visibility_off" : "visibility"
                            onClicked: root.showPassword = !root.showPassword
                        }
                    }
                }

                Text {
                    visible: root.connectError !== ""
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: root.connectError
                    color: Theme.color.error
                    font.family: Theme.typography.labelSmall.family
                    font.pixelSize: Theme.typography.labelSmall.size
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.xs

                    Item { Layout.fillWidth: true }

                    ExpressiveButton {
                        sizeSpec: "xs"
                        variant: "text"
                        text: "Cancel"
                        onClicked: root._clearPasswordPrompt()
                    }

                    ExpressiveButton {
                        sizeSpec: "xs"
                        variant: "filled"
                        text: root.connecting ? "Connecting..." : "Connect"
                        disabled: root.connecting || passwordInput.text.length === 0
                        onClicked: root.connectToNetwork(root.passwordTargetSsid, passwordInput.text, true)
                    }
                }
            }
        }

        // Empty state when Wi-Fi is on but no networks found
        ExpressiveSurface {
            visible: NetworkBluetooth.wifiEnabled && !root.scanning && root.wifiNetworks.length === 0
            Layout.fillWidth: true
            implicitHeight: 56
            baseRadius: Theme.shape.large
            surfaceColor: Theme.color.surfaceContainerLow

            Text {
                anchors.centerIn: parent
                text: "No Wi-Fi networks found"
                color: Theme.color.onSurfaceVariant
                font.family: Theme.typography.bodySmall.family
                font.pixelSize: Theme.typography.bodySmall.size
            }
        }

        // Wi-Fi list
        Flickable {
            visible: NetworkBluetooth.wifiEnabled && root.wifiNetworks.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(220, wifiNetCol.implicitHeight)
            contentWidth: width
            contentHeight: wifiNetCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            ColumnLayout {
                id: wifiNetCol
                width: parent.width
                spacing: Theme.spacing.xs

                Repeater {
                    model: root.wifiNetworks

                    delegate: ExpressiveSurface {
                        id: netRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 38
                        interactive: true
                        active: netRow.modelData.inUse
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: netRow.modelData.inUse ? Theme.color.secondaryContainer : "transparent"
                        stateColor: netRow.modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            if (root.connecting || wifiConnectProc.running)
                                return;
                            if (netRow.modelData.inUse)
                                root.disconnectWifi(netRow.modelData.ssid);
                            else
                                root.connectToNetwork(netRow.modelData.ssid, "", netRow.modelData.secured);
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                icon: netRow.modelData.signal >= 75 ? "network_wifi"
                                    : (netRow.modelData.signal >= 50 ? "network_wifi_3_bar"
                                    : (netRow.modelData.signal >= 25 ? "network_wifi_2_bar" : "network_wifi_1_bar"))
                                iconSize: 16
                                color: netRow.modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: netRow.modelData.ssid
                                color: netRow.modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: netRow.modelData.inUse ? Font.Bold : Font.Medium
                            }

                            MaterialSymbol {
                                visible: netRow.modelData.secured && !netRow.modelData.inUse
                                icon: "lock"
                                iconSize: 13
                                color: Theme.color.onSurfaceVariant
                            }

                            MaterialSymbol {
                                visible: netRow.modelData.inUse
                                icon: "check"
                                iconSize: 16
                                color: Theme.color.onSecondaryContainer
                            }
                        }
                    }
                }
            }
        }
    }
}
