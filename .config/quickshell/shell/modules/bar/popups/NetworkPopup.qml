import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../../common"
import "../../../common/components"
import "../../../services"

Item {
    id: root

    property bool isOpen: true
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

    function scanWifi() {
        if (!NetworkBluetooth.wifiEnabled) {
            wifiNetworks = [];
            return;
        }
        if (!wifiListProc.running) {
            scanning = true;
            wifiListProc.running = true;
        }
    }

    function connectToNetwork(ssid, password) {
        if (wifiConnectProc.running)
            return;
        root.connectError = "";
        root.connecting = true;
        wifiConnectProc.attemptedSsid = ssid;
        wifiConnectProc.usedPassword = Boolean(password && password.length > 0);
        if (password && password.length > 0)
            wifiConnectProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        else
            wifiConnectProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        wifiConnectProc.running = true;
    }

    onIsOpenChanged: {
        if (!isOpen) {
            root.passwordTargetSsid = "";
            root.connectError = "";
            passwordInput.text = "";
        }
    }

    Component.onCompleted: {
        NetworkBluetooth.refresh();
        scanWifi();
    }

    Process {
        id: wifiListProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
        property var collected: []
        property var seenSsids: ({})
        onStarted: {
            collected = [];
            seenSsids = ({});
        }
        stdout: SplitParser {
            onRead: line => {
                const parts = NetworkBluetooth._splitNmcli(line.trim());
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
        property string attemptedSsid: ""
        property bool usedPassword: false
        property bool wasSecured: false
        onExited: exitCode => {
            root.connecting = false;
            if (exitCode !== 0 && attemptedSsid !== "") {
                if (!usedPassword && wasSecured) {
                    root.passwordTargetSsid = attemptedSsid;
                    root.connectError = "";
                    Qt.callLater(() => passwordInput.forceActiveFocus());
                } else {
                    root.connectError = "Failed to connect to " + attemptedSsid;
                }
            } else {
                root.passwordTargetSsid = "";
                root.connectError = "";
                passwordInput.text = "";
            }
            NetworkBluetooth.refresh();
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
                onToggled: {
                    NetworkBluetooth.toggleWifi();
                    if (!NetworkBluetooth.wifiEnabled)
                        root.wifiNetworks = [];
                    else
                        wifiRescanDelay.restart();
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
                                    root.connectToNetwork(root.passwordTargetSsid, text);
                            }
                            Keys.onEscapePressed: event => {
                                root.passwordTargetSsid = "";
                                root.connectError = "";
                                text = "";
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
                        onClicked: {
                            root.passwordTargetSsid = "";
                            root.connectError = "";
                            passwordInput.text = "";
                        }
                    }

                    ExpressiveButton {
                        sizeSpec: "xs"
                        variant: "filled"
                        text: root.connecting ? "Connecting..." : "Connect"
                        disabled: root.connecting || passwordInput.text.length === 0
                        onClicked: root.connectToNetwork(root.passwordTargetSsid, passwordInput.text)
                    }
                }
            }
        }

        // Wi-Fi list
        Flickable {
            visible: NetworkBluetooth.wifiEnabled && root.wifiNetworks.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(220, wifiNetCol.implicitHeight)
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
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 38
                        interactive: true
                        active: modelData.inUse
                        baseRadius: Theme.shape.medium
                        activeRadius: Theme.shape.medium
                        surfaceColor: modelData.inUse ? Theme.color.secondaryContainer : "transparent"
                        stateColor: modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurface

                        onClicked: {
                            if (wifiConnectProc.running)
                                return;
                            if (modelData.inUse) {
                                wifiConnectProc.attemptedSsid = "";
                                wifiConnectProc.wasSecured = false;
                                wifiConnectProc.command = ["nmcli", "connection", "down", modelData.ssid];
                                wifiConnectProc.running = true;
                            } else {
                                wifiConnectProc.wasSecured = modelData.secured;
                                root.connectToNetwork(modelData.ssid, "");
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacing.sm
                            anchors.rightMargin: Theme.spacing.sm
                            spacing: Theme.spacing.sm

                            MaterialSymbol {
                                icon: modelData.signal >= 75 ? "network_wifi"
                                    : (modelData.signal >= 50 ? "network_wifi_3_bar"
                                    : (modelData.signal >= 25 ? "network_wifi_2_bar" : "network_wifi_1_bar"))
                                iconSize: 16
                                color: modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurfaceVariant
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: modelData.ssid
                                color: modelData.inUse ? Theme.color.onSecondaryContainer : Theme.color.onSurface
                                font.family: Theme.typography.labelLarge.family
                                font.pixelSize: Theme.typography.labelLarge.size
                                font.weight: modelData.inUse ? Font.Bold : Font.Medium
                            }

                            MaterialSymbol {
                                visible: modelData.secured && !modelData.inUse
                                icon: "lock"
                                iconSize: 13
                                color: Theme.color.onSurfaceVariant
                            }

                            MaterialSymbol {
                                visible: modelData.inUse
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
